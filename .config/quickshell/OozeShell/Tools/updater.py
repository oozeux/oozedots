#!/usr/bin/env python3
import codecs
import json
import os
import pty
import re
import subprocess
import sys
import time

HOME = os.path.expanduser("~")
DOT_SCRIPT = "update-oozedots.sh"
NIX_SCRIPT = "update-nix-home.sh"
STATE = os.path.join(os.environ.get("XDG_STATE_HOME", os.path.join(HOME, ".local", "state")), "oozeshell", "updater")
ANSI = re.compile(r"\x1b\[[0-9;?]*[A-Za-z]|\x1b[()][A-Z0-9]|\r")
ENV = dict(os.environ, GIT_TERMINAL_PROMPT="0", LC_ALL="C")


def expand(path):
    return os.path.abspath(os.path.expanduser(os.path.expandvars(path)))


def git(repo, *args, timeout=30):
    try:
        r = subprocess.run(["git", "-C", repo, *args], capture_output=True,
                           text=True, timeout=timeout, env=ENV)
    except (OSError, subprocess.TimeoutExpired):
        return 1, ""
    return r.returncode, r.stdout.strip()


def status(path, script):
    repo = expand(path) if path else ""
    out = {"path": repo, "ok": False, "error": "", "branch": "", "upstream": "",
           "head": "", "ahead": 0, "behind": 0, "dirty": False, "log": [], "offline": False}
    if not repo or not os.path.isdir(repo):
        out["error"] = "missing"
        return out
    if not os.path.isfile(os.path.join(repo, script)):
        out["error"] = "noscript"
        return out
    if git(repo, "rev-parse", "--is-inside-work-tree")[0] != 0:
        out["error"] = "notgit"
        return out
    out["branch"] = git(repo, "rev-parse", "--abbrev-ref", "HEAD")[1]
    out["head"] = git(repo, "rev-parse", "--short", "HEAD")[1]
    rc, upstream = git(repo, "rev-parse", "--abbrev-ref", "@{u}")
    if rc != 0:
        out["error"] = "noupstream"
        return out
    out["upstream"] = upstream
    out["dirty"] = git(repo, "status", "--porcelain", "--untracked-files=no")[1] != ""
    out["offline"] = git(repo, "fetch", "--quiet", timeout=60)[0] != 0
    rc, counts = git(repo, "rev-list", "--left-right", "--count", "HEAD...@{u}")
    if rc == 0 and len(counts.split()) == 2:
        out["ahead"], out["behind"] = (int(n) for n in counts.split())
    if out["behind"] > 0:
        out["log"] = git(repo, "log", "--oneline", "--no-decorate", "-n", "8", "HEAD..@{u}")[1].splitlines()
    out["ok"] = True
    return out


def find_nix():
    found = []
    roots = [HOME, "/etc/nixos"]
    for root in roots:
        try:
            names = sorted(os.listdir(root))
        except OSError:
            continue
        pool = [root] + [os.path.join(root, n) for n in names
                         if not n.startswith(".") or n == ".nix-home"]
        for cand in pool:
            if os.path.isfile(os.path.join(cand, NIX_SCRIPT)) and os.path.isfile(os.path.join(cand, "flake.nix")):
                found.append(cand)
    return list(dict.fromkeys(found))


def pause():
    try:
        input("\nPulsa Enter para cerrar…")
    except EOFError:
        pass


class Run:
    def __init__(self, kind, mode=""):
        os.makedirs(STATE, exist_ok=True)
        self.kind = kind
        self.mode = mode
        self.extra = []
        self.log_path = os.path.join(STATE, kind + ".log")
        self.log = open(self.log_path, "w", encoding="utf-8")
        self.decoder = codecs.getincrementaldecoder("utf-8")(errors="replace")

    def note(self, text):
        self.log.write(text + "\n")
        self.log.flush()

    def exec(self, argv, cwd):
        os.chdir(cwd)

        def read(fd):
            data = os.read(fd, 4096)
            self.log.write(ANSI.sub("", self.decoder.decode(data)))
            self.log.flush()
            return data

        return os.waitstatus_to_exitcode(pty.spawn(argv, read))

    def finish(self, rc):
        self.log.close()
        with open(self.log_path, encoding="utf-8") as f:
            found = problems(f.read())
        found += [e for e in self.extra if e not in found]
        state = "failed" if rc != 0 else ("partial" if found else "ok")
        result = {"kind": self.kind, "state": state, "rc": rc, "time": int(time.time()),
                  "mode": self.mode, "problems": found[:8], "log": self.log_path}
        tmp = os.path.join(STATE, self.kind + ".json.tmp")
        with open(tmp, "w", encoding="utf-8") as f:
            json.dump(result, f)
        os.replace(tmp, os.path.join(STATE, self.kind + ".json"))
        notify(result)
        return result


def problems(text):
    out = []
    grab = False
    for line in text.splitlines():
        s = line.strip()
        if "Estos pasos NO se completaron" in s:
            grab = True
            continue
        if grab:
            if s.startswith("- "):
                out.append(s[2:])
                continue
            if s == "":
                continue
            grab = False
        if s.startswith("✗"):
            out.append(s[1:].strip())
    return list(dict.fromkeys(out))


def notify(result):
    titles = {"ok": "Actualización correcta", "partial": "Actualización con avisos", "failed": "La actualización falló"}
    body = "\n".join(result["problems"][:3]) or ("Código de salida %d" % result["rc"])
    if result["state"] == "ok":
        body = {"boot": "Los cambios se aplicarán al reiniciar.", "switch": "Los cambios ya están activos."}.get(result["mode"], "")
    try:
        subprocess.run(["notify-send", "-u", "normal" if result["state"] == "ok" else "critical",
                        "-a", "OozeShell", titles[result["state"]], body], timeout=5)
    except (OSError, subprocess.TimeoutExpired):
        pass


def last(kind):
    try:
        with open(os.path.join(STATE, kind + ".json"), encoding="utf-8") as f:
            return json.load(f)
    except (OSError, ValueError):
        return {}


def report(result):
    labels = {"ok": "Terminó correctamente.", "partial": "Terminó, pero faltaron pasos:", "failed": "Falló:"}
    print("\n" + labels[result["state"]])
    for item in result["problems"]:
        print("  - " + item)
    if result["state"] != "ok":
        print("Registro: " + result["log"])


def run_dotfiles(path, flags):
    repo = expand(path)
    script = os.path.join(repo, DOT_SCRIPT)
    run = Run("dotfiles")
    if not os.path.isfile(script):
        run.extra.append("No se encontró " + script)
        report(run.finish(1))
        pause()
        return 1
    rc = run.exec(["bash", script, *flags], repo)
    if rc != 0:
        run.extra.append("update-oozedots.sh terminó con código %d" % rc)
    result = run.finish(rc)
    report(result)
    pause()
    return rc


def flakes_enabled():
    try:
        r = subprocess.run(["nix", "config", "show", "experimental-features"],
                           capture_output=True, text=True, timeout=15)
    except (OSError, subprocess.TimeoutExpired):
        return False
    return r.returncode == 0 and "flakes" in r.stdout


def confirm_apply(run):
    run.log.flush()
    with open(run.log_path, encoding="utf-8") as f:
        found = problems(f.read())
    if not found:
        return True
    print("\nEl actualizador reportó problemas:")
    for item in found:
        print("  - " + item)
    try:
        answer = input("¿Aplicar el sistema de todos modos? [s/N] ").strip().lower()
    except EOFError:
        answer = ""
    if answer in ("s", "si", "sí", "y", "yes"):
        return True
    run.extra.append("No se aplicó el sistema por los problemas anteriores")
    return False


def run_nix(path, mode, deps):
    repo = expand(path)
    script = os.path.join(repo, NIX_SCRIPT)
    run = Run("nix", mode)
    if not os.path.isfile(script):
        run.extra.append("No se encontró " + script)
        report(run.finish(1))
        pause()
        return 1
    args = ["bash", script]
    if mode in ("boot", "switch", "none"):
        args.append("--no-apply")
    if deps:
        args.append("--deps")
    rc = run.exec(args, repo)
    if rc != 0:
        run.extra.append("update-nix-home.sh terminó con código %d" % rc)
    elif mode in ("boot", "switch") and not confirm_apply(run):
        pass
    elif mode in ("boot", "switch"):
        cmd = ["sudo", "nixos-rebuild", mode, "--flake", repo]
        if not flakes_enabled():
            cmd += ["--option", "experimental-features", "nix-command flakes"]
        line = "$ " + " ".join(cmd)
        print("\n" + line + "\n")
        run.note(line)
        rc = run.exec(cmd, repo)
        if rc != 0:
            run.extra.append("nixos-rebuild %s falló (código %d): revisa el registro" % (mode, rc))
    result = run.finish(rc)
    report(result)
    pause()
    return rc


def main(argv):
    cmd = argv[1] if len(argv) > 1 else ""
    arg = argv[2] if len(argv) > 2 else ""
    if cmd == "status-dotfiles":
        print(json.dumps(status(arg, DOT_SCRIPT)))
    elif cmd == "status-nix":
        print(json.dumps(status(arg, NIX_SCRIPT)))
    elif cmd == "last":
        print(json.dumps(last(arg)))
    elif cmd == "find-nix":
        print(json.dumps(find_nix()))
    elif cmd == "run-dotfiles":
        return run_dotfiles(arg, argv[3:])
    elif cmd == "run-nix":
        return run_nix(arg, argv[3] if len(argv) > 3 else "boot", "--deps" in argv[4:])
    else:
        print("uso: updater.py status-dotfiles|status-nix|find-nix|run-dotfiles|run-nix", file=sys.stderr)
        return 2
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))

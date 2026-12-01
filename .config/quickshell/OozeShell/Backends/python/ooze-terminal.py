#!/usr/bin/env python3
# BACKEND — ooze-terminal

import colorsys
import hashlib
import json
import os
import re
import shutil
import subprocess
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "Tools"))
import ooze_toml

HOME = os.path.expanduser("~")
CONFIG = os.environ.get("XDG_CONFIG_HOME") or os.path.join(HOME, ".config")
CACHE = os.environ.get("XDG_CACHE_HOME") or os.path.join(HOME, ".cache")
STATE_DIR = os.path.join(CONFIG, "oozeshell")
STATE_FILE = os.path.join(STATE_DIR, "terminal.toml")
ANSI_FILE = os.path.join(STATE_DIR, "fastfetch-logo.ansi")
SOURCE_FILE = os.path.join(STATE_DIR, "fastfetch-logo.source.ansi")
LOGOS_SHIPPED = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "Assets", "fastfetch-logos")
LOGOS_USER = os.path.join(STATE_DIR, "fastfetch-logos")
LOGO_EXT = ".ans"
DEFAULT_LOGO = "Ooze"
LOGO_NAME_OK = re.compile(r"^[A-Za-z0-9_. -]+$")
IMAGES_DIR = os.path.join(HOME, ".config", "fastfetch", "images")
USER_CONFIG = os.path.join(HOME, ".config", "fastfetch", "config.jsonc")
CACHE_DIR = os.path.join(CACHE, "oozeshell", "terminal")
IMAGE_EXTS = (".png", ".jpg", ".jpeg", ".gif", ".webp")
PREVIEW_TIMEOUT = 10
IMPORT_LIMIT = 200000
DEFAULT_FG = "#cdd9e5"
STYLE_OK = re.compile(r"^[A-Za-z0-9_/-]+$")
PRESET_OK = re.compile(r"^[A-Za-z0-9_/-]+$")


# ─── ANSI ─────────────────────────────────────────────────────────────────
ESC = "\x1b"
BASE = ["#1e1e2e", "#e5534b", "#57ab5a", "#c69026", "#539bf5", "#b083f0", "#39c5cf", "#adbac7",
        "#545d68", "#ff938a", "#6bc46d", "#daaa3f", "#6cb6ff", "#dcbdfb", "#56d4dd", "#cdd9e5"]
NOTATIONS = re.compile(r"\\(?:e|E|033|x1[bB]|u001[bB])")
TOKEN = re.compile(r"\x1b\[([0-9;:]*)m|\x1b\[[0-9;?]*[A-Za-ln-z]|\x1b\][^\x07]*\x07")
CSI_ALL = re.compile(r"\x1b\[[0-9;:?]*[A-Za-z]")
OSC_ALL = re.compile(r"\x1b\][^\x07]*\x07")


def normalize(text):
    return NOTATIONS.sub(ESC, text or "")


def denormalize(text):
    return (text or "").replace(ESC, "\\e")


def rgb(r, g, b):
    return "#%02x%02x%02x" % tuple(max(0, min(255, int(v))) for v in (r, g, b))


def palette256(n):
    if n < 16:
        return BASE[n]
    if n >= 232:
        v = 8 + (n - 232) * 10
        return rgb(v, v, v)
    i = n - 16
    lv = [0, 95, 135, 175, 215, 255]
    return rgb(lv[(i // 36) % 6], lv[(i // 6) % 6], lv[i % 6])


def fresh_state():
    return {"fg": None, "bg": None, "bold": False, "italic": False, "underline": False, "reverse": False}


def apply_sgr(st, params):
    p = params if params else [0]
    i = 0
    while i < len(p):
        c = p[i]
        if c == 0:
            st.update(fresh_state())
        elif c == 1:
            st["bold"] = True
        elif c == 3:
            st["italic"] = True
        elif c == 4:
            st["underline"] = True
        elif c == 7:
            st["reverse"] = True
        elif c == 22:
            st["bold"] = False
        elif c == 23:
            st["italic"] = False
        elif c == 24:
            st["underline"] = False
        elif c == 27:
            st["reverse"] = False
        elif 30 <= c <= 37:
            st["fg"] = BASE[c - 30]
        elif 90 <= c <= 97:
            st["fg"] = BASE[c - 90 + 8]
        elif 40 <= c <= 47:
            st["bg"] = BASE[c - 40]
        elif 100 <= c <= 107:
            st["bg"] = BASE[c - 100 + 8]
        elif c == 39:
            st["fg"] = None
        elif c == 49:
            st["bg"] = None
        elif c in (38, 48):
            nxt = p[i + 1] if i + 1 < len(p) else None
            if nxt == 5 and len(p) > i + 2:
                col = palette256(p[i + 2])
                i += 2
            elif nxt == 2 and len(p) > i + 4:
                col = rgb(p[i + 2], p[i + 3], p[i + 4])
                i += 4
            else:
                break
            st["fg" if c == 38 else "bg"] = col
        i += 1


def style_of(st, default_fg):
    fg, bg = st["fg"], st["bg"]
    if st["reverse"]:
        fg, bg = (bg or "#000000"), (fg or default_fg)
    css = []
    if fg:
        css.append("color:" + fg)
    if bg:
        css.append("background-color:" + bg)
    if st["bold"]:
        css.append("font-weight:bold")
    if st["italic"]:
        css.append("font-style:italic")
    if st["underline"]:
        css.append("text-decoration:underline")
    return ";".join(css)


def escape_html(s):
    return s.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")


def to_html(text, default_fg=DEFAULT_FG):
    src = normalize(text)
    st = fresh_state()
    out = ['<pre style="margin:0">']
    state = {"css": "", "buf": []}

    def flush():
        if not state["buf"]:
            return
        safe = escape_html("".join(state["buf"]))
        state["buf"] = []
        out.append(safe if state["css"] == "" else '<span style="%s">%s</span>' % (state["css"], safe))

    def push(chunk):
        if chunk == "":
            return
        css = style_of(st, default_fg)
        if css != state["css"]:
            flush()
            state["css"] = css
        state["buf"].append(chunk)

    last = 0
    for m in TOKEN.finditer(src):
        push(src[last:m.start()])
        last = m.end()
        if m.group(1) is not None:
            raw = m.group(1)
            params = [] if raw == "" else [to_int(x) for x in re.split(r"[;:]", raw)]
            apply_sgr(st, params)
    push(src[last:])
    flush()
    out.append("</pre>")
    return "".join(out)


def to_int(x):
    try:
        return int(x)
    except ValueError:
        return 0


def strip_codes(text):
    return OSC_ALL.sub("", CSI_ALL.sub("", normalize(text)))


def measure(text):
    lines = strip_codes(text).rstrip("\n").split("\n")
    cols = max((len(l) for l in lines), default=0)
    return (0 if text == "" else len(lines)), cols


# ─── ARCHIVOS ─────────────────────────────────────────────────────────────
def mtime(path):
    try:
        return int(os.stat(path).st_mtime)
    except OSError:
        return 0


def read_text(path, limit=None):
    try:
        with open(path, "rb") as fh:
            raw = fh.read(limit) if limit else fh.read()
    except OSError:
        return ""
    return raw.decode("utf-8", errors="replace")


def write_atomic(path, text):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    tmp = path + ".tmp"
    with open(tmp, "w", encoding="utf-8") as fh:
        fh.write(text)
    os.replace(tmp, path)


def read_state():
    try:
        data = ooze_toml.read(STATE_FILE)
    except Exception:
        data = None
    return data if isinstance(data, dict) else {}


def write_state(data):
    ooze_toml.write(STATE_FILE, data)


def payload():
    return os.environ.get("OOZE_DATA", "")


# ─── LOGO SEGÚN PALETA ────────────────────────────────────────────────────
HEX_OK = re.compile(r"^#?[0-9a-fA-F]{6}$")
SGR_RE = re.compile(r"\x1b\[([0-9;]*)m")


def hex_rgb(value):
    v = value.lstrip("#")
    return tuple(int(v[i:i + 2], 16) / 255.0 for i in (0, 2, 4))


def truecolors(text):
    found = []
    for m in SGR_RE.finditer(text):
        p = [to_int(x) for x in m.group(1).split(";")] if m.group(1) else []
        i = 0
        while i < len(p):
            if p[i] in (38, 48) and i + 4 < len(p) and p[i + 1] == 2:
                found.append(tuple(max(0, min(255, c)) / 255.0 for c in p[i + 2:i + 5]))
                i += 5
            else:
                i += 1
    return found


def theme_logo(text, primary):
    colors = [colorsys.rgb_to_hls(*c) for c in truecolors(text)]
    colored = [(h, l, s) for h, l, s in colors if s >= 0.15 and 0.1 <= l <= 0.95]
    if not colored or not HEX_OK.match(primary or ""):
        return text
    import math
    x = sum(math.cos(h * 2 * math.pi) * s for h, _, s in colored)
    y = sum(math.sin(h * 2 * math.pi) * s for h, _, s in colored)
    ref_h = (math.atan2(y, x) / (2 * math.pi)) % 1.0
    ref_s = sum(s for _, _, s in colored) / len(colored)
    th, _, ts = colorsys.rgb_to_hls(*hex_rgb(primary))
    shift = th - ref_h
    factor = max(0.7, min(1.15, ts / ref_s)) if ref_s > 0 else 1.0

    def remap(rgb):
        h, l, s = colorsys.rgb_to_hls(*rgb)
        if s < 0.05:
            return rgb
        return colorsys.hls_to_rgb((h + shift) % 1.0, l, max(0.0, min(1.0, s * factor)))

    def rewrite(m):
        if not m.group(1):
            return m.group(0)
        p = [to_int(v) for v in m.group(1).split(";")]
        out = []
        i = 0
        while i < len(p):
            if p[i] in (38, 48) and i + 4 < len(p) and p[i + 1] == 2:
                r, g, b = remap(tuple(max(0, min(255, c)) / 255.0 for c in p[i + 2:i + 5]))
                out += [p[i], 2, round(r * 255), round(g * 255), round(b * 255)]
                i += 5
            else:
                out.append(p[i])
                i += 1
        return "\x1b[" + ";".join(str(v) for v in out) + "m"

    return SGR_RE.sub(rewrite, text)


def logo_source():
    text = read_text(SOURCE_FILE)
    return text if text.strip() != "" else read_text(ANSI_FILE)


def write_logo(real, state=None):
    state = state if state is not None else read_state()
    write_atomic(SOURCE_FILE, real + "\n")
    primary = state.get("fastfetchLogoColor", "")
    themed = state.get("fastfetchLogoTheme", True) is not False
    write_atomic(ANSI_FILE, (theme_logo(real, primary) if themed else real) + "\n")


# ─── LOGOS ANSI ───────────────────────────────────────────────────────────
def logo_files():
    found = {}
    for folder, user in ((LOGOS_SHIPPED, False), (LOGOS_USER, True)):
        try:
            names = os.listdir(folder)
        except OSError:
            continue
        for fname in names:
            name = fname[:-len(LOGO_EXT)] if fname.lower().endswith(LOGO_EXT) else ""
            full = os.path.join(folder, fname)
            if name and LOGO_NAME_OK.match(name) and os.path.isfile(full):
                found[name] = {"name": name, "path": full, "user": user}
    return found


def list_logos():
    found = logo_files()
    return [{"name": n, "user": found[n]["user"]} for n in sorted(found, key=str.lower)]


def apply_logo(name):
    entry = logo_files().get(name)
    if entry is None:
        return None
    real = normalize(read_text(entry["path"], IMPORT_LIMIT)).rstrip("\n")
    if real == "":
        return None
    data = read_state()
    write_logo(real, data)
    data["fastfetchSource"] = "ansi"
    data["fastfetchLogo"] = name
    write_state(data)
    return real


def seed_default_logo():
    state = read_state()
    if any(k in state for k in ("fastfetchSource", "fastfetchImage", "fastfetchRandom")):
        return
    if logo_source().strip() != "":
        return
    apply_logo(DEFAULT_LOGO)


# ─── IMÁGENES Y PRESETS ───────────────────────────────────────────────────
def list_images():
    try:
        names = [n for n in os.listdir(IMAGES_DIR)
                 if n.lower().endswith(IMAGE_EXTS) and os.path.isfile(os.path.join(IMAGES_DIR, n))]
    except OSError:
        return []
    return sorted(names)


def preset_order(name):
    if name.startswith("examples/"):
        try:
            return (1, int(name[9:]), "")
        except ValueError:
            return (1, 0, name)
    return (0, 0, name)


def list_presets():
    try:
        res = subprocess.run(["fastfetch", "--list-presets", "autocompletion"],
                             capture_output=True, text=True, timeout=8)
    except (OSError, subprocess.TimeoutExpired):
        return []
    names = set()
    for line in (res.stdout or "").splitlines():
        name = re.sub(r"\.jsonc?$", "", line.strip())
        if name and PRESET_OK.match(name):
            names.add(name)
    return sorted(names, key=preset_order)


# ─── COMANDOS ─────────────────────────────────────────────────────────────
def cmd_init(args):
    os.makedirs(STATE_DIR, exist_ok=True)
    seed_default_logo()
    return {"ok": True, "data": read_state(), "images": list_images(), "logos": list_logos(),
            "ansi": denormalize(logo_source().rstrip("\n"))}


def cmd_logos(args):
    return {"ok": True, "logos": list_logos()}


def cmd_use_logo(args):
    name = args[0] if args else ""
    if not LOGO_NAME_OK.match(name):
        return {"ok": False, "error": "name"}
    real = apply_logo(name)
    if real is None:
        return {"ok": False, "error": "missing"}
    lines, cols = measure(real)
    return {"ok": True, "name": name, "text": denormalize(real), "lines": lines, "cols": cols}


def cmd_images(args):
    return {"ok": True, "images": list_images()}


def cmd_presets(args):
    return {"ok": True, "presets": list_presets()}


def cmd_save(args):
    data = json.loads(payload() or "{}")
    if not isinstance(data, dict):
        return {"ok": False, "error": "invalid"}
    current = read_state()
    current.update(data)
    write_state(current)
    return {"ok": True}


def cmd_preview(args):
    style = args[0] if args else "config"
    force = len(args) > 1 and args[1] == "force"
    if style != "config" and (not STYLE_OK.match(style) or ".." in style):
        return {"ok": False, "error": "style"}
    key = hashlib.sha1(style.encode()).hexdigest()[:16]
    cache_file = os.path.join(CACHE_DIR, "preview-%s.json" % key)
    stamp = "%s|%s" % (mtime(USER_CONFIG) if style == "config" else 0, mtime(shutil.which("fastfetch") or ""))
    if not force:
        try:
            with open(cache_file, "r", encoding="utf-8") as fh:
                cached = json.load(fh)
            if cached.get("stamp") == stamp and cached.get("html"):
                return {"ok": True, "html": cached["html"], "cached": True}
        except (OSError, ValueError):
            pass
    cmd = ["fastfetch"] + ([] if style == "config" else ["--config", style]) \
        + ["--logo-type", "none", "--pipe", "false"]
    try:
        res = subprocess.run(cmd, capture_output=True, text=True, errors="replace",
                             timeout=PREVIEW_TIMEOUT, preexec_fn=lambda: os.nice(19))
    except FileNotFoundError:
        return {"ok": False, "error": "missing"}
    except subprocess.TimeoutExpired:
        return {"ok": False, "error": "timeout"}
    out = (res.stdout or "").rstrip("\n")
    if out == "":
        return {"ok": False, "error": "empty"}
    html = to_html(out)
    try:
        write_atomic(cache_file, json.dumps({"stamp": stamp, "html": html}))
    except OSError:
        pass
    return {"ok": True, "html": html, "cached": False}


def cmd_render(args):
    text = payload()
    lines, cols = measure(text)
    saved = logo_source().rstrip("\n")
    current = normalize(text).rstrip("\n")
    return {"ok": True, "html": to_html(text) if text != "" else "", "lines": lines, "cols": cols,
            "dirty": current != saved}


def cmd_save_ansi(args):
    real = normalize(payload()).rstrip("\n")
    data = read_state()
    write_logo(real, data)
    data["fastfetchSource"] = "ansi"
    data["fastfetchLogo"] = ""
    write_state(data)
    lines, cols = measure(real)
    return {"ok": True, "text": denormalize(real), "lines": lines, "cols": cols}


def cmd_recolor(args):
    primary = args[0] if args else ""
    if not HEX_OK.match(primary):
        return {"ok": False, "error": "color"}
    state = read_state()
    state["fastfetchLogoColor"] = "#" + primary.lstrip("#").lower()
    if len(args) > 1 and args[1] in ("on", "off"):
        state["fastfetchLogoTheme"] = args[1] == "on"
    source = logo_source().rstrip("\n")
    if source != "" and state.get("fastfetchSource") == "ansi":
        if not os.path.exists(SOURCE_FILE):
            write_atomic(SOURCE_FILE, source + "\n")
        write_logo(source, state)
    write_state(state)
    return {"ok": True}


def cmd_import(args):
    if not args or args[0] == "":
        return {"ok": False, "error": "path"}
    text = read_text(args[0], IMPORT_LIMIT)
    if text == "":
        return {"ok": False, "error": "empty"}
    return {"ok": True, "text": denormalize(text.rstrip("\n"))}


COMMANDS = {
    "init": cmd_init,
    "images": cmd_images,
    "presets": cmd_presets,
    "save": cmd_save,
    "preview": cmd_preview,
    "render": cmd_render,
    "save-ansi": cmd_save_ansi,
    "logos": cmd_logos,
    "use-logo": cmd_use_logo,
    "import": cmd_import,
    "recolor": cmd_recolor,
}


def main(argv):
    name = argv[1] if len(argv) > 1 else ""
    fn = COMMANDS.get(name)
    if fn is None:
        result = {"ok": False, "error": "unknown-command"}
    else:
        try:
            result = fn(argv[2:])
        except Exception as exc:
            result = {"ok": False, "error": str(exc)[:200]}
    sys.stdout.write(json.dumps(result, ensure_ascii=False) + "\n")
    sys.stdout.flush()
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))

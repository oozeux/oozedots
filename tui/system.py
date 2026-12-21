import asyncio
import datetime
import glob
import os
import platform
import re
import shutil
import socket
import subprocess
from dataclasses import dataclass
from pathlib import Path

from . import config

# ── Módulo: system ──


@dataclass(frozen=True)
class SystemInfo:
    kind: str
    label: str
    cachyos: bool
    aur_helper: str
    nvidia: bool
    eac_available: bool

    @property
    def is_arch(self) -> bool:
        return self.kind == "arch"

    @property
    def link_only(self) -> bool:
        return self.kind != "arch"


@dataclass
class Status:
    installed: bool = False
    branch: str = "—"
    head: str = "—"
    when: str = "—"
    last: str = "—"
    shell: bool = False
    audio: bool = False
    walls: bool = False
    native: bool = False


@dataclass
class CheckResult:
    state: str = "idle"
    message: str = ""


@dataclass(frozen=True)
class Machine:
    host: str = "—"
    kernel: str = "—"
    session: str = "—"
    shell: str = "—"
    gpu: str = "—"
    memory: str = "—"
    disk: str = "—"
    disk_free_gb: float = 0.0


# ── Bloque: detección del sistema ──


def read_os_release() -> dict[str, str]:
    data: dict[str, str] = {}
    try:
        text = Path("/etc/os-release").read_text(encoding="utf-8")
    except OSError:
        return data
    for line in text.splitlines():
        if "=" in line:
            key, value = line.split("=", 1)
            data[key] = value.strip().strip("\"'")
    return data


def detect_system() -> SystemInfo:
    osr = read_os_release()
    ident = osr.get("ID", "")
    like = osr.get("ID_LIKE", "")
    kind = "other"
    forced = os.environ.get("OOZE_SYSTEM", "")
    if forced in ("arch", "nixos", "other"):
        kind = forced
    elif shutil.which("pacman") and (Path("/etc/arch-release").exists() or "arch" in f"{ident} {like}".split()):
        kind = "arch"
    elif ident == "nixos" or Path("/etc/NIXOS").exists():
        kind = "nixos"
    cachyos = "cachyos" in f"{ident} {like}"
    helper = next((h for h in ("paru", "yay") if shutil.which(h)), "")
    nvidia = False
    for vendor in glob.glob("/sys/class/drm/card*/device/vendor"):
        try:
            if "0x10de" in Path(vendor).read_text():
                nvidia = True
        except OSError:
            continue
    eac = cachyos and (config.REPO / "cachyos-eac.zsh").is_file() and (config.REPO / "cachyeac.sh").is_file()
    label = {"arch": "CachyOS" if cachyos else "Arch Linux", "nixos": "NixOS"}.get(kind) or osr.get("PRETTY_NAME", "Linux")
    return SystemInfo(kind, label, cachyos, helper, nvidia, eac)


# ── Bloque: datos del equipo ──

GPU_VENDORS = {"0x10de": "NVIDIA", "0x1002": "AMD", "0x8086": "Intel"}


def detect_gpu() -> str:
    found: list[str] = []
    for vendor in sorted(glob.glob("/sys/class/drm/card[0-9]*/device/vendor")):
        try:
            name = GPU_VENDORS.get(Path(vendor).read_text().strip())
        except OSError:
            continue
        if name and name not in found:
            found.append(name)
    return " + ".join(found) or "—"


def read_memory() -> str:
    try:
        for line in Path("/proc/meminfo").read_text(encoding="utf-8").splitlines():
            if line.startswith("MemTotal:"):
                return f"{int(line.split()[1]) / 1024 / 1024:.1f} GB"
    except (OSError, ValueError):
        pass
    return "—"


def read_machine() -> Machine:
    session = os.environ.get("XDG_CURRENT_DESKTOP") or os.environ.get("XDG_SESSION_TYPE") or "—"
    shell = Path(os.environ.get("SHELL", "")).name or "—"
    disk, free = "—", 0.0
    try:
        usage = shutil.disk_usage(config.HOME)
        free = usage.free / 1024**3
        disk = f"{free:.0f} GB libres de {usage.total / 1024**3:.0f} GB"
    except OSError:
        pass
    return Machine(socket.gethostname() or "—", platform.release() or "—", session, shell, detect_gpu(), read_memory(), disk, free)


# ── Bloque: estado de la instalación ──


def git_out(*args: str) -> str:
    try:
        run = subprocess.run(
            ["git", "-C", str(config.DOTFILES), *args],
            capture_output=True, text=True, timeout=8,
        )
    except (OSError, subprocess.TimeoutExpired):
        return "—"
    return run.stdout.strip() or "—" if run.returncode == 0 else "—"


def read_status() -> Status:
    st = Status()
    try:
        st.installed = os.readlink(config.HOME / ".config" / "hypr") == str(config.DOTFILES / ".config" / "hypr")
    except OSError:
        st.installed = False
    if git_out("rev-parse", "--is-inside-work-tree") == "true":
        st.branch = git_out("rev-parse", "--abbrev-ref", "HEAD")
        st.head = git_out("rev-parse", "--short", "HEAD")
        st.when = git_out("log", "-1", "--format=%cs")
    try:
        st.last = datetime.datetime.fromtimestamp(config.STATE_FILE.stat().st_mtime).strftime("%Y-%m-%d %H:%M")
    except OSError:
        pass
    st.shell = (config.DOTFILES / ".config/quickshell/OozeShell/shell.qml").is_file()
    audio_bin = config.SHARE_DIR / "bin" / "oozeaudio"
    st.audio = os.access(audio_bin, os.X_OK) or bool(shutil.which("oozeaudio"))
    st.walls = bool(shutil.which("oozewalls")) or os.access(config.HOME / ".local/bin/oozewalls", os.X_OK)
    st.native = (config.SHARE_DIR / "qml/OozeShell/Native").is_dir()
    return st


# ── Bloque: búsqueda de novedades ──


def parse_check(text: str) -> CheckResult:
    if "HAY NOVEDADES" in text:
        found = re.search(r"(\d+) commit\(s\) nuevos", text)
        return CheckResult("news", f"{found.group(1)} commits nuevos" if found else "")
    if "AL DIA" in text:
        return CheckResult("ok")
    return CheckResult("error")


async def check_updates() -> CheckResult:
    env = {**os.environ, **config.SCRIPT_ENV}
    try:
        proc = await asyncio.create_subprocess_exec(
            "bash", str(config.UPDATE_SH), "--check",
            stdin=asyncio.subprocess.DEVNULL,
            stdout=asyncio.subprocess.PIPE,
            stderr=asyncio.subprocess.STDOUT,
            env=env,
        )
        out, _ = await asyncio.wait_for(proc.communicate(), timeout=config.CHECK_TIMEOUT)
    except asyncio.TimeoutError:
        proc.kill()
        return CheckResult("error", "tiempo agotado")
    except OSError:
        return CheckResult("error")
    return parse_check(out.decode("utf-8", "replace"))


# ── Bloque: sudo y acceso directo ~/dotfiles ──


def sudo_ready() -> bool:
    return subprocess.run(["sudo", "-n", "true"], capture_output=True).returncode == 0


def needs_dotfiles_link() -> bool:
    return not config.DOTFILES.exists() and config.REPO != config.DOTFILES


def create_dotfiles_link() -> None:
    config.DOTFILES.symlink_to(config.REPO)

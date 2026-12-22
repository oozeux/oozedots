import os
import re
import signal
import subprocess
import tempfile
import threading
import time
from pathlib import Path

from . import config
from .askpass import Askpass

# ── Módulo: jobs ──

ANSI = re.compile(r"\x1b\[[0-9;?]*[A-Za-z]")


class Job:
    def __init__(self, title: str, kind: str, argv: list[str], plan: tuple = ()):
        self.plan = plan
        self.title = title
        self.kind = kind
        self.argv = argv
        self.phase = (0, 0, "")
        self.step = (0, 0, "")
        self.returncode: int | None = None
        self.cancelled = False
        self.askpass: Askpass | None = None
        self.started = 0.0
        self.ended = 0.0
        self.log_path = config.LOG_DIR / f"{kind}-{time.strftime('%Y%m%d-%H%M%S')}.log"
        self.events_path = Path(tempfile.mkstemp(prefix="oozedots-events-")[1])
        self._log_offset = 0
        self._events_offset = 0
        self._partial = ""
        self._proc: subprocess.Popen | None = None
        self._log_handle = None

    # ── Bloque: ciclo de vida ──

    def start(self) -> None:
        config.LOG_DIR.mkdir(parents=True, exist_ok=True)
        self._log_handle = open(self.log_path, "wb")
        env = {**os.environ, **config.SCRIPT_ENV, "OOZE_EVENTS": str(self.events_path), "COLUMNS": "100", "LINES": "50"}
        if self.askpass:
            env.update(self.askpass.env)
        self._proc = subprocess.Popen(
            self.argv,
            stdin=subprocess.DEVNULL,
            stdout=self._log_handle,
            stderr=subprocess.STDOUT,
            env=env,
            cwd=config.REPO,
            start_new_session=True,
        )
        self.started = time.monotonic()

    @property
    def running(self) -> bool:
        return self.started > 0 and self.returncode is None

    @property
    def done(self) -> bool:
        return self.returncode is not None

    @property
    def elapsed(self) -> int:
        end = self.ended if self.done else time.monotonic()
        return int(end - self.started) if self.started else 0

    def cancel(self) -> None:
        if not self.running or self._proc is None:
            return
        self.cancelled = True
        self._signal(signal.SIGTERM)
        threading.Timer(3.0, self._signal, args=(signal.SIGKILL,)).start()

    def _signal(self, sig: int) -> None:
        if self._proc is None or self._proc.poll() is not None:
            return
        try:
            os.killpg(self._proc.pid, sig)
        except (ProcessLookupError, PermissionError):
            pass

    # ── Bloque: lectura incremental ──

    def poll(self) -> list[str]:
        lines = self._read_log()
        self._read_events()
        if self._proc is not None and self.returncode is None:
            code = self._proc.poll()
            if code is not None:
                lines += self._read_log(final=True)
                self._read_events()
                self.returncode = code
                self.ended = time.monotonic()
                self._finish()
        return lines

    def _read_log(self, final: bool = False) -> list[str]:
        try:
            with open(self.log_path, "rb") as fh:
                fh.seek(self._log_offset)
                chunk = fh.read()
        except OSError:
            return []
        self._log_offset += len(chunk)
        text = self._partial + ANSI.sub("", chunk.decode("utf-8", "replace")).replace("\r", "")
        parts = text.split("\n")
        self._partial = parts.pop()
        if final and self._partial:
            parts.append(self._partial)
            self._partial = ""
        return parts

    def _read_events(self) -> None:
        try:
            with open(self.events_path, "rb") as fh:
                fh.seek(self._events_offset)
                chunk = fh.read()
        except OSError:
            return
        complete = chunk.rfind(b"\n") + 1
        self._events_offset += complete
        for raw in chunk[:complete].decode("utf-8", "replace").splitlines():
            fields = raw.split("|", 3)
            if len(fields) != 4 or not (fields[1].isdigit() and fields[2].isdigit()):
                continue
            value = (int(fields[1]), int(fields[2]), fields[3])
            if fields[0] == "phase":
                self.phase = value
            elif fields[0] == "step":
                self.step = value

    def _finish(self) -> None:
        if self.askpass:
            self.askpass.close()
        if self._log_handle:
            self._log_handle.close()
        try:
            self.events_path.unlink()
        except OSError:
            pass

    def full_log(self) -> str:
        try:
            return ANSI.sub("", self.log_path.read_text(encoding="utf-8", errors="replace"))
        except OSError:
            return ""


# ── Bloque: construcción de comandos ──


def install_job(preset: Path, dry_run: bool = False, emulate: bool = False, plan: tuple = ()) -> Job:
    argv = ["bash", str(config.INSTALL_SH), "--preset", str(preset)]
    if emulate:
        argv.append("--emulate")
        return Job("Probando la instalación", "install-emulate", argv, plan)
    if dry_run:
        argv.append("--dry-run")
        return Job("Vista previa de la instalación", "install-preview", argv)
    return Job("Instalando", "install", argv, plan)


def update_job(system: bool, force: bool, replace: bool) -> Job:
    argv = ["bash", str(config.UPDATE_SH), "-y", "--system" if system else "", "--force" if force else ""]
    argv = [a for a in argv if a] + ["--replace" if replace else "--keep"]
    return Job("Actualizando", "update", argv)


def check_job() -> Job:
    return Job("Buscando novedades", "check", ["bash", str(config.UPDATE_SH), "-y", "--check"])


def uninstall_job(restore: bool, walls: bool, keep_audio: bool, dry_run: bool) -> Job:
    argv = ["bash", str(config.UNINSTALL_SH), "-y"]
    argv += [flag for flag, on in (("--restore", restore), ("--oozewalls", walls), ("--keep-oozeaudio", keep_audio)) if on]
    if dry_run:
        argv.append("--dry-run")
        return Job("Vista previa de la desinstalación", "uninstall-preview", argv)
    return Job("Desinstalando", "uninstall", argv)

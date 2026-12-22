import os
import shlex
import shutil
import subprocess
import tempfile
import weakref
from pathlib import Path

# ── Módulo: askpass ──


def password_required() -> bool:
    return subprocess.run(["sudo", "-k", "-n", "true"], capture_output=True).returncode != 0


def password_valid(password: str) -> bool:
    result = subprocess.run(
        ["sudo", "-k", "-S", "-p", "", "true"],
        input=password + "\n",
        text=True,
        capture_output=True,
        start_new_session=True,
    )
    return result.returncode == 0


class Askpass:
    def __init__(self, password: str):
        root = Path(tempfile.mkdtemp(prefix="oozedots-askpass-", dir=os.environ.get("XDG_RUNTIME_DIR")))
        self.close = weakref.finalize(self, shutil.rmtree, root, ignore_errors=True)
        secret = root / "secret"
        secret.touch(mode=0o600)
        secret.write_text(password + "\n", encoding="utf-8")
        helper = root / "askpass"
        self._script(helper, f"exec cat -- {shlex.quote(str(secret))}")
        sudo = shlex.quote(shutil.which("sudo") or "/usr/bin/sudo")
        self._script(root / "sudo", f'case "$1" in -n|-k) exec {sudo} "$@" ;; esac\nexec {sudo} -A "$@"')
        self.env = {"SUDO_ASKPASS": str(helper), "PATH": f"{root}{os.pathsep}{os.environ.get('PATH', os.defpath)}"}

    @staticmethod
    def _script(path: Path, body: str) -> None:
        path.write_text(f"#!/bin/sh\n{body}\n", encoding="utf-8")
        path.chmod(0o700)

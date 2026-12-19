import os
from pathlib import Path

# ── Módulo: config ──

REPO = Path(__file__).resolve().parent.parent
HOME = Path.home()
DOTFILES = Path(os.environ.get("DOTFILES", HOME / "dotfiles"))

INSTALL_SH = REPO / "install-oozedots.sh"
UPDATE_SH = REPO / "update-oozedots.sh"
UNINSTALL_SH = REPO / "uninstall-oozedots.sh"
CLASSIC_SH = REPO / "oozedots.sh"
CATALOG_SH = REPO / "lib" / "catalog.sh"

STATE_HOME = Path(os.environ.get("XDG_STATE_HOME", HOME / ".local" / "state")) / "oozedots"
LOG_DIR = STATE_HOME / "logs"
SHARE_DIR = Path(os.environ.get("XDG_DATA_HOME", HOME / ".local" / "share")) / "oozeshell"
STATE_FILE = SHARE_DIR / "update-state"

LOGO = Path(__file__).resolve().parent / "assets" / "Ooze.ans"

SCRIPT_ENV = {"OOZE_UI": "plain", "NO_COLOR": "1", "OOZE_NO_TUI": "1"}
CHECK_TIMEOUT = 40
MAX_LOGS = 40
SPINNER_FRAMES = ("⠋", "⠙", "⠹", "⠸", "⠼", "⠴", "⠦", "⠧", "⠇", "⠏")

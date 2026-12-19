import os
import subprocess
import tempfile
from pathlib import Path

from textual.app import App
from textual.binding import Binding
from textual.screen import ModalScreen
from textual.theme import Theme

from . import config, system
from .catalog import load_catalog
from .jobs import Job
from .screens.forms import UninstallScreen, UpdateScreen
from .screens.home import HomeScreen
from .screens.logs import LogsScreen
from .screens.modals import ConfirmModal, MessageModal
from .screens.run import RunScreen
from .screens.wizard import WizardScreen

# ── Módulo: app ──


HELP_LINES = [
    "Moverte",
    "  ↑ ↓               moverte por la lista",
    "  Tab / Mayús+Tab   siguiente o anterior",
    "  ← →               cambiar entre opciones de una misma línea",
    "  Enter             elegir o continuar",
    "  1 2 3…            elegir pulsando el número",
    "  Espacio           marcar o desmarcar",
    "  Esc               volver a la pantalla anterior",
    "",
    "Desde el inicio",
    "  i instalar · a actualizar · d desinstalar",
    "  r registros · q salir",
    "",
    "Lo resaltado en azul es lo que recibe tus teclas.",
    "No se cambia nada hasta que lo confirmas en la revisión.",
]

THEME = Theme(
    name="oozedots",
    primary="#56c8d8",
    secondary="#2f6fdf",
    accent="#56c8d8",
    warning="#f0c040",
    error="#f07178",
    success="#5fd38d",
    foreground="#d4d4d4",
    background="#1c1c1c",
    surface="#1c1c1c",
    panel="#262626",
    dark=True,
)


class OozeDotsApp(App):
    CSS_PATH = "oozedots.tcss"
    TITLE = "OozeDots"
    BINDINGS = [Binding("question_mark", "help", "Ayuda")]

    def __init__(self, section: str = "home"):
        super().__init__()
        self.section = section
        self.info = system.detect_system()
        self.catalog = load_catalog()
        self.status = system.Status()
        self.check = system.CheckResult()
        self.current_job: Job | None = None

    # ── Bloque: arranque ──

    def on_mount(self) -> None:
        self.register_theme(THEME)
        self.theme = "oozedots"
        self.push_screen(HomeScreen())
        if system.needs_dotfiles_link():
            self.confirm(
                "Carpeta de dotfiles",
                [f"Esta carpeta está en {config.REPO},", f"pero el instalador espera {config.DOTFILES}.", "", "¿Creo un acceso directo? No mueve ni copia nada."],
                "Crear acceso directo",
                self.link_dotfiles,
            )
        elif self.section != "home":
            self.navigate(self.section)

    def link_dotfiles(self, ok: bool | None) -> None:
        if ok:
            try:
                system.create_dotfiles_link()
                self.notify(f"Listo: {config.DOTFILES} → {config.REPO}")
            except OSError as exc:
                self.push_screen(MessageModal("No se pudo crear el acceso directo", [str(exc)]))
                return
        if self.section != "home":
            self.navigate(self.section)

    # ── Bloque: navegación ──

    def navigate(self, target: str) -> None:
        if target == "quit":
            self.action_quit_app()
        elif target == "classic":
            self.run_classic()
        else:
            screens = {
                "install": lambda: WizardScreen("install"),
                "test": lambda: WizardScreen("test"),
                "update": UpdateScreen,
                "uninstall": UninstallScreen,
                "logs": LogsScreen,
            }
            if target == "help":
                self.action_help()
            elif target in screens:
                self.push_screen(screens[target]())

    def pop_to_home(self) -> None:
        while len(self.screen_stack) > 2:
            self.pop_screen()

    def confirm(self, title: str, lines: list[str], label: str, callback, danger: bool = False) -> None:
        self.push_screen(ConfirmModal(title, lines, label, danger), callback)

    def run_classic(self) -> None:
        with self.suspend():
            subprocess.run(["bash", str(config.CLASSIC_SH), "--classic"], env={**os.environ, "OOZE_NO_TUI": "1"})

    # ── Bloque: tareas ──

    def ensure_sudo(self) -> bool:
        if system.sudo_ready():
            return True
        with self.suspend():
            print("\nSe necesitan permisos de administrador.")
            print("Escribe tu contraseña (no se ve al escribir) y pulsa Enter.\n")
            ok = subprocess.run(["sudo", "-v"]).returncode == 0
        if not ok:
            self.notify("No se obtuvieron permisos de administrador.", severity="error")
        return ok

    def write_preset(self, text: str) -> Path:
        handle = tempfile.NamedTemporaryFile("w", prefix="oozedots-preset-", suffix=".conf", delete=False, encoding="utf-8")
        with handle:
            handle.write(text)
        return Path(handle.name)

    def run_job(self, job: Job, needs_sudo: bool) -> None:
        if self.current_job and self.current_job.running:
            self.notify("Ya hay una tarea en curso.", severity="warning")
            return
        if needs_sudo and not self.ensure_sudo():
            return
        self.current_job = job
        self.push_screen(RunScreen(job))

    def action_help(self) -> None:
        if isinstance(self.screen, ModalScreen):
            return
        self.push_screen(MessageModal("Teclas", HELP_LINES))

    def action_quit_app(self) -> None:
        if self.current_job and self.current_job.running:
            self.current_job.cancel()
        self.exit()

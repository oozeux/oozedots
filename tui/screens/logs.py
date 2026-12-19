from datetime import datetime
from pathlib import Path

from rich.text import Text
from textual.app import ComposeResult
from textual.binding import Binding
from textual.containers import Vertical
from textual.screen import Screen
from textual.widgets import RichLog, Static

from .. import config
from ..jobs import ANSI
from ..widgets import MUTED, Choice, ChoiceList, Frame, Header, KeyBar, context_for

# ── Módulo: logs ──


class LogsScreen(Screen):
    BINDINGS = [Binding("escape", "back", "Volver")]

    def compose(self) -> ComposeResult:
        files = sorted(config.LOG_DIR.glob("*.log"), key=lambda p: p.stat().st_mtime, reverse=True)[: config.MAX_LOGS] if config.LOG_DIR.is_dir() else []
        with Frame():
            yield Header("Registros", self.app.info.label)
            with Vertical(id="body"):
                if files:
                    yield Static(Text("Cada tarea guarda aquí su registro completo."), id="lead")
                    items = [Choice(str(p), p.stem, desc=datetime.fromtimestamp(p.stat().st_mtime).strftime("%Y-%m-%d %H:%M")) for p in files]
                    yield ChoiceList(items, id="choices")
                else:
                    yield Static(Text("Aún no se ejecutó nada.", style=MUTED), id="lead")
                    yield ChoiceList([], id="choices")
            yield KeyBar()

    def on_mount(self) -> None:
        choices = self.query_one("#choices", ChoiceList)
        choices.styles.height = "1fr"
        choices.focus()
        self.query_one(KeyBar).show(context_for(choices))

    def on_choice_list_chosen(self, event: ChoiceList.Chosen) -> None:
        self.app.push_screen(LogViewScreen(Path(event.choice.id)))

    def action_back(self) -> None:
        self.app.pop_screen()


class LogViewScreen(Screen):
    BINDINGS = [Binding("escape", "back", "Volver")]

    def __init__(self, path):
        super().__init__()
        self.path = path

    def compose(self) -> ComposeResult:
        with Frame():
            yield Header(self.path.stem, self.app.info.label)
            with Vertical(id="body"):
                yield RichLog(id="viewer", highlight=False, markup=False, wrap=True)
            yield KeyBar()

    def on_mount(self) -> None:
        viewer = self.query_one("#viewer", RichLog)
        try:
            text = ANSI.sub("", self.path.read_text(encoding="utf-8", errors="replace"))
        except OSError:
            text = "No se pudo leer el registro."
        for line in text.splitlines()[-3000:]:
            viewer.write(Text(line))
        viewer.focus()
        self.query_one(KeyBar).show(context_for(viewer))

    def action_back(self) -> None:
        self.app.pop_screen()

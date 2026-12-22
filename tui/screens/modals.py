import asyncio

from rich.text import Text
from textual.app import ComposeResult
from textual.binding import Binding
from textual.containers import Vertical
from textual.screen import ModalScreen
from textual.widgets import Input, SelectionList, Static

from .. import askpass
from ..widgets import ACCENT, ERR, MUTED, Choice, ChoiceList

# ── Módulo: modals ──


class ConfirmModal(ModalScreen[bool]):
    BINDINGS = [Binding("escape", "cancel", "Cancelar")]

    def __init__(self, title: str, lines: list[str], confirm: str, danger: bool = False):
        super().__init__()
        self.heading = title
        self.lines = lines
        self.confirm = confirm
        self.danger = danger

    def compose(self) -> ComposeResult:
        with Vertical(id="modal", classes="danger" if self.danger else ""):
            yield Static(Text(self.heading, style=f"bold {ERR if self.danger else ACCENT}"), id="modal-title")
            yield Static(Text("\n".join(self.lines)), id="modal-body")
            yield ChoiceList(
                [Choice("no", "Cancelar", key="1", inline=True), Choice("yes", self.confirm, key="2", inline=True)],
                id="modal-choices",
            )

    def on_mount(self) -> None:
        choices = self.query_one("#modal-choices", ChoiceList)
        choices.set_items(choices.items, focus_id="no" if self.danger else "yes")
        choices.focus()

    def on_choice_list_chosen(self, event: ChoiceList.Chosen) -> None:
        self.dismiss(event.choice.id == "yes")

    def action_cancel(self) -> None:
        self.dismiss(False)


class MessageModal(ModalScreen[None]):
    BINDINGS = [Binding("escape", "close", "Cerrar"), Binding("enter", "close", "Cerrar")]

    def __init__(self, title: str, lines: list[str]):
        super().__init__()
        self.heading = title
        self.lines = lines

    def compose(self) -> ComposeResult:
        with Vertical(id="modal"):
            yield Static(Text(self.heading, style=f"bold {ACCENT}"), id="modal-title")
            yield Static(Text("\n".join(self.lines)), id="modal-body")
            yield Static(Text("Enter o Esc para cerrar", style=MUTED))

    def action_close(self) -> None:
        self.dismiss(None)


class PasswordModal(ModalScreen[str | None]):
    BINDINGS = [Binding("escape", "cancel", "Cancelar")]

    def compose(self) -> ComposeResult:
        with Vertical(id="modal"):
            yield Static(Text("Permisos de administrador", style=f"bold {ACCENT}"), id="modal-title")
            yield Static(Text("Esta tarea necesita tu contraseña de usuario para usar sudo."), id="modal-body")
            yield Input(password=True, placeholder="Contraseña", id="password")
            yield Static(Text("Enter confirma   Esc cancela", style=MUTED), id="modal-hint")

    def on_mount(self) -> None:
        self.query_one(Input).focus()

    async def on_input_submitted(self, event: Input.Submitted) -> None:
        field = event.input
        hint = self.query_one("#modal-hint", Static)
        field.disabled = True
        hint.update(Text("Comprobando…", style=MUTED))
        if await asyncio.to_thread(askpass.password_valid, event.value):
            if self.is_current:
                self.dismiss(event.value)
            return
        field.disabled = False
        field.clear()
        field.focus()
        hint.update(Text("No se pudo validar. Inténtalo de nuevo o pulsa Esc.", style=ERR))

    def action_cancel(self) -> None:
        self.dismiss(None)


class PickModal(ModalScreen[list]):
    BINDINGS = [Binding("escape", "done", "Listo")]

    def __init__(self, title: str, items, chosen: list[str]):
        super().__init__()
        self.heading = title
        self.items = list(items)
        self.chosen = set(chosen)

    def compose(self) -> ComposeResult:
        with Vertical(id="modal"):
            yield Static(Text(self.heading, style=f"bold {ACCENT}"), id="modal-title")
            yield SelectionList(*[(f"{i.label}  —  {i.desc}", i.ident, i.ident in self.chosen) for i in self.items])
            yield Static(Text("Espacio marca o desmarca   Esc guarda y cierra", style=MUTED), id="modal-hint")

    def on_mount(self) -> None:
        self.query_one(SelectionList).focus()

    def action_done(self) -> None:
        picked = set(self.query_one(SelectionList).selected)
        self.dismiss([i.ident for i in self.items if i.ident in picked])

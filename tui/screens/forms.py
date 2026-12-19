from rich.text import Text
from textual.app import ComposeResult
from textual.binding import Binding
from textual.containers import Vertical
from textual.screen import Screen
from textual.widgets import Static

from .. import jobs
from ..widgets import WARN, Choice, ChoiceList, Frame, Header, KeyBar, context_for

# ── Módulo: forms ──


class FormScreen(Screen):
    BINDINGS = [Binding("escape", "back", "Volver")]

    def action_back(self) -> None:
        self.app.pop_screen()

    def on_descendant_focus(self, event) -> None:
        self.query_one(KeyBar).show(context_for(event.widget))

    def on_mount(self) -> None:
        choices = self.query_one("#choices", ChoiceList)
        choices.focus()
        self.query_one(KeyBar).show(context_for(choices))


# ── Bloque: actualizar ──


class UpdateScreen(FormScreen):
    def __init__(self):
        super().__init__()
        self.flags = {"system": False, "force": False, "keep": True}

    def compose(self) -> ComposeResult:
        info = self.app.info
        with Frame():
            yield Header("Actualizar", info.label)
            with Vertical(id="body"):
                if not self.app.status.installed:
                    yield Static(Text("No hay una instalación de OozeDots. Instala primero.", style=WARN), id="lead")
                    yield ChoiceList([Choice("install", "Ir a instalar", key="1"), Choice("back", "Volver", key="0")], id="choices")
                else:
                    yield Static("¿Cómo quieres actualizar?", id="lead")
                    yield ChoiceList(self.items(), id="choices")
            yield KeyBar()

    def items(self) -> list[Choice]:
        items = [Choice("t:opts", "Opciones", title=True)]
        if self.app.info.is_arch:
            items.append(Choice("system", "Actualizar también el sistema", desc="además de los dotfiles, ejecuta sudo pacman -Syu", check=self.flags["system"]))
        items += [
            Choice("force", "Forzar", desc="repite descompresión, compilación nativa y enlaces", check=self.flags["force"]),
            Choice("keep", "Conservar mis archivos si chocan", desc="si lo desmarcas, se respaldan y reemplazan", check=self.flags["keep"]),
            Choice("t:go", "Acciones", title=True),
            Choice("go", "Actualizar ahora", key="1", desc="te pido confirmar antes"),
            Choice("check", "Buscar novedades", key="2", desc="no cambia nada"),
            Choice("back", "Volver", key="0"),
        ]
        return items

    def on_choice_list_toggled(self, event: ChoiceList.Toggled) -> None:
        self.flags[event.choice.id] = bool(event.choice.check)

    def on_choice_list_chosen(self, event: ChoiceList.Chosen) -> None:
        ident = event.choice.id
        if ident == "back":
            self.app.pop_screen()
        elif ident == "install":
            self.app.pop_screen()
            self.app.navigate("install")
        elif ident == "check":
            self.app.run_job(jobs.check_job(), needs_sudo=False)
        elif ident == "go":
            self.confirm()

    def confirm(self) -> None:
        system, force, replace = self.flags["system"], self.flags["force"], not self.flags["keep"]
        lines = [
            f"Actualizar también el sistema: {'Sí' if system else 'No'}",
            f"Forzar: {'Sí' if force else 'No'}",
            "Archivos tuyos: " + ("respaldar y reemplazar" if replace else "conservar los míos"),
        ]
        self.app.confirm(
            "Resumen de la actualización", lines, "Actualizar",
            lambda ok: ok and self.app.run_job(jobs.update_job(system, force, replace), needs_sudo=self.app.info.is_arch),
        )


# ── Bloque: desinstalar ──


class UninstallScreen(FormScreen):
    def __init__(self):
        super().__init__()
        self.flags = {"restore": False, "walls": False, "keepaudio": False}

    def compose(self) -> ComposeResult:
        with Frame():
            yield Header("Desinstalar", self.app.info.label)
            with Vertical(id="body"):
                yield Static(Text("Solo se quitan enlaces que apuntan a ~/dotfiles. No se borra el repositorio ni los respaldos.", style=WARN), id="lead")
                yield ChoiceList(self.items(), id="choices")
            yield KeyBar()

    def items(self) -> list[Choice]:
        return [
            Choice("t:opts", "Opciones", title=True),
            Choice("restore", "Restaurar respaldos", desc="recupera el *.bak-fecha más reciente de cada enlace", check=self.flags["restore"]),
            Choice("walls", "Quitar también OozeWalls", desc="elimina el motor de fondos y sus accesos", check=self.flags["walls"]),
            Choice("keepaudio", "Conservar el daemon OozeAudio", desc="audio.toml y el ecualizador siempre se conservan", check=self.flags["keepaudio"]),
            Choice("t:go", "Acciones", title=True),
            Choice("preview", "Ver el plan", key="1", desc="no quita nada"),
            Choice("go", "Desinstalar…", key="2", desc="te pido confirmar antes"),
            Choice("back", "Volver", key="0"),
        ]

    def on_choice_list_toggled(self, event: ChoiceList.Toggled) -> None:
        self.flags[event.choice.id] = bool(event.choice.check)

    def on_choice_list_chosen(self, event: ChoiceList.Chosen) -> None:
        ident = event.choice.id
        restore, walls, keep = self.flags["restore"], self.flags["walls"], self.flags["keepaudio"]
        if ident == "back":
            self.app.pop_screen()
        elif ident == "preview":
            self.app.run_job(jobs.uninstall_job(restore, walls, keep, dry_run=True), needs_sudo=False)
        elif ident == "go":
            lines = [
                f"Restaurar respaldos: {'Sí' if restore else 'No'}",
                f"Quitar OozeWalls: {'Sí' if walls else 'No'}",
                f"Conservar OozeAudio: {'Sí' if keep else 'No'}",
            ]
            self.app.confirm(
                "Resumen de la desinstalación", lines, "Desinstalar",
                lambda ok: ok and self.app.run_job(jobs.uninstall_job(restore, walls, keep, dry_run=False), needs_sudo=False),
                danger=True,
            )

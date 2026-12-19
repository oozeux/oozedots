from rich.text import Text
from textual.app import ComposeResult
from textual.binding import Binding
from textual.containers import Horizontal, Vertical
from textual.screen import Screen
from textual.widgets import Static

from .. import system
from ..widgets import (
    HOME_GENERAL, MUTED, OK, WARN, ERR, Choice, ChoiceList, Frame, Header, KeyBar,
    Spinner, context_for, load_logo, status_mark,
)

# ── Módulo: home ──

NEEDS_INSTALL = "Disponible cuando haya una instalación."


class HomeScreen(Screen):
    BINDINGS = [
        Binding("i", "go('install')", "Instalar"),
        Binding("a", "go('update')", "Actualizar"),
        Binding("d", "go('uninstall')", "Desinstalar"),
        Binding("r", "go('logs')", "Registros"),
        Binding("q", "go('quit')", "Salir"),
    ]

    def __init__(self):
        super().__init__()
        self.logo = load_logo()
        self.menu_items: list[Choice] = []
        self.first_load = True

    # ── Bloque: composición ──

    def compose(self) -> ComposeResult:
        with Frame():
            yield Header("Inicio", self.app.info.label)
            with Horizontal(id="body"):
                with Vertical(id="home-main"):
                    yield Static(id="welcome")
                    with Horizontal(id="check-row"):
                        yield Spinner(id="check-spin")
                        yield Static("", id="check-text")
                    yield ChoiceList(id="menu")
                if self.logo is not None:
                    yield Static(self.logo, id="logo")
            yield KeyBar(HOME_GENERAL)

    def on_mount(self) -> None:
        menu = self.query_one("#menu", ChoiceList)
        menu.focus()
        self.query_one("#check-row").display = False
        self.build_menu()
        self.query_one(KeyBar).show(context_for(menu))
        self.on_resize()
        self.refresh_all()

    def on_resize(self, event=None) -> None:
        for logo in self.query("#logo"):
            logo.display = self.size.width >= 92

    def on_screen_resume(self) -> None:
        self.refresh_all()

    # ── Bloque: menú ──

    def build_menu(self) -> None:
        st = self.app.status
        news = self.app.check.state == "news"
        on = st.installed
        first = Choice(
            "install",
            "Instalar de nuevo" if on else "Empezar",
            key="1",
            card=True,
            detail=(
                ("Vuelve a elegir qué instalar.", "No se cambia nada hasta que tú lo confirmes.")
                if on
                else ("Te guío paso a paso, en 4 pasos.", "No se cambia nada hasta que tú lo confirmes.")
            ),
        )
        update_desc = NEEDS_INSTALL.lower().rstrip(".")
        if on:
            update_desc = "hay novedades: " + (self.app.check.message or "actualiza cuando quieras") if news else "busca novedades y actualiza"
        items = [
            first,
            Choice("test", "Probar sin cambiar nada", key="2", desc="simula todo y te cuenta qué haría"),
            Choice("update", "Actualizar", key="3", desc=update_desc, enabled=on, note=NEEDS_INSTALL),
            Choice("uninstall", "Desinstalar", key="4", desc="quita los enlaces que creó el instalador" if on else NEEDS_INSTALL.lower().rstrip("."), enabled=on, note=NEEDS_INSTALL),
            Choice("logs", "Registros", key="5", inline=True),
            Choice("help", "Ayuda", key="6", inline=True),
            Choice("quit", "Salir", key="0", inline=True),
        ]
        self.menu_items = items
        menu = self.query_one("#menu", ChoiceList)
        keep = menu.current.id if menu.current and not self.first_load else ("update" if on else "install")
        menu.set_items(items, focus_id=keep)

    # ── Bloque: estado ──

    def refresh_all(self) -> None:
        self.run_worker(self.load_status(), exclusive=True, group="status")

    async def load_status(self) -> None:
        import asyncio
        status = await asyncio.to_thread(system.read_status)
        self.app.status = status
        self.query_one("#welcome", Static).update(self.render_welcome(status))
        self.build_menu()
        self.first_load = False
        self.query_one("#check-row").display = status.installed
        if status.installed:
            self.run_worker(self.load_check(), exclusive=True, group="check")

    async def load_check(self) -> None:
        self.show_check(system.CheckResult("running"))
        result = await system.check_updates()
        self.app.check = result
        self.show_check(result)
        self.build_menu()

    def show_check(self, result: system.CheckResult) -> None:
        spin = self.query_one("#check-spin", Spinner)
        text = self.query_one("#check-text", Static)
        spin.display = result.state == "running"
        if result.state == "running":
            spin.start()
            text.update(Text("Buscando novedades…", style=MUTED))
            return
        spin.stop()
        line = {
            "news": ("▲ Hay novedades" + (f": {result.message}" if result.message else ""), f"bold {WARN}"),
            "ok": ("✓ Todo al día", OK),
            "error": ("✗ No se pudo comprobar" + (f" ({result.message})" if result.message else ""), ERR),
        }.get(result.state, ("", ""))
        text.update(Text(line[0], style=line[1]))

    def render_welcome(self, st: system.Status) -> Text:
        out = Text()
        if not st.installed:
            out.append("Bienvenido. Aún no hay nada instalado.")
            return out
        info = self.app.info
        out.append("Todo instalado en " + info.label + ("  (solo enlaces)" if info.link_only else "") + "\n")
        details = []
        if st.branch != "—":
            details.append(f"Rama {st.branch}  {st.head}  {st.when}")
        if st.last != "—":
            details.append(f"Última actualización {st.last}")
        if details:
            out.append("   ·   ".join(details) + "\n", style=MUTED)
        for name, ok in (("OozeShell", st.shell), ("OozeAudio", st.audio), ("OozeWalls", st.walls), ("Núcleo nativo", st.native)):
            out.append_text(status_mark(ok))
            out.append(name + "   ")
        return out

    # ── Bloque: acciones ──

    def on_choice_list_chosen(self, event: ChoiceList.Chosen) -> None:
        self.action_go(event.choice.id)

    def action_go(self, target: str) -> None:
        item = next((c for c in self.menu_items if c.id == target), None)
        if item and not item.enabled:
            self.app.notify(item.note, severity="warning")
            return
        self.app.navigate(target)

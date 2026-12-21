from rich.text import Text
from textual.app import ComposeResult
from textual.binding import Binding
from textual.containers import Horizontal, Vertical, VerticalScroll
from textual.screen import Screen
from textual.widgets import Static

from .. import system
from ..widgets import (
    ACCENT, FAINT, HOME_GENERAL, MUTED, OK, WARN, ERR, Choice, ChoiceList, Frame, Header, KeyBar,
    Panel, Spinner, context_for, load_logo, status_mark,
)

# ── Módulo: home ──

NEEDS_INSTALL = "Disponible cuando haya una instalación."
WIDE_FROM = 100
LOW_DISK_GB = 5
CHROME_ROWS = 12

PARTS = (
    ("shell", "OozeShell", "escritorio"),
    ("audio", "OozeAudio", "audio y ecualizador"),
    ("walls", "OozeWalls", "fondos en vivo"),
    ("native", "Núcleo nativo", "animaciones en C++"),
)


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
        self.machine = system.Machine()

    # ── Bloque: composición ──

    def compose(self) -> ComposeResult:
        with Frame(classes="fit"):
            yield Header("Inicio", self.app.info.label, "Centro de control de tus dotfiles")
            with VerticalScroll(id="home-scroll"):
                with Horizontal(id="home-cols"):
                    with Vertical(id="home-main"):
                        yield Static(id="welcome")
                        with Horizontal(id="check-row"):
                            yield Spinner(id="check-spin")
                            yield Static("", id="check-text")
                        yield ChoiceList(id="menu", stack=True, spacing=1)
                        yield Panel("Sobre esta opción", id="preview")
                    with Vertical(id="home-side"):
                        if self.logo is not None:
                            yield Static(self.logo, id="logo")
                        yield Panel("Tu equipo", id="machine")
                        yield Panel("Componentes", id="parts")
            yield KeyBar(HOME_GENERAL)

    def on_mount(self) -> None:
        menu = self.query_one("#menu", ChoiceList)
        menu.focus()
        self.query_one("#check-row").display = False
        self.build_menu()
        self.query_one(KeyBar).show(context_for(menu))
        self.on_resize()
        self.refresh_all()
        self.run_worker(self.load_machine(), exclusive=True, group="machine")

    def on_resize(self, event=None) -> None:
        wide = self.size.width >= WIDE_FROM
        self.query_one("#home-scroll").styles.max_height = max(8, self.size.height - CHROME_ROWS)
        self.set_class(not wide, "narrow")
        for logo in self.query("#logo"):
            logo.display = wide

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

    # ── Bloque: paneles ──

    async def load_machine(self) -> None:
        import asyncio
        self.machine = await asyncio.to_thread(system.read_machine)
        self.render_machine()

    def render_machine(self) -> None:
        info = self.app.info
        box = self.machine
        low = 0 < box.disk_free_gb < LOW_DISK_GB
        disk = Text(box.disk, style=WARN if low else "")
        if low:
            disk.append("  ▲ poco espacio", style=WARN)
        rows = [
            ("Sistema", info.label + ("  (solo enlaces)" if info.link_only else "")),
            ("Equipo", box.host),
            ("Kernel", box.kernel),
            ("Sesión", box.session),
            ("GPU", box.gpu),
            ("Memoria", box.memory),
            ("Disco", disk),
        ]
        self.query_one("#machine", Panel).show_rows(rows)

    def render_parts(self, st: system.Status) -> None:
        panel = self.query_one("#parts", Panel)
        panel.border_title = "Componentes" if st.installed else "Qué incluye"
        width = max(len(name) for _, name, _ in PARTS)
        lines = []
        for key, name, desc in PARTS:
            line = status_mark(getattr(st, key))
            line.append(name.ljust(width) + "  ")
            line.append(desc, style=MUTED)
            lines.append(line)
        panel.show_lines(lines)

    def preview_for(self, target: str) -> tuple[str, list[str]]:
        on = self.app.status.installed
        link_only = self.app.info.link_only
        base = (
            "Solo enlaza tus dotfiles (sin tocar paquetes)."
            if link_only
            else "Instala dependencias y enlaza tus dotfiles."
        )
        table = {
            "install": (
                "Instalar de nuevo" if on else "Instalación guiada",
                ["Vuelves a elegir perfil y componentes." if on else "Eliges perfil y componentes en 4 pasos.", base, "Antes de aplicar ves un resumen y confirmas tú."],
            ),
            "test": (
                "Prueba sin riesgo",
                ["Ejecuta el instalador real en una copia aislada.", "Tu sistema y tu carpeta personal no cambian.", "Al final te cuenta qué habría tocado."],
            ),
            "update": (
                "Actualizar",
                ["Busca commits nuevos en el repositorio.", "Extrae OozeShell si cambió y recompila lo necesario.", "Lo que cambia algo pide confirmación."] if on else [NEEDS_INSTALL],
            ),
            "uninstall": (
                "Desinstalar",
                ["Quita los enlaces que creó el instalador.", "Puedes restaurar respaldos y conservar OozeAudio.", "Ves una vista previa y confirmas antes."] if on else [NEEDS_INSTALL],
            ),
            "logs": ("Registros", ["Historial de cada ejecución.", "Se guardan en ~/.local/state/oozedots/logs."]),
            "help": ("Ayuda", ["Lista de teclas y cómo moverte.", "También con ? en cualquier pantalla."]),
            "quit": ("Salir", ["Cierra el centro de control.", "Si hay una tarea en curso, se cancela."]),
        }
        return table.get(target, ("", []))

    def on_choice_list_highlighted(self, event: ChoiceList.Highlighted) -> None:
        title, lines = self.preview_for(event.choice.id)
        for panel in self.query("#preview"):
            head = Text(title, style=f"bold {ACCENT}")
            body = []
            for line in lines:
                row = Text("▸ ", style=FAINT)
                row.append(line, style="#c8c8c8")
                body.append(row)
            panel.show_lines([head, *body])

    # ── Bloque: estado ──

    def refresh_all(self) -> None:
        self.run_worker(self.load_status(), exclusive=True, group="status")

    async def load_status(self) -> None:
        import asyncio
        status = await asyncio.to_thread(system.read_status)
        self.app.status = status
        self.query_one("#welcome", Static).update(self.render_welcome(status))
        self.render_parts(status)
        self.build_menu()
        menu = self.query_one("#menu", ChoiceList)
        if menu.current:
            self.on_choice_list_highlighted(ChoiceList.Highlighted(menu.current))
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
            out.append("Bienvenido.", style=f"bold {ACCENT}")
            out.append(" Aún no hay nada instalado.")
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

from rich.text import Text
from textual.app import ComposeResult
from textual.binding import Binding
from textual.containers import Vertical
from textual.screen import Screen
from textual.widgets import Static

from .. import jobs
from ..options import SWITCH_NAMES, InstallOptions, install_plan
from ..widgets import (
    ACCENT, MUTED, OK, FAINT, Card, Choice, ChoiceList, Frame, Header, KeyBar, Stepper, context_for,
)
from .modals import PickModal

# ── Módulo: wizard ──

PROFILES = (
    ("recommended", "Recomendado", "lo que usa el autor; lo mejor para empezar"),
    ("minimal", "Mínimo", "solo lo necesario para que funcione"),
    ("custom", "A mi manera", "eliges cada componente (paso extra)"),
)
GROUPS = (
    ("terms", "Terminales", "La terminal es la ventana donde se escriben comandos."),
    ("dev", "Desarrollo", "Neovim, VSCodium, LazyGit, GitHub CLI, JDK, uv, ruff y más."),
    ("gaming", "Juegos", "Lutris, Wine, GameMode, MangoHud, PrismLauncher."),
    ("util", "Utilidades", "Archivos, imágenes, discos USB, cursor Bibata y más."),
)


# ── Bloque: textos de cada paso ──


def includes(opts: InstallOptions, info) -> Text:
    rows = [(True, "OozeShell (barra, lanzador, notificaciones)")]
    if info.is_arch:
        rows.append((True, "Paquetes base y servicios de red, Bluetooth y energía" if opts.services else "Paquetes base"))
        if opts.update:
            rows.append((True, "Actualizar el sistema antes de instalar"))
    rows.append((opts.oozeaudio, "OozeAudio: ecualizador y volumen por aplicación"))
    rows.append((True, "Enlaces a tus configuraciones"))
    heavy = [name for name, on in (("Núcleo nativo", opts.native), ("OozeWalls", opts.oozewalls)) if on]
    if heavy:
        rows.append((True, " y ".join(heavy) + ": tardan unos minutos"))
    else:
        rows.append((False, "Núcleo nativo y OozeWalls: opcionales, tardan unos minutos"))
    text = Text()
    for index, (on, label) in enumerate(rows):
        if index:
            text.append("\n")
        text.append("✓ " if on else "· ", style=OK if on else FAINT)
        text.append(label, style="" if on else MUTED)
    return text


def summary_text(lines: list[str]) -> Text:
    text = Text()
    for index, line in enumerate(lines):
        if index:
            text.append("\n")
        label, sep, value = line.partition(": ")
        if sep:
            text.append(label + ": ", style=MUTED)
            text.append(value)
        else:
            text.append(line)
    return text


# ── Bloque: pantalla ──


class WizardScreen(Screen):
    BINDINGS = [
        Binding("escape", "back", "Volver"),
        Binding("pageup", "scroll(-1)", show=False),
        Binding("pagedown", "scroll(1)", show=False),
    ]

    def __init__(self, mode: str = "install"):
        super().__init__()
        self.mode = mode
        self.page = "profile"
        self.profile = "recommended"
        self.custom_opts: InstallOptions | None = None
        self.opts = InstallOptions.profile("recommended", self.app.info)

    # ── Bloque: composición ──

    def compose(self) -> ComposeResult:
        with Frame():
            yield Header("", self.app.info.label, id="head")
            with Vertical(id="body"):
                yield Stepper(id="stepper")
                yield Static("", id="question")
                yield ChoiceList(id="choices")
                yield Card(id="side")
                yield Static("", id="note")
            yield KeyBar()

    def on_mount(self) -> None:
        self.show("profile")

    @property
    def last_label(self) -> str:
        return "Probar" if self.mode == "test" else "Instalar"

    def labels(self) -> list[str]:
        base = ["Bienvenida", "Perfil", "Revisión", self.last_label]
        if self.profile == "custom":
            base.insert(2, "Componentes")
        return base

    def show(self, page: str) -> None:
        self.page = page
        labels = self.labels()
        names = {"profile": "Perfil", "custom": "Componentes", "review": "Revisión"}
        current = labels.index(names[page])
        self.query_one("#head", Header).section = f"{'Probar' if self.mode == 'test' else 'Instalar'} · paso {current + 1} de {len(labels)}"
        self.query_one("#stepper", Stepper).set(labels, current)
        getattr(self, f"page_{page}")()
        choices = self.query_one("#choices", ChoiceList)
        choices.focus()
        self.query_one(KeyBar).show(context_for(choices))

    # ── Bloque: paso Perfil ──

    def page_profile(self) -> None:
        question = "¿Qué quieres probar?" if self.mode == "test" else "¿Qué tipo de instalación quieres?"
        self.query_one("#question", Static).update(Text(question))
        choices = self.query_one("#choices", ChoiceList)
        choices.digits = "move"
        choices.enter = "continuar"
        choices.styles.height = "auto"
        choices.set_items(
            [Choice(ident, label, key=str(n), desc=desc) for n, (ident, label, desc) in enumerate(PROFILES, 1)],
            focus_id=self.profile,
        )
        self.query_one("#body").move_child(self.query_one("#side", Card), after=choices)
        self.query_one("#side", Card).display = True
        self.query_one("#side", Card).styles.margin = (1, 0, 0, 0)
        self.query_one("#note", Static).display = True
        self.query_one("#note", Static).update(Text("Tus archivos actuales se respaldan como nombre.bak-fecha.", style=MUTED))
        self.preview(self.profile)

    def preview(self, ident: str) -> None:
        info = self.app.info
        label = next(label for key, label, _ in PROFILES if key == ident)
        card = self.query_one("#side", Card)
        if ident == "custom":
            card.set(f"Qué incluye «{label}»", Text("Empiezas desde lo recomendado y cambias lo que quieras.", style=MUTED))
        else:
            card.set(f"Qué incluye «{label}»", includes(InstallOptions.profile(ident, info), info))

    def on_choice_list_highlighted(self, event: ChoiceList.Highlighted) -> None:
        if self.page == "profile":
            self.preview(event.choice.id)

    # ── Bloque: paso Componentes ──

    def page_custom(self) -> None:
        self.query_one("#question", Static).update(Text("Elige qué instalar. Espacio marca o desmarca."))
        choices = self.query_one("#choices", ChoiceList)
        choices.digits = "choose"
        choices.enter = "marcar o continuar"
        choices.styles.height = "1fr"
        choices.set_items(self.custom_items())
        self.query_one("#side", Card).display = False
        self.query_one("#note", Static).display = False

    def custom_items(self) -> list[Choice]:
        o, info, catalog = self.opts, self.app.info, self.app.catalog
        items: list[Choice] = []

        def title(text: str) -> None:
            items.append(Choice("t:" + text, text, title=True))

        def toggle(attr: str, label: str, desc: str) -> None:
            items.append(Choice(attr, label, desc=desc, check=getattr(o, attr)))

        if info.is_arch:
            title("Sistema")
            if not info.aur_helper:
                toggle("paru", "Instalar el ayudante 'paru'", "Algunos programas solo están en el AUR.")
            toggle("update", "Actualizar el sistema antes", "Ejecuta sudo pacman -Syu; puede tardar.")
        title("Escritorio")
        if info.is_arch:
            toggle("services", "Red, Bluetooth y energía", "NetworkManager, Bluetooth y power-profiles-daemon.")
            toggle("waybar", "Instalar Waybar", "Barra opcional: OozeShell trae la suya.")
            toggle("oozelogin", "Pantalla de inicio OozeLogin", "Reemplaza tu gestor de sesión.")
        toggle("legacy", "swaync, swayosd y wlogout", "OozeShell ya los reemplaza; solo si los quieres.")
        if info.is_arch:
            title("Programas extra")
            for group, name, _ in GROUPS:
                chosen = getattr(o, group)
                total = len(catalog.get(group, []))
                items.append(Choice("pick:" + group, name, desc=f"{len(chosen)} de {total} elegidos  ›"))
            title("Hardware e integraciones")
            toggle("suwayomi", "Servidor de manga Suwayomi", "Paquete del AUR controlado desde OozeShell.")
            toggle("nvidia", "Variables de Nvidia en Hyprland", "Se detectó una GPU Nvidia." if info.nvidia else "No se detectó una GPU Nvidia.")
            if info.eac_available:
                toggle("eac", "Easy Anti-Cheat (play-fortnite)", "Solo CachyOS; no toca tu arranque.")
        title("Componentes opcionales")
        toggle("oozeaudio", "OozeAudio (importante)", "Ecualizador y volumen por aplicación.")
        toggle("native", "Núcleo nativo de animaciones", "Módulo en C++, cerca de 1 minuto. Funciona sin él.")
        toggle("oozewalls", "Motor de fondos OozeWalls", "Escrito en Rust; tarda unos minutos.")
        title("Archivos existentes")
        items.append(Choice("conflict", "Respaldar mis archivos", desc="como nombre.bak-fecha; si lo desmarcas, se conservan", check=o.conflict == "backup"))
        title("Seguir")
        items.append(Choice("next", "Continuar", key="1", desc="ir a la revisión"))
        return items

    def on_choice_list_toggled(self, event: ChoiceList.Toggled) -> None:
        ident = event.choice.id
        if ident == "conflict":
            self.opts.conflict = "backup" if event.choice.check else "skip"
        elif ident in SWITCH_NAMES:
            setattr(self.opts, ident, bool(event.choice.check))
        if ident == "suwayomi" and not event.choice.check:
            self.opts.suwayomi_start = False

    # ── Bloque: paso Revisión ──

    def page_review(self) -> None:
        info = self.app.info
        test = self.mode == "test"
        self.query_one("#question", Static).update(Text("Revisa antes de empezar. Aún no se ha cambiado nada."))
        lines = self.opts.summary(info, self.app.catalog)
        card = self.query_one("#side", Card)
        choices = self.query_one("#choices", ChoiceList)
        self.query_one("#body").move_child(card, before=choices)
        card.display = True
        card.styles.margin = (0, 0, 1, 0)
        card.set("Resumen", summary_text(lines))
        choices.digits = "choose"
        choices.enter = "elegir"
        choices.styles.height = "auto"
        if test:
            items = [
                Choice("emulate", "Probar ahora", key="1", desc="no cambia nada en tu equipo"),
                Choice("preview", "Ver el plan", key="2", desc="lista lo que haría, sin ejecutar nada"),
            ]
        else:
            items = [
                Choice("install", "Instalar ahora", key="1", desc="aplica los cambios del resumen"),
                Choice("emulate", "Probar sin cambiar nada", key="2", desc="simula todo y te cuenta qué haría"),
                Choice("preview", "Ver el plan", key="3", desc="lista lo que haría, sin ejecutar nada"),
            ]
        choices.set_items(items)
        note = self.query_one("#note", Static)
        note.display = True
        note.update(Text("Esc vuelve a cambiar algo. Av Pág / Re Pág desplazan el resumen.", style=MUTED))

    # ── Bloque: acciones ──

    def on_choice_list_chosen(self, event: ChoiceList.Chosen) -> None:
        ident = event.choice.id
        if self.page == "profile":
            self.profile = ident
            self.pick_profile()
        elif self.page == "custom":
            if ident == "next":
                self.show("review")
            elif ident.startswith("pick:"):
                self.open_pick(ident.removeprefix("pick:"))
        elif ident in ("install", "emulate", "preview"):
            self.launch(ident)

    def pick_profile(self) -> None:
        info = self.app.info
        if self.profile == "custom":
            if self.custom_opts is None:
                self.custom_opts = InstallOptions.profile("recommended", info)
            self.opts = self.custom_opts
            self.show("custom")
        else:
            self.opts = InstallOptions.profile(self.profile, info)
            self.show("review")

    def open_pick(self, group: str) -> None:
        name = next(label for key, label, _ in GROUPS if key == group)
        items = self.app.catalog.get(group, [])

        def done(result) -> None:
            if result is not None:
                setattr(self.opts, group, result)
            choices = self.query_one("#choices", ChoiceList)
            choices.set_items(self.custom_items(), focus_id="pick:" + group)
            choices.focus()

        self.app.push_screen(PickModal(name, items, getattr(self.opts, group)), done)

    def launch(self, action: str) -> None:
        info = self.app.info
        preset = self.app.write_preset(self.opts.to_preset())
        plan = install_plan(self.opts, info)
        real = action == "install"
        job = jobs.install_job(preset, dry_run=action == "preview", emulate=action == "emulate", plan=plan)
        self.app.run_job(job, needs_sudo=info.is_arch and real)

    def action_scroll(self, direction: int) -> None:
        card = self.query_one("#side", Card)
        if card.display:
            card.scroll_page_down() if direction > 0 else card.scroll_page_up()

    def action_back(self) -> None:
        if self.page == "review" and self.profile == "custom":
            self.show("custom")
        elif self.page in ("review", "custom"):
            self.show("profile")
        else:
            self.app.pop_screen()

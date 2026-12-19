from dataclasses import dataclass

from rich.cells import cell_len
from rich.text import Text
from textual.binding import Binding
from textual.containers import Vertical, VerticalScroll
from textual.message import Message
from textual.reactive import reactive
from textual.widget import Widget
from textual.widgets import Static

from . import config

# ── Módulo: widgets ──

ACCENT = "#56c8d8"
ACCENT_DIM = "#3c8a96"
SELECT = "#2f6fdf"
OK = "#5fd38d"
WARN = "#f0c040"
KEY2 = "#e8913a"
ERR = "#f07178"
MUTED = "#8a8a8a"
FAINT = "#5c5c5c"
RULE = "#4a4a4a"

GENERAL = (("Tab", "siguiente"), ("Esc", "volver"), ("?", "ayuda"))
HOME_GENERAL = (("Tab", "siguiente"), ("q", "salir"), ("?", "ayuda"))
RUN_GENERAL = ()
RUN_CONTEXT = (("C", "cancelar"), ("L", "registro"))
DONE_CONTEXT = (("Enter", "volver al inicio"), ("L", "registro"))
CONTEXT = (
    ("SelectionList", (("↑ ↓", "moverte"), ("Espacio", "marcar o desmarcar"), ("Esc", "listo"))),
    ("RichLog", (("↑ ↓", "desplazar"), ("Re Pág / Av Pág", "saltar"))),
)


def context_for(widget) -> tuple:
    hints = getattr(widget, "hints", None)
    if hints:
        return hints
    names = {cls.__name__ for cls in type(widget).__mro__}
    for name, items in CONTEXT:
        if name in names:
            return items
    return ()


def load_logo() -> Text | None:
    try:
        raw = config.LOGO.read_text(encoding="utf-8")
    except OSError:
        return None
    logo = Text.from_ansi(raw.replace("\\e", "\x1b"))
    logo.rstrip()
    return logo


def status_mark(ok: bool) -> Text:
    return Text("✓ ", style=OK) if ok else Text("· ", style=FAINT)


# ── Bloque: estructura ──


class Frame(Vertical):
    DEFAULT_CSS = "Frame { width: 100%; max-width: 104; height: 100%; }"


class Header(Widget):
    DEFAULT_CSS = "Header { height: 2; padding: 0 1; border-bottom: solid #4a4a4a; }"
    section = reactive("")
    tail = reactive("")

    def __init__(self, section: str, tail: str = "", **kwargs):
        super().__init__(**kwargs)
        self.section = section
        self.tail = tail

    def render(self) -> Text:
        text = Text(no_wrap=True, overflow="ellipsis")
        text.append("◆ OOZEDOTS", style=f"bold {ACCENT}")
        text.append(" · ", style=FAINT)
        text.append(self.section, style="bold")
        gap = self.content_size.width - text.cell_len - cell_len(self.tail)
        if self.tail and gap > 1:
            text.append(" " * gap)
            text.append(self.tail, style=MUTED)
        return text


class KeyBar(Static):
    DEFAULT_CSS = "KeyBar { height: 3; padding: 0 1; border-top: solid #4a4a4a; }"

    def __init__(self, general=GENERAL, **kwargs):
        super().__init__("", **kwargs)
        self.general = general
        self.context = ()
        self.extra = ""

    def on_mount(self) -> None:
        if not self.general:
            self.styles.height = 2
        self.show(self.context, self.extra)

    def show(self, context=(), extra: str = "") -> None:
        self.context = context
        self.extra = extra
        text = Text(no_wrap=True, overflow="ellipsis")
        if context or extra:
            text.append("Ahora: ", style=MUTED)
        for key, label in context:
            if key:
                text.append(key, style=f"bold {WARN}")
                text.append(f" {label}   ")
            else:
                text.append(f"{label}   ")
        if extra:
            text.append(f"·  {extra}", style=MUTED)
        if self.general:
            text.append("\n")
            for key, label in self.general:
                text.append(key, style=f"bold {KEY2}")
                text.append(f" {label}   ", style=MUTED)
        self.update(text)


class Stepper(Static):
    DEFAULT_CSS = "Stepper { height: 1; }"

    def __init__(self, steps=(), current: int = 0, **kwargs):
        super().__init__("", **kwargs)
        self.set(steps, current)

    def set(self, steps, current: int) -> None:
        text = Text(no_wrap=True, overflow="ellipsis")
        for index, name in enumerate(steps):
            if index:
                text.append("  ")
            if index < current:
                text.append(f"✓ {name}", style=OK)
            elif index == current:
                text.append(f"▸ {name.upper()}", style=f"bold {ACCENT}")
            else:
                text.append(f"· {name}", style=MUTED)
        self.update(text)


class Card(VerticalScroll, can_focus=False):
    DEFAULT_CSS = """
    Card { height: 1fr; min-height: 4; border: round #3c8a96; border-title-color: #56c8d8; padding: 0 1; }
    Card Static { height: auto; }
    """

    def __init__(self, *args, **kwargs):
        super().__init__(*args, **kwargs)
        self._text = ""

    def compose(self):
        yield Static(self._text)

    def set(self, title: str, text) -> None:
        self._text = text
        self.border_title = title
        plain = text.plain if isinstance(text, Text) else str(text)
        self.styles.max_height = plain.count("\n") + 3
        for inner in self.query(Static):
            inner.update(text)


class Spinner(Static):
    DEFAULT_CSS = "Spinner { width: 2; height: 1; color: #56c8d8; }"

    def __init__(self, *args, **kwargs):
        super().__init__("", *args, **kwargs)
        self._frame = 0
        self._timer = None

    def on_mount(self) -> None:
        self._timer = self.set_interval(0.08, self._tick, pause=True)

    def _tick(self) -> None:
        self._frame = (self._frame + 1) % len(config.SPINNER_FRAMES)
        self.update(config.SPINNER_FRAMES[self._frame])

    def start(self) -> None:
        if self._timer:
            self._timer.resume()
        self.update(config.SPINNER_FRAMES[self._frame])

    def stop(self, mark: str = "") -> None:
        if self._timer:
            self._timer.pause()
        self.update(mark)


class ProgressLine(Static):
    DEFAULT_CSS = "ProgressLine { height: 1; }"

    def __init__(self, **kwargs):
        super().__init__("", **kwargs)
        self.value = 0.0
        self.pulse: int | None = None

    def set(self, value: float, pulse: int | None = None) -> None:
        self.value = value
        self.pulse = pulse
        self.update(self.draw())

    def draw(self) -> Text:
        width = max(10, min(40, (self.size.width or 60) - 10))
        text = Text(no_wrap=True)
        if self.pulse is None:
            filled = round(width * self.value)
            text.append("█" * filled, style=OK)
            text.append("░" * (width - filled), style=FAINT)
            text.append(f"  {round(self.value * 100):>3} %", style="bold")
            return text
        block = 6
        span = width - block
        phase = self.pulse % (2 * span)
        pos = phase if phase <= span else 2 * span - phase
        text.append("░" * pos, style=FAINT)
        text.append("█" * block, style=OK)
        text.append("░" * (span - pos), style=FAINT)
        return text


# ── Bloque: lista de opciones ──


@dataclass
class Choice:
    id: str
    label: str
    key: str = ""
    desc: str = ""
    enabled: bool = True
    note: str = ""
    card: bool = False
    inline: bool = False
    check: bool | None = None
    title: bool = False
    detail: tuple = ()


def pad(text: str, width: int) -> str:
    return text + " " * max(0, width - cell_len(text))


class ChoiceList(Widget, can_focus=True):
    DEFAULT_CSS = "ChoiceList { height: auto; }"
    BINDINGS = [
        Binding("up", "move(-1)", show=False),
        Binding("down", "move(1)", show=False),
        Binding("shift+tab", "move(-1)", show=False),
        Binding("tab", "move(1)", show=False),
        Binding("left", "step(-1)", show=False),
        Binding("right", "step(1)", show=False),
        Binding("enter", "choose", show=False),
        Binding("space", "choose", show=False),
    ]

    class Chosen(Message):
        def __init__(self, choice: "Choice"):
            super().__init__()
            self.choice = choice

    class Highlighted(Message):
        def __init__(self, choice: "Choice"):
            super().__init__()
            self.choice = choice

    class Toggled(Message):
        def __init__(self, choice: "Choice"):
            super().__init__()
            self.choice = choice

    def __init__(self, items=(), *, digits: str = "choose", enter: str = "elegir", **kwargs):
        super().__init__(**kwargs)
        self.items: list[Choice] = []
        self.sel = 0
        self.first_line = 0
        self.digits = digits
        self.enter = enter
        self._spans: dict[int, list[tuple[int, int, int]]] = {}
        self._ranges: dict[int, tuple[int, int]] = {}
        self.set_items(items)

    # ── Bloque: estado ──

    @property
    def current(self) -> Choice | None:
        return self.items[self.sel] if self._ok(self.sel) else None

    @property
    def hints(self) -> tuple:
        live = [c for c in self.items if not c.title and c.enabled]
        keys = [c.key for c in live if c.key]
        if self.digits == "move" and keys:
            return ((" ".join(keys), "elegir"), ("Enter", self.enter))
        out = [("↑ ↓", "moverte")]
        if any(c.check is not None for c in live):
            out.append(("Espacio", "marcar"))
        out.append(("Enter", self.enter))
        if keys and not any(c.check is not None for c in live):
            out.append(("", "o pulsa el número"))
        return tuple(out)

    def _ok(self, index: int) -> bool:
        return 0 <= index < len(self.items) and not self.items[index].title and self.items[index].enabled

    def set_items(self, items, focus_id: str | None = None) -> None:
        self.items = list(items)
        found = next((i for i, c in enumerate(self.items) if c.id == focus_id and self._ok(i)), None)
        self.sel = found if found is not None else next((i for i in range(len(self.items)) if self._ok(i)), 0)
        self.first_line = 0
        self.refresh(layout=True)

    def on_mount(self) -> None:
        if self.current:
            self.post_message(self.Highlighted(self.current))

    # ── Bloque: navegación ──

    def _rows(self) -> list[list[int]]:
        rows: list[list[int]] = []
        for i, c in enumerate(self.items):
            if c.title:
                continue
            if c.inline and i > 0 and self.items[i - 1].inline and rows:
                rows[-1].append(i)
            else:
                rows.append([i])
        return [r for r in rows if any(self._ok(i) for i in r)]

    def _go(self, index: int) -> None:
        if index != self.sel:
            self.sel = index
            self.post_message(self.Highlighted(self.items[index]))
        self.refresh()

    def action_move(self, delta: int) -> None:
        rows = self._rows()
        if not rows:
            return
        here = next((n for n, r in enumerate(rows) if self.sel in r), 0)
        col = rows[here].index(self.sel) if self.sel in rows[here] else 0
        target = [i for i in rows[(here + delta) % len(rows)] if self._ok(i)]
        self._go(target[min(col, len(target) - 1)])

    def action_step(self, delta: int) -> None:
        row = next((r for r in self._rows() if self.sel in r), [])
        live = [i for i in row if self._ok(i)]
        if len(live) > 1 and self.sel in live:
            self._go(live[max(0, min(len(live) - 1, live.index(self.sel) + delta))])

    def action_choose(self) -> None:
        choice = self.current
        if choice is None:
            return
        if choice.check is not None:
            choice.check = not choice.check
            self.post_message(self.Toggled(choice))
            self.refresh()
        else:
            self.post_message(self.Chosen(choice))

    def on_key(self, event) -> None:
        char = event.character
        if not char or not char.isdigit():
            return
        for i, c in enumerate(self.items):
            if c.key == char and not c.title:
                event.stop()
                event.prevent_default()
                if not c.enabled:
                    self.app.notify(c.note or "No disponible todavía.", severity="warning")
                    return
                self._go(i)
                if self.digits == "choose":
                    self.action_choose()
                return

    def on_click(self, event) -> None:
        line = event.y + self.first_line
        for x0, x1, i in self._spans.get(line, ()):
            if x0 <= event.x < x1 and self._ok(i):
                self._go(i)
                self.action_choose()
                event.stop()
                return

    # ── Bloque: dibujo ──

    def _head(self, c: Choice, selected: bool) -> str:
        marker = "▸ " if selected else "  "
        if c.check is not None:
            return f"{marker}{'[x]' if c.check else '[ ]'} "
        if c.key:
            return f"{marker}{c.key}  "
        return marker

    def _segment(self, c: Choice, selected: bool, colw: int = 0) -> Text:
        text = Text(no_wrap=True, overflow="ellipsis")
        main = self._head(c, selected) + pad(c.label, colw) + " "
        if not c.enabled:
            text.append(main, style=FAINT)
        elif selected:
            text.append(main, style=f"bold white on {SELECT}")
        else:
            text.append(main)
        return text

    def _layout(self, width: int) -> list[Text]:
        lines: list[Text] = []
        spans: dict[int, list[tuple[int, int, int]]] = {}
        ranges: dict[int, tuple[int, int]] = {}
        plain = [c for c in self.items if not (c.title or c.inline or c.card)]
        colw = max((cell_len(c.label) for c in plain), default=0)
        mark: int | None = None
        n = len(self.items)
        i = 0
        while i < n:
            c = self.items[i]
            if c.title:
                if lines:
                    lines.append(Text(""))
                mark = len(lines)
                lines.append(Text(c.label, style=f"bold {ACCENT}", no_wrap=True))
                i += 1
                continue
            start = mark if mark is not None else len(lines)
            mark = None
            if c.inline:
                line = Text(no_wrap=True, overflow="crop")
                x = 0
                j = i
                while j < n and self.items[j].inline and not self.items[j].title:
                    seg = self._segment(self.items[j], j == self.sel)
                    if j > i:
                        line.append("    ")
                        x += 4
                    spans.setdefault(len(lines), []).append((x, x + seg.cell_len, j))
                    line.append_text(seg)
                    x += seg.cell_len
                    ranges[j] = (start, len(lines))
                    j += 1
                lines.append(line)
                i = j
                continue
            selected = i == self.sel
            if c.card:
                border = ACCENT if selected else ACCENT_DIM
                head = self._head(c, selected)
                first = Text(no_wrap=True)
                first.append(head + c.label + " ", style=f"bold white on {SELECT}" if selected else "bold")
                body = [first] + [Text(" " * cell_len(head) + d, style=MUTED, no_wrap=True) for d in c.detail]
                begin = len(lines)
                lines.append(Text("╭" + "─" * (width - 2) + "╮", style=border, no_wrap=True))
                for content in body:
                    row = Text("│ ", style=border, no_wrap=True)
                    content.truncate(width - 4, overflow="ellipsis", pad=True)
                    row.append_text(content)
                    row.append(" │", style=border)
                    lines.append(row)
                lines.append(Text("╰" + "─" * (width - 2) + "╯", style=border, no_wrap=True))
                for k in range(begin, len(lines)):
                    spans[k] = [(0, width, i)]
                ranges[i] = (start, len(lines) - 1)
                lines.append(Text(""))
                i += 1
                continue
            row = self._segment(c, selected, colw)
            if c.desc:
                shade = FAINT if not c.enabled else ("#c8c8c8" if selected else MUTED)
                row.append("  " + c.desc, style=shade)
            row.truncate(width, overflow="ellipsis")
            spans[len(lines)] = [(0, width, i)]
            ranges[i] = (start, len(lines))
            lines.append(row)
            i += 1
        while lines and not lines[-1].plain:
            lines.pop()
        self._spans = spans
        self._ranges = ranges
        return lines

    def get_content_height(self, container, viewport, width: int) -> int:
        return len(self._layout(max(width, 10)))

    def render(self) -> Text:
        size = self.content_size
        width = max(size.width, 10)
        lines = self._layout(width)
        height = size.height if size.height > 0 else len(lines)
        first, last = self._ranges.get(self.sel, (0, 0))
        if first < self.first_line:
            self.first_line = first
        elif last >= self.first_line + height:
            self.first_line = last - height + 1
        self.first_line = max(0, min(self.first_line, max(0, len(lines) - height)))
        window = lines[self.first_line:self.first_line + height]
        result = Text(no_wrap=True, overflow="crop")
        for k, line in enumerate(window):
            if k:
                result.append("\n")
            clipped_top = k == 0 and self.first_line > 0
            clipped_bottom = k == len(window) - 1 and self.first_line + height < len(lines)
            if clipped_top or clipped_bottom:
                line = line.copy()
                line.truncate(width - 2, overflow="crop", pad=True)
                line.append(" ▲" if clipped_top else " ▼", style=FAINT)
            result.append_text(line)
        return result

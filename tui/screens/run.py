from rich.cells import cell_len
from rich.text import Text
from textual.app import ComposeResult
from textual.binding import Binding
from textual.containers import Vertical
from textual.screen import Screen
from textual.widgets import RichLog, Static

from .. import config, system
from ..jobs import Job
from ..widgets import (
    ACCENT, DONE_CONTEXT, ERR, FAINT, MUTED, OK, RUN_CONTEXT, RUN_GENERAL, WARN,
    Frame, Header, KeyBar, ProgressLine, pad,
)

# ── Módulo: run ──

FRIENDLY = {
    "Preparando el sistema": ("Preparar y comprobar tu sistema", "se revisa tu sistema y, si lo pediste, se actualiza antes de seguir."),
    "Instalando paquetes base": ("Instalar paquetes base", "se instalan los programas que necesita el escritorio. Puede tardar unos minutos."),
    "Terminal y servicios del sistema": ("Terminal y servicios", "se instala tu terminal y se activan los servicios que elegiste."),
    "Paquetes opcionales": ("Programas extra", "se instalan los programas extra que elegiste."),
    "Descomprimiendo OozeShell": ("Descomprimir OozeShell", "se prepara OozeShell: barra, lanzador y notificaciones."),
    "Lista de dependencias": ("Lista de dependencias", "se deja escrita la lista de dependencias para instalarlas a mano."),
    "Enlazando la configuración": ("Enlazar configuraciones", "se crean enlaces desde ~/.config hacia tus dotfiles. Si ya existía algo, se guarda una copia con la fecha."),
    "Últimos ajustes": ("Últimos ajustes", "se aplican los detalles finales y se revisan los accesos."),
    "OozeAudio": ("OozeAudio", "se instala el daemon de audio con su ecualizador; en NixOS también la app gráfica."),
    "Motor OozeWalls": ("Motor OozeWalls", "se compila el motor de fondos. Tarda unos minutos."),
    "OozeLogin": ("Pantalla de inicio OozeLogin", "se instala la pantalla de inicio de sesión."),
}
GENERIC = "esto puede tardar unos minutos; el registro de abajo muestra el detalle."
SIMULATED = "se simula todo; no se cambia nada en tu equipo."


def fmt_time(seconds: int) -> str:
    return f"{seconds // 60:02d}:{seconds % 60:02d}"


class RunScreen(Screen):
    BINDINGS = [
        Binding("c", "cancel", "Cancelar"),
        Binding("escape", "back", "Volver"),
        Binding("enter", "back", "Volver"),
        Binding("l", "show_log", "Registro completo"),
    ]

    def __init__(self, job: Job):
        super().__init__()
        self.job = job
        self.finished = False
        self.frame = 0
        self.titles: dict[str, dict[int, str]] = {"step": {}, "phase": {}}

    # ── Bloque: composición ──

    def compose(self) -> ComposeResult:
        with Frame():
            yield Header(self.job.title, "00:00", id="head")
            with Vertical(id="body"):
                yield Static("", id="steps")
                yield ProgressLine(id="bar")
                yield Static("", id="now")
                log = RichLog(id="log", highlight=False, markup=False, wrap=True, max_lines=5000)
                log.border_title = "Registro en vivo"
                log.border_subtitle = "L abrir completo"
                yield log
            yield KeyBar(RUN_GENERAL)

    def on_mount(self) -> None:
        self.query_one(KeyBar).show(RUN_CONTEXT, "Si algo falla te diré qué hacer")
        self.job.start()
        self.set_interval(0.1, self.tick)

    # ── Bloque: ciclo ──

    def tick(self) -> None:
        job = self.job
        log = self.query_one("#log", RichLog)
        for line in job.poll()[:400]:
            log.write(Text(line))
        self.frame += 1
        self.paint()
        if job.done and not self.finished:
            self.finish()

    def source(self) -> tuple[str, tuple[int, int, str]]:
        job = self.job
        if job.step[1] > 0:
            return "step", job.step
        return "phase", job.phase

    def step_name(self, source: str, number: int) -> tuple[str, str]:
        title = self.titles[source].get(number, "")
        plan = self.job.plan if source == "step" else ()
        if not title and number - 1 < len(plan):
            title = plan[number - 1]
        if not title:
            return ("Paso" if source == "step" else "Fase") + f" {number}", ""
        return FRIENDLY.get(title, (title, ""))[0], title

    def paint(self) -> None:
        job = self.job
        source, (index, total, title) = self.source()
        if total > 0 and index > 0:
            self.titles[source][index] = title
        ok = job.done and job.returncode == 0 and not job.cancelled
        count = total if total > 0 else len(self.titles[source])
        spin = config.SPINNER_FRAMES[self.frame % len(config.SPINNER_FRAMES)]
        names = [self.step_name(source, n)[0] for n in range(1, count + 1)]
        width = max((cell_len(n) for n in names), default=0)
        lines = []
        for n, name in enumerate(names, 1):
            line = Text(no_wrap=True)
            if ok or n < index:
                line.append(f"✓ {n}  {name}", style=OK)
            elif n == index and job.done:
                mark, style = ("▲", WARN) if job.cancelled else ("✗", ERR)
                line.append(f"{mark} {n}  {name}", style=f"bold {style}")
            elif n == index:
                line.append(f"▸ {n}  {pad(name, width)}  ", style=f"bold {ACCENT}")
                line.append(spin, style=ACCENT)
            else:
                line.append(f"· {n}  {name}", style=MUTED)
            lines.append(line)
        if not lines:
            waiting = Text(no_wrap=True)
            if ok:
                waiting.append("✓  Terminado", style=OK)
            elif job.cancelled:
                waiting.append("▲  Cancelado", style=f"bold {WARN}")
            elif job.done:
                waiting.append("✗  Se detuvo antes de empezar los pasos", style=f"bold {ERR}")
            else:
                waiting.append("▸  Trabajando…  ", style=f"bold {ACCENT}")
                waiting.append(spin, style=ACCENT)
            lines.append(waiting)
        steps = Text("\n").join(lines)
        self.query_one("#steps", Static).update(steps)
        done = count if ok else max(index - 1, 0)
        fraction = done / count if count else (1.0 if ok else 0.0)
        self.query_one("#bar", ProgressLine).set(fraction, None if count or job.done else self.frame)
        head = self.query_one("#head", Header)
        head.section = f"{job.title} · {index} de {count}" if count and index else job.title
        head.tail = fmt_time(job.elapsed)
        self.query_one("#now", Static).update(self.now_text(source, index))

    def now_text(self, source: str, index: int) -> Text:
        job = self.job
        text = Text()
        text.append("Qué pasa ahora: " if not job.done else "Resultado: ", style="bold")
        if job.cancelled:
            text.append("cancelado.", style=WARN)
        elif job.done and job.returncode == 0:
            text.append(self.result_text(), style=OK)
        elif job.done:
            text.append(f"falló (código {job.returncode}). Pulsa L para ver el registro completo.", style=ERR)
            last = [line for line in job.full_log().splitlines() if line.strip()][-1:]
            if last:
                text.append("\nÚltima línea: ", style="bold")
                text.append(last[0].strip(), style=MUTED)
        elif "emulate" in job.kind or "preview" in job.kind:
            text.append(SIMULATED)
        else:
            title = self.step_name(source, index)[1] if index else ""
            text.append(FRIENDLY.get(title, ("", GENERIC))[1] or GENERIC)
        return text

    def finish(self) -> None:
        self.finished = True
        self.query_one(KeyBar).show(DONE_CONTEXT)

    def result_text(self) -> str:
        if "emulate" in self.job.kind:
            return "prueba terminada: no se cambió nada en tu equipo."
        if self.job.kind == "check":
            result = system.parse_check(self.job.full_log())
            return {"news": "hay novedades: " + (result.message or "actualiza cuando quieras") + ".", "ok": "todo al día."}.get(result.state, "no se pudo comprobar.")
        return "terminado sin errores."

    # ── Bloque: acciones ──

    def action_cancel(self) -> None:
        if self.job.running:
            self.job.cancel()
            self.query_one("#now", Static).update(Text("Cancelando…", style=f"bold {WARN}"))

    def action_back(self) -> None:
        if self.job.running:
            self.app.notify("Hay una tarea en curso: pulsa C para cancelarla.", severity="warning")
            return
        self.app.pop_to_home()

    def action_show_log(self) -> None:
        from .logs import LogViewScreen
        self.app.push_screen(LogViewScreen(self.job.log_path))

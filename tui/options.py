from dataclasses import dataclass, field

from .catalog import Item, labels
from .system import SystemInfo

# ── Módulo: options ──

PRESET_BOOLS = (
    ("OPT_PARU", "paru"),
    ("OPT_UPDATE", "update"),
    ("OPT_SERVICES", "services"),
    ("OPT_WAYBAR", "waybar"),
    ("OPT_OOZELOGIN", "oozelogin"),
    ("INSTALL_LEGACY", "legacy"),
    ("OPT_SUWAYOMI", "suwayomi"),
    ("OPT_SUWAYOMI_START", "suwayomi_start"),
    ("HAS_NVIDIA", "nvidia"),
    ("OPT_CACHYEAC", "eac"),
    ("OPT_OOZEAUDIO", "oozeaudio"),
    ("OPT_NATIVE", "native"),
    ("OPT_OOZEWALLS", "oozewalls"),
)

PRESET_LISTS = (("TERMS", "terms"), ("DEV", "dev"), ("GAMING", "gaming"), ("UTIL", "util"))

SWITCH_NAMES = tuple(attr for _, attr in PRESET_BOOLS)


# ── Bloque: opciones de instalación ──


@dataclass
class InstallOptions:
    paru: bool = True
    update: bool = False
    services: bool = True
    waybar: bool = False
    oozelogin: bool = False
    legacy: bool = False
    suwayomi: bool = False
    suwayomi_start: bool = False
    nvidia: bool = False
    eac: bool = False
    oozeaudio: bool = True
    native: bool = False
    oozewalls: bool = False
    terms: list[str] = field(default_factory=lambda: ["foot"])
    dev: list[str] = field(default_factory=list)
    gaming: list[str] = field(default_factory=list)
    util: list[str] = field(default_factory=list)
    conflict: str = "backup"

    @classmethod
    def profile(cls, name: str, info: SystemInfo) -> "InstallOptions":
        opts = cls(nvidia=info.nvidia)
        if name == "recommended":
            opts.update = True
        return opts

    def to_preset(self) -> str:
        lines = [f"{key}={'true' if getattr(self, attr) else 'false'}" for key, attr in PRESET_BOOLS]
        lines += [f"{key}={','.join(getattr(self, attr))}" for key, attr in PRESET_LISTS]
        lines.append(f"CONFLICT_POLICY={self.conflict}")
        return "\n".join(lines) + "\n"

    def summary(self, info: SystemInfo, catalog: dict[str, list[Item]]) -> list[str]:
        yes = lambda v: "Sí" if v else "No"
        rows = [f"Sistema: {info.label}" + ("  (solo enlaces)" if info.link_only else "")]
        if info.is_arch:
            rows += [
                f"Actualizar el sistema antes: {yes(self.update)}",
                f"Instalar paru: {yes(self.paru) if not info.aur_helper else 'ya existe ' + info.aur_helper}",
                f"Terminales: {labels(catalog, 'terms', self.terms)}",
                f"Red, Bluetooth y energía: {yes(self.services)}",
                f"Waybar: {yes(self.waybar)}",
                f"OozeLogin: {yes(self.oozelogin)}",
                f"Desarrollo: {labels(catalog, 'dev', self.dev)}",
                f"Juegos: {labels(catalog, 'gaming', self.gaming)}",
                f"Utilidades: {labels(catalog, 'util', self.util)}",
                f"Suwayomi: {yes(self.suwayomi)}",
                f"Variables de Nvidia: {yes(self.nvidia)}",
            ]
        rows += [
            f"swaync, swayosd y wlogout: {yes(self.legacy)}",
            f"OozeAudio: {yes(self.oozeaudio)}",
            f"Núcleo nativo: {yes(self.native)}",
            f"OozeWalls: {yes(self.oozewalls)}",
            "Archivos existentes: " + ("respaldar y reemplazar" if self.conflict == "backup" else "conservar los míos"),
        ]
        return rows



# ── Bloque: plan de pasos ──


def install_plan(opts: InstallOptions, info: SystemInfo) -> tuple:
    if info.is_arch:
        steps = ["Preparando el sistema", "Instalando paquetes base", "Terminal y servicios del sistema", "Paquetes opcionales", "Descomprimiendo OozeShell"]
    else:
        steps = ["Descomprimiendo OozeShell", "Lista de dependencias"]
    steps += ["Enlazando la configuración", "Últimos ajustes"]
    if opts.oozeaudio:
        steps.append("OozeAudio")
    if opts.oozewalls:
        steps.append("Motor OozeWalls")
    if opts.oozelogin:
        steps.append("OozeLogin")
    return tuple(steps)

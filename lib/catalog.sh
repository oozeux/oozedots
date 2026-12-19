if [ -n "${OOZE_CATALOG_LOADED:-}" ]; then return 0; fi
OOZE_CATALOG_LOADED=1

# ── Catálogo de programas ──
declare -A EXTRA_PKGS=(
  ["neovim"]="neovim"
  ["vscodium"]="vscodium-bin"
  ["lazygit"]="lazygit"
  ["github-cli"]="github-cli"
  ["jdk21"]="jdk21-openjdk"
  ["python-pip"]="python-pip"
  ["uv"]="uv"
  ["ruff"]="ruff"
  ["tree"]="tree"
  ["ripgrep"]="ripgrep"
  ["lutris"]="lutris"
  ["wine"]="wine"
  ["gamemode"]="gamemode"
  ["mangohud"]="mangohud"
  ["prismlauncher"]="prismlauncher"
  ["protonplus"]="protonplus"
  ["protontricks"]="protontricks"
  ["goverlay"]="goverlay"
  ["dolphin"]="dolphin"
  ["yazi"]="yazi"
  ["nomacs"]="nomacs"
  ["flatpak"]="flatpak"
  ["vim"]="vim"
  ["wget"]="wget"
  ["pw-viz"]="pw-viz"
  ["udisks2"]="udisks2"
  ["rtkit"]="rtkit"
  ["greetd"]="greetd greetd-tuigreet"
  ["bibata"]="bibata-cursor-theme"
  ["quick3d"]="qt6-quick3d"
)

CATALOG_TERMS=(
  "+foot|foot|Ligera y rápida (recomendada)"
  "kitty|kitty|Fácil de usar y con muchas funciones"
  "alacritty|alacritty|Minimalista y rápida"
  "wezterm|wezterm|Configurable con Lua"
  "ghostty|ghostty|Moderna, con aceleración por GPU"
)

CATALOG_DEV=(
  "neovim|Neovim|Editor de texto para la terminal"
  "vscodium|VSCodium|Editor de código (VS Code sin telemetría)"
  "lazygit|LazyGit|Interfaz de terminal para Git"
  "github-cli|GitHub CLI|El comando gh para usar GitHub"
  "jdk21|JDK 21|Java (OpenJDK 21) para desarrollo"
  "python-pip|Python pip|Instalador de paquetes de Python"
  "uv|uv|Gestor rápido de paquetes y entornos de Python"
  "ruff|ruff|Revisor y formateador de código Python"
  "tree|tree|Muestra las carpetas como un árbol"
  "ripgrep|ripgrep|Búsqueda muy rápida dentro de archivos"
)

CATALOG_GAMING=(
  "lutris|Lutris|Gestor de juegos de varias plataformas"
  "wine|Wine|Ejecuta programas de Windows"
  "gamemode|GameMode|Mejora el rendimiento mientras juegas"
  "mangohud|MangoHud|Muestra FPS y uso del equipo en los juegos"
  "prismlauncher|PrismLauncher|Lanzador de Minecraft"
  "protonplus|ProtonPlus|Gestiona versiones de Proton y Wine"
  "protontricks|Protontricks|Ajustes de Wine para juegos de Steam"
  "goverlay|GOverlay|Interfaz gráfica para MangoHud y similares"
)

CATALOG_UTIL=(
  "dolphin|Dolphin|Administrador de archivos con ventanas"
  "yazi|Yazi|Administrador de archivos para la terminal"
  "nomacs|Nomacs|Visor de imágenes"
  "flatpak|Flatpak|Permite instalar apps en formato Flatpak"
  "vim|Vim|Editor de texto clásico de terminal"
  "wget|wget|Descarga archivos desde la terminal"
  "pw-viz|pw-viz|Muestra las conexiones de audio de PipeWire"
  "udisks2|udisks2|Montaje de discos y memorias USB"
  "bibata|Cursor Bibata|Tema de cursor del ratón"
  "quick3d|Qt Quick 3D|Módulo extra de Qt que antes venía en los extras"
  "rtkit|rtkit|Prioridad de tiempo real para audio (solo se instala)"
  "greetd|greetd y tuigreet|Solo se instalan; no se configuran ni se activan"
)

declare -A EXTRA_LABEL=()
index_catalog() {
  local entry id label
  for entry in "$@"; do
    entry="${entry#+}"
    IFS='|' read -r id label _ <<< "$entry"
    EXTRA_LABEL["$id"]="$label"
  done
}
index_catalog "${CATALOG_TERMS[@]}" "${CATALOG_DEV[@]}" "${CATALOG_GAMING[@]}" "${CATALOG_UTIL[@]}"

ui_labels() {
  local out="" id
  for id in "$@"; do out="${out:+$out, }${EXTRA_LABEL[$id]:-$id}"; done
  printf '%s' "${out:-Ninguno}"
}

extra_packages() {
  local id p
  for id in "${SEL_DEV[@]}" "${SEL_GAMING[@]}" "${SEL_UTIL[@]}"; do
    for p in ${EXTRA_PKGS[$id]:-$id}; do printf '%s\n' "$p"; done
  done | awk '!seen[$0]++'
}

multi_installed() {
  local p
  if ! $IS_ARCH || ! command -v pacman >/dev/null 2>&1; then
    printf 'false'
    return 0
  fi
  for p in ${EXTRA_PKGS[$1]:-$1}; do
    if ! pacman -Qq "$p" >/dev/null 2>&1; then
      printf 'false'
      return 0
    fi
  done
  printf 'true'
}

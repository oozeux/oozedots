#!/usr/bin/env bash

set -uo pipefail
export OOZE_NO_TUI=1

SCRIPT_DIR="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd -P)"
DOTFILES="${DOTFILES:-$HOME/dotfiles}"
INSTALL_SH="$SCRIPT_DIR/install-oozedots.sh"
UPDATE_SH="$SCRIPT_DIR/update-oozedots.sh"
UNINSTALL_SH="$SCRIPT_DIR/uninstall-oozedots.sh"
STATE_HOME="${XDG_STATE_HOME:-$HOME/.local/state}/oozedots"
LOG_DIR="$STATE_HOME/logs"
SHARE_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/oozeshell"
STATE_FILE="$SHARE_DIR/update-state"

IS_ARCH=false
SYS_KIND="other"
SYS_LABEL="Linux"
IS_CACHYOS=false
AUR_HELPER=""
NV_DETECTED=false
EAC_AVAILABLE=false

usage() {
  cat << 'EOF'
Uso: oozedots.sh [sección] [opciones]

  Centro de control de OozeDots: instalar, actualizar y desinstalar desde una
  sola pantalla, también en la consola de Linux (TTY).

  Secciones: inicio, instalar, actualizar, desinstalar, registros, ayuda

  --classic   Menú simple de texto que lanza los scripts clásicos
  -h, --help  Muestra esta ayuda

  Aspecto: OOZE_UI=rich|vt|ascii fuerza los símbolos (por defecto se detecta solo);
  NO_COLOR quita los colores.
EOF
}

# ── Bibliotecas ──
for lib in ui catalog tui; do
  if [ ! -r "$SCRIPT_DIR/lib/$lib.sh" ]; then
    printf 'Falta lib/%s.sh. Descarga de nuevo los dotfiles completos (git pull) y vuelve a ejecutarlo.\n' "$lib" >&2
    exit 1
  fi
done
source "$SCRIPT_DIR/lib/ui.sh"
source "$SCRIPT_DIR/lib/catalog.sh"
source "$SCRIPT_DIR/lib/tui.sh"

# ── Sistema ──
detect_env() {
  local id="" like="" pretty=""
  if [ -r /etc/os-release ]; then
    eval "$(. /etc/os-release; printf 'id=%q like=%q pretty=%q' "${ID:-}" "${ID_LIKE:-}" "${PRETTY_NAME:-}")"
  fi
  SYS_LABEL="${pretty:-Linux}"
  if command -v pacman >/dev/null 2>&1 && { [ -f /etc/arch-release ] || [[ " $id $like " == *" arch "* ]]; }; then
    IS_ARCH=true
    SYS_KIND="arch"
  elif [ "$id" = "nixos" ] || [ -e /etc/NIXOS ]; then
    SYS_KIND="nixos"
  fi
  if [[ "$id $like" == *cachyos* ]]; then IS_CACHYOS=true; fi
  local h
  for h in paru yay; do
    if command -v "$h" >/dev/null 2>&1; then AUR_HELPER="$h"; break; fi
  done
  if grep -qs '0x10de' /sys/class/drm/card*/device/vendor 2>/dev/null; then NV_DETECTED=true; fi
  if $IS_CACHYOS && [ -f "$DOTFILES/cachyos-eac.zsh" ] && [ -f "$DOTFILES/cachyeac.sh" ]; then EAC_AVAILABLE=true; fi
}

# ── Estado ──
ST_INSTALLED=false
ST_BRANCH="—"
ST_HEAD="—"
ST_WHEN="—"
ST_LAST="—"
ST_SHELL=false
ST_AUDIO=false
ST_WALLS=false
ST_NATIVE=false
CHECK_STATE="idle"
CHECK_MSG=""
CHECK_PID=""
CHECK_FILE=""

refresh_status() {
  local link
  ST_INSTALLED=false
  link="$(readlink "$HOME/.config/hypr" 2>/dev/null || true)"
  if [ "$link" = "$DOTFILES/.config/hypr" ]; then ST_INSTALLED=true; fi
  ST_BRANCH="—" ST_HEAD="—" ST_WHEN="—" ST_LAST="—"
  if git -C "$DOTFILES" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    ST_BRANCH="$(git -C "$DOTFILES" rev-parse --abbrev-ref HEAD 2>/dev/null || echo —)"
    ST_HEAD="$(git -C "$DOTFILES" rev-parse --short HEAD 2>/dev/null || echo —)"
    ST_WHEN="$(git -C "$DOTFILES" log -1 --format=%cs 2>/dev/null || echo —)"
  fi
  if [ -f "$STATE_FILE" ]; then ST_LAST="$(date -r "$STATE_FILE" '+%Y-%m-%d %H:%M' 2>/dev/null || echo —)"; fi
  ST_SHELL=false ST_AUDIO=false ST_WALLS=false ST_NATIVE=false
  if [ -f "$DOTFILES/.config/quickshell/OozeShell/shell.qml" ]; then ST_SHELL=true; fi
  if [ -x "$SHARE_DIR/bin/oozeaudio" ] || command -v oozeaudio >/dev/null 2>&1; then ST_AUDIO=true; fi
  if command -v oozewalls >/dev/null 2>&1 || [ -x "$HOME/.local/bin/oozewalls" ]; then ST_WALLS=true; fi
  if [ -d "$SHARE_DIR/qml/OozeShell/Native" ]; then ST_NATIVE=true; fi
}

check_apply_text() {
  local text="$1"
  CHECK_MSG=""
  if [[ "$text" == *"HAY NOVEDADES"* ]]; then
    CHECK_STATE="news"
    if [[ "$text" =~ ([0-9]+)\ commit\(s\)\ nuevos ]]; then CHECK_MSG="${BASH_REMATCH[1]} commits nuevos"; fi
  elif [[ "$text" == *"AL DIA"* ]]; then
    CHECK_STATE="ok"
  else
    CHECK_STATE="error"
  fi
}

check_start() {
  if ! $ST_INSTALLED || [ -n "$CHECK_PID" ]; then return 0; fi
  CHECK_FILE="$(mktemp)"
  CHECK_STATE="running"
  OOZE_UI=plain NO_COLOR=1 timeout 40 bash "$UPDATE_SH" --check >"$CHECK_FILE" 2>&1 </dev/null &
  CHECK_PID=$!
}

check_poll() {
  if [ -z "$CHECK_PID" ] || kill -0 "$CHECK_PID" 2>/dev/null; then return 0; fi
  wait "$CHECK_PID" 2>/dev/null
  check_apply_text "$(<"$CHECK_FILE")"
  rm -f "$CHECK_FILE"
  CHECK_PID=""
  if [ "${SECTIONS[$SECTION]}" = home ] && [ "$MODE" = browse ]; then rebuild; fi
  DIRTY=true
}

# ── Valores del formulario ──
declare -A VAL=()
declare -A OPTS=()
declare -A VST=()
declare -A VSUM=()
R_KIND=()
R_ID=()
R_LABEL=()
R_HELP=()
CUR=0
SCROLL=0

form_reset() { R_KIND=() R_ID=() R_LABEL=() R_HELP=(); }

form_add() {
  R_KIND+=("$1")
  R_ID+=("$2")
  R_LABEL+=("$3")
  R_HELP+=("${4:-}")
}

is_on() { [ "${VAL[$1]:-false}" = true ]; }

toggle_val() {
  if is_on "$1"; then VAL[$1]=false; else VAL[$1]=true; fi
}

choice_v() {
  local -n _cv="$1"
  local id="$2" opts=() idx="${VAL[$2]:-0}"
  IFS='|' read -r -a opts <<< "${OPTS[$id]}"
  _cv="${opts[$idx]:-}"
}

choice_cycle() {
  local id="$1" dir="$2" opts=() n idx="${VAL[$1]:-0}"
  IFS='|' read -r -a opts <<< "${OPTS[$id]}"
  n=${#opts[@]}
  VAL[$id]=$(((idx + dir + n) % n))
}

labels_v() {
  local -n _lv="$1"
  local id out=""
  for id in ${2//,/ }; do out="${out:+$out, }${EXTRA_LABEL[$id]:-$id}"; done
  _lv="${out:-Ninguno}"
}

form_focusable() {
  case "${R_KIND[$1]}" in
    header|info) return 1 ;;
  esac
  return 0
}

form_fix() {
  local n=${#R_KIND[@]} i
  if [ "$n" -eq 0 ]; then CUR=0; return 0; fi
  if [ "$CUR" -ge "$n" ]; then CUR=$((n - 1)); fi
  if [ "$CUR" -lt 0 ]; then CUR=0; fi
  if form_focusable "$CUR"; then return 0; fi
  for ((i = CUR; i < n; i++)); do
    if form_focusable "$i"; then CUR=$i; return 0; fi
  done
  for ((i = CUR; i >= 0; i--)); do
    if form_focusable "$i"; then CUR=$i; return 0; fi
  done
}

form_move() {
  local dir="$1" n=${#R_KIND[@]} i="$CUR"
  while true; do
    i=$((i + dir))
    if [ "$i" -lt 0 ] || [ "$i" -ge "$n" ]; then return 0; fi
    if form_focusable "$i"; then CUR=$i; return 0; fi
  done
}

form_goto_id() {
  local i
  for ((i = 0; i < ${#R_ID[@]}; i++)); do
    if [ "${R_ID[$i]}" = "$1" ]; then CUR=$i; return 0; fi
  done
}

# ── Formularios ──
SECTIONS=(home install update uninstall logs help)
SECTION_LABELS=("Inicio" "Instalar" "Actualizar" "Desinstalar" "Registros" "Ayuda")
SECTION=0
FOCUS="side"
MODE="browse"
NOTE=""
NOTE_UNTIL=0
DIRTY=true
GOT_INT=false
QUIT=false

note() {
  NOTE="$1"
  NOTE_UNTIL=$((SECONDS + 4))
  DIRTY=true
}

status_style_v() {
  local -n _sv="$1"
  case "$2" in
    ok) _sv="$C_GREEN$C_BOLD" ;;
    warn) _sv="$C_YELLOW$C_BOLD" ;;
    err) _sv="$C_RED$C_BOLD" ;;
    dim) _sv="$C_DIM" ;;
    *) _sv="$C_CYAN" ;;
  esac
}

info_add() {
  form_add info "$1" "$2"
  VAL[$1]="$3"
  VST[$1]="${4:-}"
}

build_home() {
  local rec_i="" rec_u=""
  form_reset
  form_add header h1 "Estado"
  info_add h.sys "Sistema" "$SYS_LABEL"
  if $ST_INSTALLED; then
    info_add h.inst "Instalación" "Instalada" ok
  else
    info_add h.inst "Instalación" "Sin instalar" warn
  fi
  info_add h.repo "Repositorio" "$ST_BRANCH $G_SEP $ST_HEAD $G_SEP $ST_WHEN"
  case "$CHECK_STATE" in
    running) info_add h.news "Novedades" "Comprobando${G_ELL}" dim ;;
    ok) info_add h.news "Novedades" "Todo al día" ok ;;
    news) info_add h.news "Novedades" "Hay novedades${CHECK_MSG:+ ($CHECK_MSG)}" warn ;;
    error) info_add h.news "Novedades" "No se pudo comprobar" err ;;
    *) info_add h.news "Novedades" "$G_RING" dim ;;
  esac
  info_add h.last "Última actualización" "$ST_LAST"
  if $ST_SHELL; then info_add h.shell "OozeShell" "Presente" ok; else info_add h.shell "OozeShell" "Falta" err; fi
  if $ST_AUDIO; then info_add h.audio "OozeAudio" "Instalado" ok; else info_add h.audio "OozeAudio" "No instalado" dim; fi
  if $ST_WALLS; then info_add h.walls "OozeWalls" "Instalado" ok; else info_add h.walls "OozeWalls" "No instalado" dim; fi
  if $ST_NATIVE; then info_add h.native "Núcleo nativo" "Compilado" ok; else info_add h.native "Núcleo nativo" "No compilado" dim; fi
  form_add header h2 "Qué quieres hacer"
  if ! $ST_INSTALLED; then rec_i=" (recomendado)"; fi
  if [ "$CHECK_STATE" = news ]; then rec_u=" (recomendado)"; fi
  form_add action home.install "Instalar${rec_i}" "Instala OozeDots: eliges opciones en un formulario y antes de empezar ves un resumen."
  VST[home.install]=$([ -n "$rec_i" ] && echo ok || echo "")
  form_add action home.update "Actualizar${rec_u}" "Descarga las novedades del repositorio y actualiza OozeShell, paquetes y enlaces."
  VST[home.update]=$([ -n "$rec_u" ] && echo ok || echo "")
  form_add action home.uninstall "Desinstalar" "Quita los enlaces a ~/dotfiles. No borra tus archivos ni el repositorio."
  VST[home.uninstall]=""
  form_add action home.recheck "Buscar novedades otra vez" "Consulta el repositorio remoto sin cambiar nada."
  VST[home.recheck]=""
  form_add header h3 "Modo clásico (sin pantalla completa)"
  form_add action home.c_install "Instalador clásico" "Abre install-oozedots.sh con su cuestionario de texto."
  form_add action home.c_update "Actualizador clásico" "Abre update-oozedots.sh con su menú de texto."
  form_add action home.c_uninstall "Desinstalador clásico" "Abre uninstall-oozedots.sh con su confirmación de texto."
  VST[home.c_install]="dim" VST[home.c_update]="dim" VST[home.c_uninstall]="dim"
}

PRESET_MAP=(
  OPT_PARU:i.paru OPT_UPDATE:i.update OPT_SERVICES:i.services OPT_WAYBAR:i.waybar
  OPT_OOZELOGIN:i.oozelogin INSTALL_LEGACY:i.legacy OPT_SUWAYOMI:i.suwayomi
  OPT_SUWAYOMI_START:i.suwayomi_start HAS_NVIDIA:i.nvidia OPT_CACHYEAC:i.eac
  OPT_OOZEAUDIO:i.oozeaudio OPT_NATIVE:i.native OPT_OOZEWALLS:i.oozewalls
)

install_profile() {
  local k
  for k in paru update services waybar oozelogin legacy suwayomi suwayomi_start nvidia eac oozeaudio native oozewalls; do
    VAL[i.$k]=false
  done
  VAL[i.terms]="foot" VAL[i.dev]="" VAL[i.gaming]="" VAL[i.util]=""
  VAL[i.services]=true VAL[i.oozeaudio]=true VAL[i.conflict]=0
  VAL[i.nvidia]=$NV_DETECTED
  VAL[i.paru]=true
  if [ "$1" = recommended ]; then VAL[i.update]=true; fi
}

build_install() {
  form_reset
  form_add choice i.profile "Perfil" "Recomendado usa las respuestas sugeridas del instalador. Mínimo instala solo lo imprescindible. Si cambias algo pasa a Personalizado."
  OPTS[i.profile]="Recomendado|Mínimo|Personalizado"
  if ! $IS_ARCH; then
    info_add i.note "Sistema" "$SYS_LABEL $G_SEP solo enlaces" warn
  fi
  if $IS_ARCH; then
    form_add header i.h1 "Sistema"
    if [ -z "$AUR_HELPER" ]; then
      form_add toggle i.paru "Instalar el ayudante 'paru'" "Algunos programas (matugen, mpvpaper, awww...) solo están en el AUR. Sin paru se omiten y se listan al final."
    fi
    form_add toggle i.update "Actualizar el sistema antes" "Ejecuta sudo pacman -Syu. Recomendado; puede tardar varios minutos."
    form_add header i.h2 "Escritorio"
    form_add multi i.terms "Terminales" "La terminal es la ventana donde se escriben comandos. Con una basta; marca varias para probarlas."
    form_add toggle i.services "Activar red, Bluetooth y energía" "NetworkManager, Bluetooth y power-profiles-daemon. Los paneles de OozeShell dependen de ellos."
    form_add toggle i.waybar "Instalar Waybar" "Barra opcional. Omitirla no cambia nada: OozeShell trae la suya."
    form_add toggle i.oozelogin "Pantalla de inicio OozeLogin" "Reemplaza a tu gestor de sesión en el próximo arranque. Si dudas, déjalo apagado: se puede instalar después."
  else
    form_add header i.h2 "Escritorio"
  fi
  form_add toggle i.legacy "swaync, swayosd y wlogout" "OozeShell ya reemplaza notificaciones, OSD y pantalla de cierre. Actívalo solo si los quieres por separado."
  if $IS_ARCH; then
    form_add header i.h3 "Programas extra"
    form_add multi i.dev "Desarrollo" "Neovim, VSCodium, LazyGit, GitHub CLI, JDK, uv, ruff y más."
    form_add multi i.gaming "Juegos" "Lutris, Wine, GameMode, MangoHud, PrismLauncher... Es una descarga grande."
    form_add multi i.util "Utilidades" "Archivos, imágenes, discos USB, cursor Bibata y herramientas de uso diario."
    form_add header i.h4 "Hardware e integraciones"
    form_add toggle i.suwayomi "Servidor de manga Suwayomi" "Paquete del AUR controlado desde OozeShell. Si lo omites, los pasos quedan en SuwayomiSetup.md."
    if is_on i.suwayomi; then
      form_add toggle i.suwayomi_start "Iniciar Tachidesk al terminar" "Nunca arranca con el sistema; se controla desde OozeShell o con 'tachidesk start'."
    fi
    form_add toggle i.nvidia "Variables de Nvidia en Hyprland" "$($NV_DETECTED && echo 'Se detectó una GPU Nvidia.' || echo 'No se detectó una GPU Nvidia.') En portátiles híbridos actívalo solo si Nvidia dibuja tu escritorio."
    if $EAC_AVAILABLE; then
      form_add toggle i.eac "Easy Anti-Cheat (play-fortnite)" "Solo CachyOS. Enlaza cachyeac y el comando play-fortnite; no toca tu arranque."
    fi
  fi
  form_add header i.h5 "Componentes opcionales"
  form_add toggle i.oozeaudio "OozeAudio (importante)" "Backend de audio de OozeShell: ecualizador y enrutado por aplicación. Sin él, Ajustes → OozeAudio muestra un error."
  form_add toggle i.native "Núcleo nativo de animaciones" "Módulo en C++ (cerca de 1 minuto). OozeShell funciona sin él en QML puro."
  form_add toggle i.oozewalls "Motor de fondos OozeWalls" "Escrito en Rust; tarda unos minutos. Se elige luego en Ajustes → Wallpapers."
  form_add header i.h6 "Archivos existentes"
  form_add choice i.conflict "Si ya tienes configuración" "Tus archivos nunca se borran: lo reemplazado queda como nombre.bak-<fecha>."
  OPTS[i.conflict]="Respaldar y reemplazar|Conservar los míos"
  form_add header i.h7 "Acciones"
  form_add action i.preview "Vista previa del plan" "Ejecuta el instalador en modo prueba: muestra el plan y no cambia nada."
  form_add action i.go "Instalar…" "Muestra un resumen y pide confirmación antes de empezar."
  VST[i.preview]="dim"
  VST[i.go]="ok"
  local id sum
  for id in i.terms i.dev i.gaming i.util; do
    labels_v sum "${VAL[$id]:-}"
    VSUM[$id]="$sum"
  done
}

build_update() {
  form_reset
  if ! $ST_INSTALLED; then
    form_add header u.h0 "Actualizar"
    info_add u.none "Estado" "No hay una instalación" warn
    form_add action u.install "Ir a Instalar" "Primero instala OozeDots."
    return 0
  fi
  form_add header u.h1 "Opciones"
  if $IS_ARCH; then
    form_add toggle u.system "Actualizar también todo el sistema" "Además de los dotfiles, hace sudo pacman -Syu."
  fi
  form_add toggle u.force "Forzar" "Repite la descompresión de OozeShell, la compilación nativa y la revisión de enlaces aunque no haya cambios."
  form_add choice u.conflict "Archivos tuyos en el camino" "Qué hacer si hay un archivo real donde iría un enlace de los dotfiles."
  OPTS[u.conflict]="Conservar los míos|Respaldar y reemplazar"
  form_add header u.h2 "Acciones"
  form_add action u.check "Buscar novedades" "Solo informa si hay una actualización disponible. No cambia nada."
  form_add action u.go "Actualizar ahora…" "Muestra un resumen y pide confirmación antes de empezar."
  VST[u.check]="dim"
  VST[u.go]="ok"
}

build_uninstall() {
  form_reset
  form_add header x.h1 "Opciones"
  form_add toggle x.restore "Restaurar respaldos" "Recupera el respaldo *.bak-<fecha> más reciente de cada enlace que se quite."
  form_add toggle x.oozewalls "Quitar también OozeWalls" "Elimina el motor de fondos y sus accesos."
  form_add toggle x.keepaudio "Conservar el daemon OozeAudio" "Por defecto se elimina; audio.toml y los ajustes del ecualizador siempre se conservan."
  form_add header x.h2 "Acciones"
  form_add action x.preview "Vista previa" "Muestra qué se quitaría. No cambia nada."
  form_add action x.go "Desinstalar…" "Muestra un resumen y pide confirmación. Solo se quitan enlaces que apuntan a ~/dotfiles."
  VST[x.preview]="dim"
  VST[x.go]="err"
}

build_logs() {
  local f n=0
  form_reset
  form_add header l.h1 "Registros de ejecuciones"
  if [ -d "$LOG_DIR" ]; then
    while IFS= read -r f; do
      [ -n "$f" ] || continue
      form_add action "l.$f" "$(basename "$f" .log)" "Abre el registro completo de esa ejecución."
      VST["l.$f"]="dim"
      n=$((n + 1))
    done < <(ls -1t "$LOG_DIR"/*.log 2>/dev/null | head -40)
  fi
  if [ "$n" -eq 0 ]; then info_add l.none "Sin registros" "Aún no se ejecutó nada" dim; fi
}

build_help() { form_reset; }

HELP_LINES=(
  "TECLAS"
  "  ↑/↓ o k/j     mover                 ←/→ o h/l   cambiar valor o panel"
  "  Espacio       marcar o cambiar      Enter       elegir o abrir"
  "  Tab           cambiar de panel      Esc         volver"
  "  1-6           ir a una sección      q           salir"
  "  i / p         instalar / vista previa (en Instalar)"
  "  c             cancelar la tarea en curso (dos veces)"
  "  PgUp/PgDn     desplazar registros y esta ayuda"
  ""
  "SECCIONES"
  "  Inicio        estado de la instalación y accesos rápidos."
  "  Instalar      formulario con perfiles; el instalador recibe tus respuestas"
  "                sin preguntarlas una por una."
  "  Actualizar    busca novedades o actualiza con las opciones elegidas."
  "  Desinstalar   quita los enlaces; no borra tus archivos."
  "  Registros     cada ejecución guarda su salida completa."
  ""
  "CONSOLA DE LINUX (TTY)"
  "  La pantalla se adapta sola a TTY, terminales gráficos y SSH."
  "  Si ves cuadros vacíos usa OOZE_UI=vt o OOZE_UI=ascii."
  "  Necesita al menos 60 columnas y 18 filas."
  ""
  "MODO CLÁSICO"
  "  Los scripts siguen funcionando solos: install-oozedots.sh,"
  "  update-oozedots.sh y uninstall-oozedots.sh. oozedots.sh --classic"
  "  abre un menú de texto simple para lanzarlos."
)

rebuild() {
  local keep="${R_ID[$CUR]:-}"
  case "${SECTIONS[$SECTION]}" in
    home) build_home ;;
    install) build_install ;;
    update) build_update ;;
    uninstall) build_uninstall ;;
    logs) build_logs ;;
    help) build_help ;;
  esac
  if [ -n "$keep" ]; then form_goto_id "$keep"; fi
  form_fix
  DIRTY=true
}

enter_section() {
  SECTION="$1"
  CUR=0
  SCROLL=0
  VIEW_TOP=0
  MODE="browse"
  rebuild
}

# ── Selección múltiple ──
MS_ROW=""
MS_IDS=()
MS_LABELS=()
MS_DESCS=()
MS_SEL=()
MS_INST=()
MCUR=0
MSCROLL=0

open_multi() {
  local id="$1" name entry eid label desc sel mark picked
  case "$id" in
    i.terms) name=CATALOG_TERMS ;;
    i.dev) name=CATALOG_DEV ;;
    i.gaming) name=CATALOG_GAMING ;;
    *) name=CATALOG_UTIL ;;
  esac
  local -n catalog="$name"
  MS_ROW="$id" MS_IDS=() MS_LABELS=() MS_DESCS=() MS_SEL=() MS_INST=()
  picked=",${VAL[$id]:-},"
  for entry in "${catalog[@]}"; do
    entry="${entry#+}"
    IFS='|' read -r eid label desc <<< "$entry"
    MS_IDS+=("$eid") MS_LABELS+=("$label") MS_DESCS+=("$desc")
    if [[ "$picked" == *",$eid,"* ]]; then MS_SEL+=(1); else MS_SEL+=(0); fi
    MS_INST+=("$(multi_installed "$eid")")
  done
  MCUR=0 MSCROLL=0
  MODE="multi"
}

close_multi() {
  local i csv=""
  for ((i = 0; i < ${#MS_IDS[@]}; i++)); do
    if [ "${MS_SEL[$i]}" -eq 1 ]; then csv="${csv:+$csv,}${MS_IDS[$i]}"; fi
  done
  VAL[$MS_ROW]="$csv"
  VAL[i.profile]=2
  MODE="browse"
  rebuild
}

# ── Tareas ──
JOB_PID=""
JOB_TITLE=""
JOB_KIND=""
JOB_LOG=""
JOB_EVT=""
JOB_DONE=true
JOB_RC=0
JOB_START=0
JOB_END=0
JOB_CANCELLING=false
CANCEL_ARMED=false
LOG_LINES=()
LOG_N=0
EVT_N=0
PH_I=0 PH_N=0 PH_T=""
ST_I=0 ST_N=0 ST_T=""
SPIN=0
VIEW_LINES_NAME="LOG_LINES"
VIEW_TOP=0
VIEW_FOLLOW=true
VIEW_TITLE=""

job_running() { [ -n "$JOB_PID" ] && ! $JOB_DONE; }

ensure_sudo() {
  if sudo -n true 2>/dev/null; then return 0; fi
  tui_leave
  printf '\nSe necesitan permisos de administrador.\n'
  printf 'Escribe tu contraseña de usuario (no se ve al escribir) y pulsa Enter.\n\n'
  if sudo -v 2>&3; then
    tui_enter
    return 0
  fi
  tui_enter
  note "No se obtuvieron permisos de administrador."
  return 1
}

job_start() {
  local title="$1" kind="$2" needs_sudo="$3"
  shift 3
  if job_running; then note "Ya hay una tarea en curso."; return 1; fi
  if [ "$needs_sudo" = true ]; then ensure_sudo || return 1; fi
  mkdir -p "$LOG_DIR"
  JOB_TITLE="$title" JOB_KIND="$kind"
  JOB_LOG="$LOG_DIR/$kind-$(date +%Y%m%d-%H%M%S).log"
  JOB_EVT="$(mktemp)"
  : > "$JOB_LOG"
  LOG_LINES=() LOG_N=0 EVT_N=0
  PH_I=0 PH_N=0 PH_T="" ST_I=0 ST_N=0 ST_T=""
  JOB_DONE=false JOB_RC=0 JOB_CANCELLING=false CANCEL_ARMED=false
  JOB_START=$SECONDS
  env COLUMNS=$((TUI_W - 10)) LINES=50 OOZE_UI=plain NO_COLOR=1 OOZE_EVENTS="$JOB_EVT" "$@" >"$JOB_LOG" 2>&1 </dev/null &
  JOB_PID=$!
  MODE="run"
  VIEW_LINES_NAME="LOG_LINES"
  VIEW_TOP=0
  VIEW_FOLLOW=true
  DIRTY=true
}

job_ingest() {
  local new=() line kind a b c
  if [ -z "$JOB_LOG" ] || [ ! -f "$JOB_LOG" ]; then return 0; fi
  mapfile -t -s "$LOG_N" new < "$JOB_LOG"
  if [ "${#new[@]}" -gt 0 ]; then
    LOG_LINES+=("${new[@]}")
    LOG_N=$((LOG_N + ${#new[@]}))
    DIRTY=true
  fi
  new=()
  mapfile -t -s "$EVT_N" new < "$JOB_EVT"
  if [ "${#new[@]}" -gt 0 ]; then
    EVT_N=$((EVT_N + ${#new[@]}))
    for line in "${new[@]}"; do
      IFS='|' read -r kind a b c <<< "$line"
      case "$kind" in
        phase) PH_I="$a" PH_N="$b" PH_T="$c" ;;
        step) ST_I="$a" ST_N="$b" ST_T="$c" ;;
      esac
    done
    DIRTY=true
  fi
}

job_poll() {
  if [ -z "$JOB_PID" ] || $JOB_DONE; then return 0; fi
  job_ingest
  if kill -0 "$JOB_PID" 2>/dev/null; then return 0; fi
  wait "$JOB_PID" 2>/dev/null
  JOB_RC=$?
  job_ingest
  JOB_DONE=true
  JOB_END=$SECONDS
  NOTE=""
  rm -f "$JOB_EVT"
  if [ "$JOB_KIND" = "check" ]; then check_apply_text "$(printf '%s\n' "${LOG_LINES[@]}")"; fi
  refresh_status
  if [ "$JOB_KIND" != "check" ] && [ "$JOB_KIND" != "install-preview" ] && [ "$JOB_KIND" != "uninstall-preview" ]; then
    CHECK_STATE="idle"
    check_start
  fi
  rebuild
  DIRTY=true
}

job_cancel() {
  if ! job_running; then return 0; fi
  JOB_CANCELLING=true
  kill -TERM -- "-$JOB_PID" 2>/dev/null || kill -TERM "$JOB_PID" 2>/dev/null
  ( sleep 3; kill -KILL -- "-$JOB_PID" 2>/dev/null ) >/dev/null 2>&1 &
  DIRTY=true
}

write_preset() {
  local file="$1" pair key id
  : > "$file"
  for pair in "${PRESET_MAP[@]}"; do
    key="${pair%%:*}" id="${pair##*:}"
    printf '%s=%s\n' "$key" "${VAL[$id]:-false}" >> "$file"
  done
  printf 'TERMS=%s\nDEV=%s\nGAMING=%s\nUTIL=%s\n' "${VAL[i.terms]:-}" "${VAL[i.dev]:-}" "${VAL[i.gaming]:-}" "${VAL[i.util]:-}" >> "$file"
  if [ "${VAL[i.conflict]:-0}" = 0 ]; then
    printf 'CONFLICT_POLICY=backup\n' >> "$file"
  else
    printf 'CONFLICT_POLICY=skip\n' >> "$file"
  fi
}

start_install() {
  local preview="$1" preset args=()
  preset="$(mktemp)"
  write_preset "$preset"
  args=(bash "$INSTALL_SH" --preset "$preset")
  if [ "$preview" = true ]; then
    args+=(--dry-run)
    job_start "Vista previa de la instalación" install-preview false "${args[@]}"
  else
    job_start "Instalando" install "$IS_ARCH" "${args[@]}"
  fi
}

start_update() {
  local mode="$1" args=(bash "$UPDATE_SH" -y)
  if [ "$mode" = check ]; then
    args+=(--check)
    job_start "Buscando novedades" check false "${args[@]}"
    return 0
  fi
  if is_on u.system; then args+=(--system); fi
  if is_on u.force; then args+=(--force); fi
  if [ "${VAL[u.conflict]:-0}" = 1 ]; then args+=(--replace); else args+=(--keep); fi
  job_start "Actualizando" update "$IS_ARCH" "${args[@]}"
}

start_uninstall() {
  local preview="$1" args=(bash "$UNINSTALL_SH" -y)
  if is_on x.restore; then args+=(--restore); fi
  if is_on x.oozewalls; then args+=(--oozewalls); fi
  if is_on x.keepaudio; then args+=(--keep-oozeaudio); fi
  if [ "$preview" = true ]; then
    args+=(--dry-run)
    job_start "Vista previa de la desinstalación" uninstall-preview false "${args[@]}"
  else
    job_start "Desinstalando" uninstall false "${args[@]}"
  fi
}

run_classic() {
  tui_leave
  printf '\n'
  bash "$@" 2>&3
  GOT_INT=false
  printf '\n%sPulsa una tecla para volver al centro de control.%s ' "$C_DIM" "$C_RESET"
  IFS= read -rsn1 _ || true
  tui_enter
  refresh_status
  rebuild
}

# ── Confirmación ──
CONF_ACTION=""
CONF_TITLE=""
CONF_NOTE=""
CONF_ROWS=()
CONF_SEL=0
CONF_SCROLL=0

confirm_open() {
  local i kind val
  CONF_ACTION="$1" CONF_TITLE="$2" CONF_NOTE="$3" CONF_SEL="$4"
  CONF_ROWS=() CONF_SCROLL=0
  for ((i = 0; i < ${#R_KIND[@]}; i++)); do
    kind="${R_KIND[$i]}"
    case "$kind" in
      toggle) if is_on "${R_ID[$i]}"; then val="Sí"; else val="No"; fi ;;
      choice) choice_v val "${R_ID[$i]}" ;;
      multi) val="${VSUM[${R_ID[$i]}]:-Ninguno}" ;;
      *) continue ;;
    esac
    if [ "${R_ID[$i]}" = "i.profile" ]; then continue; fi
    CONF_ROWS+=("${R_LABEL[$i]}|$val")
  done
  MODE="confirm"
  DIRTY=true
}

confirm_run() {
  MODE="browse"
  case "$CONF_ACTION" in
    install) start_install false ;;
    update) start_update run ;;
    uninstall) start_uninstall false ;;
  esac
}

# ── Dibujo ──
INNER=()
PANEL=()

row_value_v() {
  local -n _rv="$1"
  local i="$2" id
  id="${R_ID[$i]}"
  case "${R_KIND[$i]}" in
    choice) choice_v _rv "$id" ;;
    multi) _rv="${VSUM[$id]:-Ninguno}" ;;
    info) _rv="${VAL[$id]:-}" ;;
    *) _rv="" ;;
  esac
}

render_row() {
  local i="$1" iw="$2" focused="$3" kind label id val="" pointer pst lst vstyle maxl btn
  kind="${R_KIND[$i]}" label="${R_LABEL[$i]}" id="${R_ID[$i]}"
  lbegin $((iw - 2))
  if [ "$focused" = true ]; then
    pointer=" $G_PTR " pst="$C_BOLD$C_CYAN" lst="$C_BOLD"
  else
    pointer="   " pst="" lst=""
  fi
  case "$kind" in
    header)
      lp "$C_BOLD$C_CYAN" " $G_SEC ${label^^}"
      ;;
    toggle)
      lp "$pst" "$pointer"
      if is_on "$id"; then lp "$C_GREEN$C_BOLD" "$G_CHK"; else lp "$C_DIM" "$G_UNC"; fi
      lp "" " "
      lp "$lst" "$label"
      ;;
    choice|multi)
      row_value_v val "$i"
      if [ "$kind" = choice ]; then
        if [ "$focused" = true ]; then vstyle="$C_BOLD$C_CYAN"; else vstyle=""; fi
        val="$G_PTR_L $val $G_PTR"
      else
        vstyle="$C_CYAN"
        val="$val $G_MORE"
      fi
      maxl=$((LMAX - 3 - 3 - ${#val}))
      if [ "$maxl" -lt 8 ]; then
        tui_clip_v val "$val" $((LMAX - 3 - 3 - 8))
        maxl=8
      fi
      tui_clip_v label "$label" "$maxl"
      lp "$pst" "$pointer"
      lp "$lst" "$label"
      lright "$vstyle" "$val"
      ;;
    info)
      row_value_v val "$i"
      status_style_v vstyle "${VST[$id]:-}"
      maxl=$((LMAX - 3 - 3 - ${#val}))
      if [ "$maxl" -lt 8 ]; then
        tui_clip_v val "$val" $((LMAX - 3 - 3 - 8))
        maxl=8
      fi
      tui_clip_v label "$label" "$maxl"
      lp "" "   "
      lp "$C_DIM" "$label"
      lright "$vstyle" "$val"
      ;;
    action)
      case "${VST[$id]:-}" in
        ok) btn="$C_GREEN$C_BOLD" ;;
        err) btn="$C_RED$C_BOLD" ;;
        dim) btn="$C_BOLD" ;;
        *) btn="$C_CYAN$C_BOLD" ;;
      esac
      if [ "$focused" = true ]; then btn="$btn$C_REV"; fi
      lp "$pst" "$pointer"
      tui_clip_v label "$label" $((LMAX - 7))
      lp "$btn" "[ $label ]"
      ;;
  esac
  lfill
}

scroll_gutter() {
  local mark="$1"
  LMAX=$((LMAX + 2))
  lp "$C_DIM" " $mark"
}

render_form() {
  local iw="$1" ih="$2" help_h=0 list_h n=${#R_KIND[@]} i idx focused mark sep helptext
  INNER=()
  if [ "$ih" -ge 12 ]; then help_h=3; fi
  list_h=$((ih - help_h))
  if [ "$CUR" -lt "$SCROLL" ]; then SCROLL=$CUR; fi
  if [ "$CUR" -ge $((SCROLL + list_h)) ]; then SCROLL=$((CUR - list_h + 1)); fi
  if [ "$SCROLL" -gt 0 ] && [ "$CUR" -eq "$SCROLL" ] && [ "${R_KIND[$((SCROLL - 1))]:-}" = header ]; then SCROLL=$((SCROLL - 1)); fi
  if [ "$SCROLL" -lt 0 ]; then SCROLL=0; fi
  for ((i = 0; i < list_h; i++)); do
    idx=$((SCROLL + i))
    mark=" "
    if [ "$i" -eq 0 ] && [ "$SCROLL" -gt 0 ]; then mark="$G_UP"; fi
    if [ "$i" -eq $((list_h - 1)) ] && [ $((SCROLL + list_h)) -lt "$n" ]; then mark="$G_DN"; fi
    if [ "$idx" -lt "$n" ]; then
      focused=false
      if [ "$idx" -eq "$CUR" ] && [ "$FOCUS" = main ]; then focused=true; fi
      render_row "$idx" "$iw" "$focused"
      scroll_gutter "$mark"
      INNER+=("$LINE")
    else
      lbegin "$iw"
      lfill
      INNER+=("$LINE")
    fi
  done
  if [ "$help_h" -gt 0 ]; then
    tui_rep_v sep "$G_H" "$iw"
    INNER+=("${C_DIM}${sep}${C_RESET}")
    helptext="${R_HELP[$CUR]:-}"
    tui_wrap "$helptext" "$iw"
    for ((i = 0; i < 2; i++)); do
      lbegin "$iw"
      lp "$C_DIM" "${WRAP[$i]:-}"
      lfill
      INNER+=("$LINE")
    done
  fi
}

render_multi() {
  local iw="$1" ih="$2" i idx list_h=$((ih - 5)) picked=0 mark inst focused style
  INNER=()
  for ((i = 0; i < ${#MS_SEL[@]}; i++)); do picked=$((picked + MS_SEL[i])); done
  lbegin "$iw"
  lp "$C_BOLD$C_CYAN" "${R_LABEL[$CUR]}"
  lright "$C_DIM" "$picked de ${#MS_IDS[@]} marcados"
  lfill
  INNER+=("$LINE")
  lbegin "$iw"
  lfill
  INNER+=("$LINE")
  if [ "$MCUR" -lt "$MSCROLL" ]; then MSCROLL=$MCUR; fi
  if [ "$MCUR" -ge $((MSCROLL + list_h)) ]; then MSCROLL=$((MCUR - list_h + 1)); fi
  for ((i = 0; i < list_h; i++)); do
    idx=$((MSCROLL + i))
    lbegin "$iw"
    if [ "$idx" -lt "${#MS_IDS[@]}" ]; then
      focused=false
      if [ "$idx" -eq "$MCUR" ]; then focused=true; fi
      if $focused; then lp "$C_BOLD$C_CYAN" " $G_PTR "; else lp "" "   "; fi
      if [ "${MS_SEL[$idx]}" -eq 1 ]; then lp "$C_GREEN$C_BOLD" "$G_CHK"; else lp "$C_DIM" "$G_UNC"; fi
      lp "" " "
      if $focused; then style="$C_BOLD"; else style=""; fi
      lp "$style" "${MS_LABELS[$idx]}"
      if [ "${MS_INST[$idx]}" = true ]; then lp "$C_DIM" "  (ya instalado)"; fi
    fi
    lfill
    INNER+=("$LINE")
  done
  tui_rep_v mark "$G_H" "$iw"
  INNER+=("${C_DIM}${mark}${C_RESET}")
  tui_wrap "${MS_DESCS[$MCUR]:-}" "$iw"
  for ((i = 0; i < 2; i++)); do
    lbegin "$iw"
    lp "$C_DIM" "${WRAP[$i]:-}"
    lfill
    INNER+=("$LINE")
  done
}

render_confirm() {
  local iw="$1" ih="$2" i idx list_h n=${#CONF_ROWS[@]} label val head_h btn_on btn_off
  local notes=()
  INNER=()
  lbegin "$iw"
  lp "$C_BOLD$C_CYAN" "$CONF_TITLE"
  lfill
  INNER+=("$LINE")
  tui_wrap "$CONF_NOTE" "$iw"
  notes=("${WRAP[@]}")
  for ((i = 0; i < ${#notes[@]}; i++)); do
    lbegin "$iw"
    lp "$C_DIM" "${notes[$i]}"
    lfill
    INNER+=("$LINE")
  done
  lbegin "$iw"
  lfill
  INNER+=("$LINE")
  head_h=${#INNER[@]}
  list_h=$((ih - head_h - 2))
  if [ "$list_h" -lt 1 ]; then list_h=1; fi
  if [ "$CONF_SCROLL" -gt $((n - list_h)) ]; then CONF_SCROLL=$((n - list_h)); fi
  if [ "$CONF_SCROLL" -lt 0 ]; then CONF_SCROLL=0; fi
  for ((i = 0; i < list_h; i++)); do
    idx=$((CONF_SCROLL + i))
    lbegin "$iw"
    if [ "$idx" -lt "$n" ]; then
      label="${CONF_ROWS[$idx]%%|*}" val="${CONF_ROWS[$idx]#*|}"
      tui_clip_v val "$val" $((iw - 6 - ${#label}))
      lp "$C_DIM" "  $label"
      lright "$C_CYAN$C_BOLD" "$val"
    fi
    lfill
    INNER+=("$LINE")
  done
  lbegin "$iw"
  lfill
  INNER+=("$LINE")
  lbegin "$iw"
  if [ "$CONF_SEL" -eq 0 ]; then btn_on="$C_GREEN$C_BOLD$C_REV" btn_off="$C_DIM"; else btn_on="$C_DIM" btn_off="$C_RED$C_BOLD$C_REV"; fi
  if [ "$CONF_ACTION" = uninstall ]; then
    if [ "$CONF_SEL" -eq 0 ]; then btn_on="$C_RED$C_BOLD$C_REV" btn_off="$C_DIM"; else btn_on="$C_DIM" btn_off="$C_GREEN$C_BOLD$C_REV"; fi
  fi
  lp "" "  "
  lp "$btn_on" "[ Sí, continuar ]"
  lp "" "   "
  lp "$btn_off" "[ Volver ]"
  lfill
  INNER+=("$LINE")
}

log_style_v() {
  local -n _ls="$1"
  local line="$2" t
  t="${line#"${line%%[![:space:]]*}"}"
  case "$t" in
    "+ "*|"✓ "*) _ls="$C_GREEN" ;;
    "x "*|"✗ "*) _ls="$C_RED$C_BOLD" ;;
    "! "*) _ls="$C_YELLOW" ;;
    "i "*) _ls="$C_BLUE" ;;
    "| "*|"┃ "*|"> "*|"▶ "*|"► "*) _ls="$C_BOLD$C_CYAN" ;;
    "* "*|"• "*) _ls="$C_CYAN" ;;
    *) _ls="" ;;
  esac
}

render_viewer() {
  local iw="$1" ih="$2" name="$3" i idx n style top
  local -n _vl="$name"
  INNER=()
  n=${#_vl[@]}
  if [ "$n" -le "$ih" ]; then
    VIEW_TOP=0
  elif $VIEW_FOLLOW; then
    VIEW_TOP=$((n - ih))
  fi
  if [ "$VIEW_TOP" -gt $((n - ih)) ]; then VIEW_TOP=$((n - ih)); fi
  if [ "$VIEW_TOP" -lt 0 ]; then VIEW_TOP=0; fi
  top=$VIEW_TOP
  for ((i = 0; i < ih; i++)); do
    idx=$((top + i))
    lbegin "$iw"
    if [ "$idx" -lt "$n" ]; then
      style=""
      if [ "$name" = LOG_LINES ]; then log_style_v style "${_vl[$idx]}"; fi
      if [ "$name" = HELP_LINES ] && [[ "${_vl[$idx]}" == [[:upper:]]* ]] && [[ "${_vl[$idx]}" != *[[:lower:]]* ]]; then style="$C_BOLD$C_CYAN"; fi
      lp "$style" "${_vl[$idx]//$'\t'/  }"
    fi
    lfill
    INNER+=("$LINE")
  done
}

format_time_v() {
  local -n _ft="$1"
  local s="$2"
  printf -v _ft '%02d:%02d' $((s / 60)) $((s % 60))
}

render_side() {
  local w="$1" h="$2" i label style
  INNER=()
  lbegin $((w - 4))
  lfill
  INNER+=("$LINE")
  for ((i = 0; i < ${#SECTIONS[@]}; i++)); do
    lbegin $((w - 4))
    if [ "$i" -eq "$SECTION" ]; then
      if [ "$FOCUS" = side ]; then style="$C_BOLD$C_CYAN$C_REV"; else style="$C_BOLD$C_CYAN"; fi
      lp "$style" " $G_PTR $((i + 1)) ${SECTION_LABELS[$i]}"
      lfill
    else
      lp "$C_DIM" "   $((i + 1)) "
      lp "" "${SECTION_LABELS[$i]}"
    fi
    lfill
    INNER+=("$LINE")
  done
  while [ "${#INNER[@]}" -lt $((h - 4)) ]; do
    lbegin $((w - 4))
    lfill
    INNER+=("$LINE")
  done
  lbegin $((w - 4))
  if $ST_INSTALLED; then lp "$C_GREEN$C_BOLD" "$G_DOT Instalado"; else lp "$C_YELLOW$C_BOLD" "$G_RING Sin instalar"; fi
  lfill
  INNER+=("$LINE")
  lbegin $((w - 4))
  if job_running; then lp "$C_CYAN" "${G_SPIN[$((SPIN % ${#G_SPIN[@]}))]} Tarea en curso"; fi
  lfill
  INNER+=("$LINE")
}

hints_text_v() {
  local -n _ht="$1"
  case "$MODE" in
    run)
      if $JOB_DONE; then
        _ht="Enter volver ${G_SEP} l registro ${G_SEP} $G_UD desplazar ${G_SEP} q salir"
      else
        _ht="$G_UD PgUp/PgDn desplazar ${G_SEP} End seguir ${G_SEP} c cancelar (2 veces)"
      fi
      ;;
    multi) _ht="$G_UD mover ${G_SEP} Espacio marcar ${G_SEP} a todo ${G_SEP} n nada ${G_SEP} Enter/Esc listo" ;;
    confirm) _ht="$G_LR elegir ${G_SEP} Enter confirmar ${G_SEP} $G_UD desplazar ${G_SEP} Esc volver" ;;
    viewer) _ht="$G_UD PgUp/PgDn desplazar ${G_SEP} Home/End ${G_SEP} Esc volver" ;;
    *)
      if [ "$FOCUS" = side ]; then
        _ht="$G_UD sección ${G_SEP} Enter/$G_LR entrar ${G_SEP} 1-6 ir ${G_SEP} q salir"
      elif [ "${SECTIONS[$SECTION]}" = install ]; then
        _ht="$G_UD mover ${G_SEP} Espacio cambiar ${G_SEP} i instalar ${G_SEP} p vista previa ${G_SEP} Esc volver"
      else
        _ht="$G_UD mover ${G_SEP} Espacio/Enter elegir ${G_SEP} $G_LR cambiar ${G_SEP} Esc volver ${G_SEP} q salir"
      fi
      ;;
  esac
}

render_all() {
  local w="$TUI_W" h="$TUI_H" body_h=$((TUI_H - 2)) side_w=22 main_w hint title i label
  local SIDEP=() MAINP=()
  FRAME=()
  lbegin "$w"
  lp "$C_BG_CYAN$C_BOLD" " OOZEDOTS "
  lp "$C_BOLD" "  Centro de control"
  lright "$C_DIM" "$SYS_LABEL "
  lfill
  FRAME+=("$LINE")

  if [ "$MODE" = run ]; then
    title="$JOB_TITLE"
    render_run_pane "$w" "$body_h" "$title"
    FRAME+=("${PANEL[@]}")
  else
    title="${SECTION_LABELS[$SECTION]}"
    if [ "$w" -ge 84 ]; then
      main_w=$((w - side_w - 1))
      render_side "$side_w" "$body_h"
      tui_panel SIDEP "OozeDots" "$([ "$FOCUS" = side ] && echo true || echo false)" "$side_w" "$body_h" INNER
      render_main "$main_w" "$body_h"
      tui_panel MAINP "$MAIN_TITLE" "$([ "$FOCUS" = main ] || [ "$MODE" != browse ] && echo true || echo false)" "$main_w" "$body_h" INNER
      for ((i = 0; i < body_h; i++)); do
        FRAME+=("${SIDEP[$i]} ${MAINP[$i]}")
      done
    else
      lbegin "$w"
      for ((i = 0; i < ${#SECTIONS[@]}; i++)); do
        label="${SECTION_LABELS[$i]}"
        if [ "$w" -lt 74 ]; then label="${label:0:4}"; fi
        if [ "$i" -eq "$SECTION" ]; then lp "$C_BOLD$C_CYAN$C_REV" " $label "; else lp "$C_DIM" " $((i + 1)) $label "; fi
      done
      lfill
      FRAME+=("$LINE")
      render_main "$w" $((body_h - 1))
      tui_panel MAINP "$MAIN_TITLE" "$([ "$FOCUS" = main ] || [ "$MODE" != browse ] && echo true || echo false)" "$w" $((body_h - 1)) INNER
      FRAME+=("${MAINP[@]}")
    fi
  fi

  hints_text_v hint
  lbegin "$w"
  if [ -n "$NOTE" ] && [ "$SECONDS" -lt "$NOTE_UNTIL" ]; then
    lp "$C_YELLOW$C_BOLD" " $NOTE"
  else
    lp "$C_DIM" " $hint"
  fi
  lfill
  FRAME+=("$LINE")
}

MAIN_TITLE=""
RUN_HEAD_H=3

render_main() {
  local w="$1" h="$2" iw=$(($1 - 4)) ih=$(($2 - 2))
  MAIN_TITLE="${SECTION_LABELS[$SECTION]}"
  case "$MODE" in
    multi) MAIN_TITLE="${R_LABEL[$CUR]}"; render_multi "$iw" "$ih" ;;
    confirm) MAIN_TITLE="Confirmar"; render_confirm "$iw" "$ih" ;;
    viewer) MAIN_TITLE="$VIEW_TITLE"; render_viewer "$iw" "$ih" "$VIEW_LINES_NAME" ;;
    *)
      if [ "${SECTIONS[$SECTION]}" = help ]; then
        render_viewer "$iw" "$ih" HELP_LINES
      else
        render_form "$iw" "$ih"
      fi
      ;;
  esac
}

render_run_pane() {
  local w="$1" h="$2" title="$3" iw=$(($1 - 4)) ih=$(($2 - 2))
  render_run_inner "$iw" "$ih"
  tui_panel PANEL "$title" true "$w" "$h" INNER
}

render_run_inner() {
  local iw="$1" ih="$2" head=() spinner elapsed end bw=20 sep
  if $JOB_DONE; then end=$JOB_END; else end=$SECONDS; fi
  format_time_v elapsed $((end - JOB_START))
  lbegin "$iw"
  if ! $JOB_DONE; then
    lp "$C_CYAN$C_BOLD" "${G_SPIN[$((SPIN % ${#G_SPIN[@]}))]} "
    if $JOB_CANCELLING; then lp "$C_YELLOW$C_BOLD" "Cancelando${G_ELL}"; else lp "$C_BOLD" "$JOB_TITLE"; fi
  elif $JOB_CANCELLING; then
    lp "$C_YELLOW$C_BOLD" "$G_WARN Cancelado"
  elif [ "$JOB_RC" -eq 0 ]; then
    lp "$C_GREEN$C_BOLD" "$G_OK Terminado sin errores"
  else
    lp "$C_RED$C_BOLD" "$G_ERR Falló (código $JOB_RC)"
  fi
  lright "$C_DIM" "$elapsed"
  lfill
  head+=("$LINE")
  if [ "$PH_N" -gt 0 ]; then
    lbegin "$iw"
    lp "$C_DIM" "Fase $PH_I/$PH_N  "
    lbar "$PH_I" "$PH_N" "$bw"
    lp "" "  "
    lp "$C_BOLD" "$PH_T"
    lfill
    head+=("$LINE")
  fi
  if [ "$ST_N" -gt 0 ]; then
    lbegin "$iw"
    lp "$C_DIM" "Paso $ST_I/$ST_N  "
    if $JOB_DONE && [ "$JOB_RC" -eq 0 ] && ! $JOB_CANCELLING; then lbar "$ST_N" "$ST_N" "$bw"; else lbar $((ST_I - 1)) "$ST_N" "$bw"; fi
    lp "" "  "
    lp "$C_BOLD" "$ST_T"
    lfill
    head+=("$LINE")
  fi
  tui_rep_v sep "$G_H" "$iw"
  head+=("${C_DIM}${sep}${C_RESET}")
  RUN_HEAD_H=$((${#head[@]} + 1))
  render_viewer "$iw" $((ih - RUN_HEAD_H)) LOG_LINES
  INNER=("${head[@]}" "${INNER[@]}")
}

# ── Teclas ──
viewer_scroll() {
  local name="$1" dir="$2" ih n page
  local -n _vs="$name"
  n=${#_vs[@]}
  ih=$((TUI_H - 4))
  if [ "$MODE" = run ]; then
    ih=$((ih - RUN_HEAD_H))
  elif [ "$TUI_W" -lt 84 ]; then
    ih=$((ih - 1))
  fi
  page=$((ih - 1))
  if [ "$page" -lt 1 ]; then page=1; fi
  VIEW_FOLLOW=false
  case "$dir" in
    up) VIEW_TOP=$((VIEW_TOP - 1)) ;;
    down) VIEW_TOP=$((VIEW_TOP + 1)) ;;
    pgup) VIEW_TOP=$((VIEW_TOP - page)) ;;
    pgdn) VIEW_TOP=$((VIEW_TOP + page)) ;;
    home) VIEW_TOP=0 ;;
    end) VIEW_TOP=$n; VIEW_FOLLOW=true ;;
  esac
  if [ "$VIEW_TOP" -lt 0 ]; then VIEW_TOP=0; fi
  if [ "$VIEW_TOP" -ge $((n - ih)) ] && [ "$name" = LOG_LINES ]; then VIEW_FOLLOW=true; fi
  DIRTY=true
}

viewer_open_file() {
  local file="$1"
  VIEW_RETURN="$2"
  mapfile -t VIEW_FILE_LINES < "$file"
  VIEW_LINES_NAME="VIEW_FILE_LINES"
  VIEW_TITLE="$(basename "$file")"
  VIEW_TOP=0
  VIEW_FOLLOW=false
  MODE="viewer"
}

VIEW_FILE_LINES=()
VIEW_RETURN="browse"

keys_run() {
  case "$TUI_K" in
    up|k) viewer_scroll LOG_LINES up ;;
    down|j) viewer_scroll LOG_LINES down ;;
    pgup) viewer_scroll LOG_LINES pgup ;;
    pgdn) viewer_scroll LOG_LINES pgdn ;;
    home) viewer_scroll LOG_LINES home ;;
    end) viewer_scroll LOG_LINES end ;;
    c|ctrl-c)
      if job_running; then
        if $CANCEL_ARMED; then
          job_cancel
        else
          CANCEL_ARMED=true
          note "Pulsa c otra vez para cancelar la tarea."
        fi
      fi
      ;;
    enter|esc)
      if $JOB_DONE; then
        MODE="browse"
        rebuild
      fi
      ;;
    l)
      if $JOB_DONE && [ -f "$JOB_LOG" ]; then viewer_open_file "$JOB_LOG" run; fi
      ;;
    q)
      if $JOB_DONE; then QUIT=true; else note "Hay una tarea en curso: cancélala con c antes de salir."; fi
      ;;
  esac
  if [ "$TUI_K" != "c" ] && [ "$TUI_K" != "ctrl-c" ]; then CANCEL_ARMED=false; fi
}

keys_multi() {
  local i n=${#MS_IDS[@]}
  case "$TUI_K" in
    up|k) MCUR=$(((MCUR + n - 1) % n)) ;;
    down|j) MCUR=$(((MCUR + 1) % n)) ;;
    space) MS_SEL[$MCUR]=$((1 - MS_SEL[MCUR])) ;;
    a) for ((i = 0; i < n; i++)); do MS_SEL[$i]=1; done ;;
    n) for ((i = 0; i < n; i++)); do MS_SEL[$i]=0; done ;;
    enter|esc|left) close_multi ;;
  esac
  DIRTY=true
}

keys_confirm() {
  case "$TUI_K" in
    left|right|tab|h|l) CONF_SEL=$((1 - CONF_SEL)) ;;
    up|k) CONF_SCROLL=$((CONF_SCROLL - 1)) ;;
    down|j) CONF_SCROLL=$((CONF_SCROLL + 1)) ;;
    esc|n) MODE="browse" ;;
    enter)
      if [ "$CONF_SEL" -eq 0 ]; then confirm_run; else MODE="browse"; fi
      ;;
  esac
  DIRTY=true
}

keys_viewer() {
  case "$TUI_K" in
    up|k) viewer_scroll "$VIEW_LINES_NAME" up ;;
    down|j) viewer_scroll "$VIEW_LINES_NAME" down ;;
    pgup) viewer_scroll "$VIEW_LINES_NAME" pgup ;;
    pgdn|space) viewer_scroll "$VIEW_LINES_NAME" pgdn ;;
    home) viewer_scroll "$VIEW_LINES_NAME" home ;;
    end) viewer_scroll "$VIEW_LINES_NAME" end ;;
    esc|enter|q)
      MODE="$VIEW_RETURN"
      if [ "$MODE" = run ]; then
        VIEW_LINES_NAME="LOG_LINES"
        VIEW_FOLLOW=true
      fi
      ;;
  esac
  DIRTY=true
}

go_section() {
  local i
  for ((i = 0; i < ${#SECTIONS[@]}; i++)); do
    if [ "${SECTIONS[$i]}" = "$1" ]; then enter_section "$i"; return 0; fi
  done
}

do_action() {
  local id="$1"
  case "$id" in
    home.install) go_section install; FOCUS="main" ;;
    home.update) go_section update; FOCUS="main" ;;
    home.uninstall) go_section uninstall; FOCUS="main" ;;
    home.recheck) CHECK_STATE="idle"; check_start; rebuild ;;
    home.c_install) run_classic "$INSTALL_SH" ;;
    home.c_update) run_classic "$UPDATE_SH" ;;
    home.c_uninstall) run_classic "$UNINSTALL_SH" ;;
    i.preview) start_install true ;;
    i.go)
      confirm_open install "¿Instalar con estas opciones?" "Antes de cambiar nada el instalador revisa el sistema. Lo que ya exista se respalda como nombre.bak-<fecha>." 0
      ;;
    u.install) go_section install; FOCUS="main" ;;
    u.check) start_update check ;;
    u.go)
      confirm_open update "¿Actualizar ahora?" "Se descargan las novedades del repositorio y se actualiza lo que haya cambiado." 0
      ;;
    x.preview) start_uninstall true ;;
    x.go)
      confirm_open uninstall "¿Quitar los enlaces de OozeDots?" "Solo se quitan enlaces que apuntan a ~/dotfiles. El repositorio y tus respaldos no se tocan." 1
      ;;
    l.*) viewer_open_file "${id#l.}" browse ;;
  esac
}

form_change() {
  local dir="$1" id kind
  id="${R_ID[$CUR]:-}" kind="${R_KIND[$CUR]:-}"
  case "$kind" in
    toggle)
      toggle_val "$id"
      if [ "${SECTIONS[$SECTION]}" = install ]; then VAL[i.profile]=2; fi
      rebuild
      ;;
    choice)
      choice_cycle "$id" "$dir"
      if [ "$id" = "i.profile" ]; then
        case "${VAL[i.profile]}" in
          0) install_profile recommended ;;
          1) install_profile minimal ;;
        esac
      elif [ "${SECTIONS[$SECTION]}" = install ]; then
        VAL[i.profile]=2
      fi
      rebuild
      ;;
  esac
  DIRTY=true
}

form_enter() {
  local id kind
  id="${R_ID[$CUR]:-}" kind="${R_KIND[$CUR]:-}"
  case "$kind" in
    toggle|choice) form_change 1 ;;
    multi) open_multi "$id" ;;
    action) do_action "$id" ;;
  esac
  DIRTY=true
}

keys_main() {
  if [ "${SECTIONS[$SECTION]}" = help ]; then
    case "$TUI_K" in
      up|k) viewer_scroll HELP_LINES up ;;
      down|j) viewer_scroll HELP_LINES down ;;
      pgup) viewer_scroll HELP_LINES pgup ;;
      pgdn|space) viewer_scroll HELP_LINES pgdn ;;
      home) viewer_scroll HELP_LINES home ;;
      end) viewer_scroll HELP_LINES end ;;
      esc|left|h) FOCUS="side" ;;
    esac
    DIRTY=true
    return 0
  fi
  case "$TUI_K" in
    up|k) form_move -1 ;;
    down|j) form_move 1 ;;
    left|h) if [ "${R_KIND[$CUR]:-}" = choice ]; then form_change -1; else FOCUS="side"; fi ;;
    right|l) if [ "${R_KIND[$CUR]:-}" = choice ] || [ "${R_KIND[$CUR]:-}" = toggle ]; then form_change 1; fi ;;
    space|enter) form_enter ;;
    esc|btab) FOCUS="side" ;;
    pgup) for _ in 1 2 3 4 5; do form_move -1; done ;;
    pgdn) for _ in 1 2 3 4 5; do form_move 1; done ;;
    i) if [ "${SECTIONS[$SECTION]}" = install ]; then do_action i.go; fi ;;
    p)
      case "${SECTIONS[$SECTION]}" in
        install) do_action i.preview ;;
        uninstall) do_action x.preview ;;
      esac
      ;;
  esac
  DIRTY=true
}

keys_side() {
  local n=${#SECTIONS[@]}
  case "$TUI_K" in
    up|k) enter_section $(((SECTION + n - 1) % n)) ;;
    down|j) enter_section $(((SECTION + 1) % n)) ;;
    right|l|enter|space) FOCUS="main" ;;
  esac
  DIRTY=true
}

keys_browse() {
  case "$TUI_K" in
    q|ctrl-c) QUIT=true; return 0 ;;
    tab) if [ "$FOCUS" = side ]; then FOCUS="main"; else FOCUS="side"; fi; DIRTY=true; return 0 ;;
    \?) go_section help; DIRTY=true; return 0 ;;
    [1-6])
      enter_section $((TUI_K - 1))
      DIRTY=true
      return 0
      ;;
  esac
  if [ "$FOCUS" = side ]; then keys_side; else keys_main; fi
}

handle_key() {
  if [ -z "$TUI_K" ]; then return 0; fi
  if [ "$TUI_K" = eof ]; then QUIT=true; return 0; fi
  case "$MODE" in
    run) keys_run ;;
    multi) keys_multi ;;
    confirm) keys_confirm ;;
    viewer) keys_viewer ;;
    *) keys_browse ;;
  esac
}

# ── Menú clásico ──
classic_menu() {
  local choice
  while true; do
    ui_hero "OOZEDOTS" "Menú clásico"
    ask_choice choice "¿Qué quieres hacer?" 1 \
      "Muévete con las flechas y pulsa Enter." \
      -- "Instalar" "Actualizar" "Desinstalar" "Salir"
    case "$choice" in
      Instalar) bash "$INSTALL_SH" ;;
      Actualizar) bash "$UPDATE_SH" ;;
      Desinstalar) bash "$UNINSTALL_SH" ;;
      *) return 0 ;;
    esac
  done
}

# ── Principal ──
cleanup() {
  if job_running; then job_cancel; fi
  if [ -n "$CHECK_PID" ]; then kill "$CHECK_PID" 2>/dev/null; fi
  if [ -n "$CHECK_FILE" ]; then rm -f "$CHECK_FILE"; fi
  tui_leave
}

main() {
  local start_section="home" classic=false arg
  for arg in "$@"; do
    case "$arg" in
      -h|--help) usage; exit 0 ;;
      --classic) classic=true ;;
      inicio|home) start_section="home" ;;
      instalar|install) start_section="install" ;;
      actualizar|update) start_section="update" ;;
      desinstalar|uninstall) start_section="uninstall" ;;
      registros|logs) start_section="logs" ;;
      ayuda|help) start_section="help" ;;
      *) printf 'Opción desconocida: %s\n\n' "$arg" >&2; usage >&2; exit 1 ;;
    esac
  done

  if [ "$(id -u)" -eq 0 ]; then
    printf 'Ejecútalo como usuario normal, sin sudo.\n' >&2
    exit 1
  fi
  for f in "$INSTALL_SH" "$UPDATE_SH" "$UNINSTALL_SH"; do
    if [ ! -f "$f" ]; then
      printf 'Falta %s. Descarga de nuevo los dotfiles completos (git pull).\n' "$(basename "$f")" >&2
      exit 1
    fi
  done

  if $classic || ! $UI_TTY || [ "${OOZE_UI:-auto}" = plain ] || tui_too_small; then
    if ! $classic; then
      printf 'La pantalla completa necesita una terminal de al menos %sx%s. Abriendo el menú clásico.\n' "$TUI_MINW" "$TUI_MINH" >&2
    fi
    if $UI_TTY; then classic_menu; else usage; fi
    exit 0
  fi

  detect_env
  refresh_status
  install_profile recommended
  VAL[i.profile]=0
  VAL[u.conflict]=0
  VAL[x.restore]=false VAL[x.oozewalls]=false VAL[x.keepaudio]=false
  VAL[u.system]=false VAL[u.force]=false

  set -m
  trap cleanup EXIT
  trap 'GOT_INT=true' INT
  trap 'exit 143' TERM HUP
  exec 3>&2
  exec 2>"${OOZE_TUI_DEBUG:-/dev/null}"
  tui_enter
  go_section "$start_section"
  if [ "$start_section" != home ]; then FOCUS="main"; fi
  check_start
  rebuild

  while ! $QUIT; do
    check_poll
    if ! $JOB_DONE; then job_poll; fi
    if $GOT_INT; then
      GOT_INT=false
      if [ "$MODE" = run ] && job_running; then TUI_K="ctrl-c"; handle_key; else QUIT=true; fi
    fi
    if $QUIT; then break; fi
    if { ! $JOB_DONE; } || [ "$CHECK_STATE" = running ]; then
      SPIN=$((SPIN + 1))
      DIRTY=true
    fi
    if $TUI_RESIZED || $DIRTY; then
      render_all
      tui_flush
      DIRTY=false
    fi
    tui_key 0.25
    handle_key
  done
}

main "$@"

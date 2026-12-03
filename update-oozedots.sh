#!/usr/bin/env bash

set -euo pipefail

DOTFILES="$HOME/dotfiles"
INSTALLER="$DOTFILES/install-oozedots.sh"
NIXOS_MD="$DOTFILES/NixOSInstallation.md"
QS_DIR="$DOTFILES/.config/quickshell"
ZIP_FILE="$DOTFILES/OozeShell.zip"
OOZEWALLS_ZIP="$DOTFILES/OozeWalls.zip"
OOZEWALLS_SRC="${XDG_DATA_HOME:-$HOME/.local/share}/oozewalls/src"
STAMP="$(date +%Y%m%d-%H%M%S)"
DATA_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/oozeshell"
BACKUP_DIR="$DATA_DIR/backups"
STATE_FILE="$DATA_DIR/update-state"
NATIVE_PREFIX="$HOME/.local/share/oozeshell/qml"
ENVLUA="$HOME/.config/hypr/modules/system/env.lua"
AUTOGEN_REL=".config/hypr/modules/appearance/autogen"
TACHIDESK_CTL_SYS="/usr/local/bin/tachidesk"

ASSUME_YES=false
CHECK=false
FORCE=false
SYSTEM=false
IS_ARCH=false
INSTALL_LEGACY=false
HAS_NVIDIA=false
STASHED=false
STASH_KEPT=false
PULL_FAILED=false
SHELL_CHANGED=false
RESTART_NEEDED=false
ENV_CHANGED=false
EXTRACT_FAILED=false
SUDO_READY=false
SUDO_PID=""
CONFLICT_POLICY="ask"
AUR_HELPER=""
UPSTREAM=""
AHEAD=0
BEHIND=0
OLD_HEAD=""
NEW_HEAD=""
CHANGED_FILES=""
AUTOGEN_BAK=""
CUR_ZIP=""
INSTALLED_ZIP=""
CUR_OW_ZIP=""
INSTALLED_OW_ZIP=""
QT_RECORDED=""
QT_NOW=""
ARGS_GIVEN=false
FAILED=()
FOREIGN_LINKS=()
BASE=()

# ── Interfaz ──
case "${LC_ALL:-${LC_CTYPE:-${LANG:-}}}" in
  *[Uu][Tt][Ff]-8*|*[Uu][Tt][Ff]8*) ;;
  *) export LC_ALL=C.UTF-8 ;;
esac
UI_COLOR=false
UI_TTY=false
UI_256=false
UI_NCOL="$(tput colors 2>/dev/null || echo 0)"
if [ -t 1 ] && [ -z "${NO_COLOR:-}" ] && [ "$UI_NCOL" -ge 8 ]; then
  UI_COLOR=true
fi
if $UI_COLOR && [ "$UI_NCOL" -ge 256 ]; then
  UI_256=true
fi
if [ -t 0 ] && [ -t 1 ]; then
  UI_TTY=true
fi

if $UI_COLOR; then
  C_RESET=$'\033[0m'
  C_BOLD=$'\033[1m'
  C_DIM=$'\033[2m'
  C_RED=$'\033[31m'
  C_GREEN=$'\033[32m'
  C_YELLOW=$'\033[33m'
  C_BLUE=$'\033[34m'
  C_CYAN=$'\033[36m'
  C_BG_GREEN=$'\033[42;30m'
  C_BG_RED=$'\033[41;97m'
  C_BG_CYAN=$'\033[46;30m'
else
  C_RESET="" C_BOLD="" C_DIM="" C_RED="" C_GREEN="" C_YELLOW="" C_BLUE="" C_CYAN=""
  C_BG_GREEN="" C_BG_RED="" C_BG_CYAN=""
fi

UI_WIDTH="$(tput cols 2>/dev/null || echo 70)"
if [ "$UI_WIDTH" -gt 76 ]; then UI_WIDTH=76; fi
if [ "$UI_WIDTH" -lt 50 ]; then UI_WIDTH=50; fi

UI_STEP=0
UI_TOTAL=0
UI_PHASE=0
UI_PHASE_TOTAL=0
UI_KEY=""

declare -A UI_FONT=(
  ["A"]=".#./#.#/###/#.#/#.#"
  ["B"]="##./#.#/##./#.#/##."
  ["C"]=".##/#../#../#../.##"
  ["D"]="##./#.#/#.#/#.#/##."
  ["E"]="###/#../##./#../###"
  ["F"]="###/#../##./#../#.."
  ["G"]=".##/#../#.#/#.#/.##"
  ["H"]="#.#/#.#/###/#.#/#.#"
  ["I"]="###/.#./.#./.#./###"
  ["J"]="..#/..#/..#/#.#/.#."
  ["K"]="#.#/#.#/##./#.#/#.#"
  ["L"]="#../#../#../#../###"
  ["M"]="#.#/###/###/#.#/#.#"
  ["N"]="##./#.#/#.#/#.#/#.#"
  ["O"]="###/#.#/#.#/#.#/###"
  ["P"]="##./#.#/##./#../#.."
  ["Q"]="###/#.#/#.#/###/..#"
  ["R"]="##./#.#/##./#.#/#.#"
  ["S"]=".##/#../.#./..#/##."
  ["T"]="###/.#./.#./.#./.#."
  ["U"]="#.#/#.#/#.#/#.#/###"
  ["V"]="#.#/#.#/#.#/#.#/.#."
  ["W"]="#.#/#.#/###/###/#.#"
  ["X"]="#.#/#.#/.#./#.#/#.#"
  ["Y"]="#.#/#.#/.#./.#./.#."
  ["Z"]="###/..#/.#./#../###"
  ["0"]="###/#.#/#.#/#.#/###"
  ["1"]=".#./##./.#./.#./###"
  ["2"]="##./..#/.#./#../###"
  ["3"]="##./..#/.#./..#/##."
  ["4"]="#.#/#.#/###/..#/..#"
  ["5"]="###/#../##./..#/##."
  ["6"]=".##/#../###/#.#/###"
  ["7"]="###/..#/.#./.#./.#."
  ["8"]="###/#.#/###/#.#/###"
  ["9"]="###/#.#/###/..#/##."
  ["-"]=".../.../###/.../..."
  ["."]=".../.../.../.../.#."
  ["!"]=".#./.#./.#./.../.#."
  [" "]=".../.../.../.../..."
)

ui_repeat() {
  local i out=""
  for ((i = 0; i < $2; i++)); do out+="$1"; done
  printf '%s' "$out"
}

ui_ascii() {
  local t="$1" pair
  for pair in á:a é:e í:i ó:o ú:u ü:u ñ:n Á:A É:E Í:I Ó:O Ú:U Ü:U Ñ:N; do
    t="${t//${pair%%:*}/${pair##*:}}"
  done
  printf '%s' "$t"
}

ui_center() {
  local text="$1" style="${2:-}" left
  left=$(((UI_WIDTH - ${#text}) / 2))
  if [ "$left" -lt 0 ]; then left=0; fi
  printf '%*s%s%s%s\n' "$left" "" "$style" "$text" "$C_RESET"
}

ui_pad_center() {
  local text="$1" width="$2" left right
  left=$(((width - ${#text}) / 2))
  if [ "$left" -lt 0 ]; then left=0; fi
  right=$((width - ${#text} - left))
  if [ "$right" -lt 0 ]; then right=0; fi
  printf '%*s%s%*s' "$left" "" "$text" "$right" ""
}

ui_rule() {
  printf '\n%s%s%s\n' "$C_DIM" "$(ui_repeat '─' "$UI_WIDTH")" "$C_RESET"
}

ui_big() {
  local text scale="${2:-1}" tone="${3:-cyan}" n i r c ch g px width left line row paint
  local block space gap
  local colors=() rows=() fallback="$C_CYAN"
  text="$(ui_ascii "$1")"
  text="${text^^}"
  n=${#text}
  width=$((n * 4 * scale - scale))
  if [ "$width" -gt "$UI_WIDTH" ] && [ "$scale" -gt 1 ]; then
    scale=1
    width=$((n * 4 - 1))
  fi
  if [ "$width" -gt "$UI_WIDTH" ]; then
    printf '\n  %s%s%s\n' "$C_BOLD" "$1" "$C_RESET"
    return 0
  fi
  case "$tone" in
    green) colors=(82 46 40 34 28); fallback="$C_GREEN" ;;
    red) colors=(210 203 202 196 160); fallback="$C_RED" ;;
    yellow) colors=(226 220 214 208 202); fallback="$C_YELLOW" ;;
    *) colors=(87 51 45 39 33) ;;
  esac
  block="$(ui_repeat '█' "$scale")"
  space="$(ui_repeat ' ' "$scale")"
  gap="$space"
  left=$(((UI_WIDTH - width) / 2))
  printf '\n'
  for ((r = 0; r < 5; r++)); do
    line=""
    for ((i = 0; i < n; i++)); do
      ch="${text:i:1}"
      g="${UI_FONT[$ch]:-.../.../.../.../...}"
      IFS=/ read -ra rows <<< "$g"
      row="${rows[r]}"
      for ((c = 0; c < 3; c++)); do
        px="${row:c:1}"
        if [ "$px" = "#" ]; then line+="$block"; else line+="$space"; fi
      done
      line+="$gap"
    done
    if $UI_256; then
      paint=$'\033[38;5;'"${colors[r]}"'m'
    else
      paint="$fallback"
    fi
    printf '%*s%s%s%s\n' "$left" "" "$paint" "$line" "$C_RESET"
  done
}

ui_hero() {
  ui_big "$1" 2 "${3:-cyan}"
  printf '\n'
  ui_center "$2" "$C_DIM"
  printf '\n'
}

ui_bar() {
  local cur="$1" tot="$2" width=24 filled
  if [ "$tot" -le 0 ]; then return 0; fi
  filled=$((cur * width / tot))
  if [ "$filled" -gt "$width" ]; then filled="$width"; fi
  printf '%s%s%s%s%s %s%d%%%s' "$C_GREEN" "$(ui_repeat '█' "$filled")" "$C_DIM" \
    "$(ui_repeat '░' $((width - filled)))" "$C_RESET" "$C_BOLD" $((cur * 100 / tot)) "$C_RESET"
}

ui_phase() {
  local big="${2:-$1}"
  ui_rule
  ui_big "$big" 1 cyan
  if [ "$UI_PHASE_TOTAL" -gt 0 ]; then
    UI_PHASE=$((UI_PHASE + 1))
    printf '\n  %sFase %s de %s%s   %s\n' "$C_BOLD" "$UI_PHASE" "$UI_PHASE_TOTAL" "$C_RESET" \
      "$(ui_bar "$UI_PHASE" "$UI_PHASE_TOTAL")"
  fi
  printf '\n'
}

ui_step() {
  UI_STEP=$((UI_STEP + 1))
  printf '\n%s%s▶ PASO %s de %s · %s%s\n' "$C_BOLD" "$C_CYAN" "$UI_STEP" "$UI_TOTAL" "$1" "$C_RESET"
  printf '  %s\n' "$(ui_bar "$UI_STEP" "$UI_TOTAL")"
}

ui_intro() {
  local line
  for line in "$@"; do
    printf '  %s%s%s\n' "$C_DIM" "$line" "$C_RESET"
  done
}

ui_task() { printf '  %s•%s %s\n' "$C_BLUE" "$C_RESET" "$1"; }
ui_ok() { printf '  %s✓%s %s\n' "$C_GREEN" "$C_RESET" "$1"; }
ui_warn() { printf '  %s!%s %s\n' "$C_YELLOW" "$C_RESET" "$1"; }
ui_err() { printf '  %s✗%s %s\n' "$C_RED" "$C_RESET" "$1"; }
ui_info() { printf '  %si%s %s%s%s\n' "$C_BLUE" "$C_RESET" "$C_DIM" "$1" "$C_RESET"; }
ui_more() { printf '      %s\n' "$1"; }

ui_yn() {
  if "$1"; then printf 'Sí'; else printf 'No'; fi
}

ui_row() {
  local label="$1" value="$2" dots style
  dots=$((34 - ${#label}))
  if [ "$dots" -lt 3 ]; then dots=3; fi
  case "$value" in
    "Sí") style="$C_GREEN$C_BOLD" ;;
    "No") style="$C_DIM" ;;
    *) style="$C_CYAN$C_BOLD" ;;
  esac
  printf '    %s%s%s %s%s%s %s%s%s\n' "$C_BOLD" "$label" "$C_RESET" "$C_DIM" \
    "$(ui_repeat '·' $((dots - 1)))" "$C_RESET" "$style" "$value" "$C_RESET"
}

ui_cursor_hide() {
  if $UI_TTY; then printf '\033[?25l'; fi
}

ui_cursor_show() {
  if $UI_TTY; then printf '\033[?25h'; fi
}

ui_key() {
  local k rest=""
  if ! IFS= read -rsn1 k; then
    UI_KEY="eof"
    return 0
  fi
  case "$k" in
    $'\e')
      IFS= read -rsn2 -t 0.05 rest || true
      case "$rest" in
        '[A') UI_KEY="up" ;;
        '[B') UI_KEY="down" ;;
        '[C') UI_KEY="right" ;;
        '[D') UI_KEY="left" ;;
        *) UI_KEY="esc" ;;
      esac
      ;;
    "") UI_KEY="enter" ;;
    $'\t') UI_KEY="tab" ;;
    *) UI_KEY="$k" ;;
  esac
}

ui_auto() {
  [ "${ASSUME_YES:-false}" = true ] || [ "${QUICK:-false}" = true ]
}

ui_question() {
  local title="$1" line
  shift
  printf '\n  %s?%s %s%s%s\n' "$C_CYAN" "$C_RESET" "$C_BOLD" "$title" "$C_RESET"
  for line in "$@"; do
    printf '    %s%s%s\n' "$C_DIM" "$line" "$C_RESET"
  done
}

ui_button_line() {
  local row="$1" active="$2" label="$3" bg="$4" text
  case "$row" in
    0) text='╭──────────────╮' ;;
    1)
      if [ "$active" = true ]; then label="▶ $label ◀"; else label="  $label  "; fi
      text="│$(ui_pad_center "$label" 14)│"
      ;;
    *) text='╰──────────────╯' ;;
  esac
  if [ "$active" = true ]; then
    printf '%s%s%s' "$bg" "$C_BOLD" "$text"
  else
    printf '%s%s' "$C_DIM" "$text"
  fi
  printf '%s' "$C_RESET"
}

ui_buttons() {
  local sel="$1" redraw="$2" final="$3" row yes_on=false no_on=false
  if [ "$sel" -eq 0 ]; then yes_on=true; else no_on=true; fi
  if [ "$redraw" = true ]; then printf '\033[4A'; fi
  for row in 0 1 2; do
    printf '\r\033[2K      %s    %s\n' \
      "$(ui_button_line "$row" "$yes_on" "SÍ" "$C_BG_GREEN")" \
      "$(ui_button_line "$row" "$no_on" "NO" "$C_BG_RED")"
  done
  if [ "$final" = true ]; then
    if [ "$sel" -eq 0 ]; then
      printf '\r\033[2K    %s✓ Elegiste: Sí%s\n' "$C_GREEN" "$C_RESET"
    else
      printf '\r\033[2K    %s✓ Elegiste: No%s\n' "$C_DIM" "$C_RESET"
    fi
  else
    printf '\r\033[2K    %s←/→ elegir · Enter confirmar · S / N atajo%s\n' "$C_DIM" "$C_RESET"
  fi
}

ask_yes_no() {
  local title="$1" def="$2" sel=0 drawn=false reply hint
  shift 2
  ui_question "$title" "$@"
  if ui_auto; then
    printf '    %s› respuesta automática: %s%s\n' "$C_YELLOW" "$([ "$def" = y ] && echo Sí || echo No)" "$C_RESET"
    if [ "$def" = "y" ]; then return 0; else return 1; fi
  fi
  if ! $UI_TTY; then
    if [ "$def" = "y" ]; then hint="S/n"; else hint="s/N"; fi
    while true; do
      read -r -p "    ${C_YELLOW}›${C_RESET} [$hint] " reply || { echo; return 1; }
      case "${reply,,}" in
        "") if [ "$def" = "y" ]; then return 0; else return 1; fi ;;
        s|si|sí|y|yes) return 0 ;;
        n|no) return 1 ;;
        *) ui_warn "Responde s (sí) o n (no)." ;;
      esac
    done
  fi
  if [ "$def" != "y" ]; then sel=1; fi
  ui_cursor_hide
  while true; do
    ui_buttons "$sel" "$drawn" false
    drawn=true
    ui_key
    case "$UI_KEY" in
      left|up) sel=0 ;;
      right|down) sel=1 ;;
      tab) sel=$((1 - sel)) ;;
      s|S|y|Y) sel=0; break ;;
      n|N) sel=1; break ;;
      enter) break ;;
      eof) sel=1; break ;;
    esac
  done
  ui_buttons "$sel" true true
  ui_cursor_show
  if [ "$sel" -eq 0 ]; then return 0; else return 1; fi
}

ui_menu_draw() {
  local sel="$1" redraw="$2" final="$3" count="$4" i label inner pad
  shift 4
  local options=("$@")
  inner=$((UI_WIDTH - 8))
  if [ "$redraw" = true ]; then printf '\033[%dA' $((count + 1)); fi
  for ((i = 0; i < count; i++)); do
    label="${options[$i]}"
    pad=$((inner - ${#label}))
    if [ "$pad" -lt 0 ]; then pad=0; fi
    if [ "$i" -eq "$sel" ]; then
      printf '\r\033[2K    %s%s ▶ %d  %s%*s%s\n' "$C_BG_CYAN" "$C_BOLD" $((i + 1)) "$label" "$pad" "" "$C_RESET"
    else
      printf '\r\033[2K      %s%d%s  %s\n' "$C_DIM" $((i + 1)) "$C_RESET" "$label"
    fi
  done
  if [ "$final" = true ]; then
    printf '\r\033[2K    %s✓ Elegiste: %s%s\n' "$C_GREEN" "${options[$sel]}" "$C_RESET"
  else
    printf '\r\033[2K    %s↑/↓ moverte · Enter elegir · 1-%d atajo%s\n' "$C_DIM" "$count" "$C_RESET"
  fi
}

ask_choice() {
  local var="$1" title="$2" def="$3" reply i marker sel drawn=false count
  local help=() options=()
  shift 3
  while [ "$#" -gt 0 ] && [ "$1" != "--" ]; do
    help+=("$1")
    shift
  done
  if [ "$#" -gt 0 ]; then shift; fi
  options=("$@")
  count=${#options[@]}
  sel=$((def - 1))

  ui_question "$title" "${help[@]}"

  if ui_auto; then
    printf '    %s› respuesta automática: %s%s\n' "$C_YELLOW" "${options[$sel]}" "$C_RESET"
    printf -v "$var" '%s' "${options[$sel]}"
    return 0
  fi
  if ! $UI_TTY; then
    for ((i = 0; i < count; i++)); do
      marker=""
      if [ "$i" -eq "$sel" ]; then marker=" ${C_DIM}(sugerida)${C_RESET}"; fi
      printf '    %s%d)%s %s%s\n' "$C_YELLOW" $((i + 1)) "$C_RESET" "${options[$i]}" "$marker"
    done
    while true; do
      read -r -p "    ${C_YELLOW}›${C_RESET} Número [$def]: " reply || { echo; reply=""; }
      reply="${reply:-$def}"
      if [[ "$reply" =~ ^[0-9]+$ ]] && [ "$reply" -ge 1 ] && [ "$reply" -le "$count" ]; then
        printf -v "$var" '%s' "${options[$((reply - 1))]}"
        return 0
      fi
      ui_warn "Escribe un número entre 1 y $count."
    done
  fi
  ui_cursor_hide
  while true; do
    ui_menu_draw "$sel" "$drawn" false "$count" "${options[@]}"
    drawn=true
    ui_key
    case "$UI_KEY" in
      up) sel=$(((sel + count - 1) % count)) ;;
      down|tab) sel=$(((sel + 1) % count)) ;;
      enter) break ;;
      eof) break ;;
      [1-9])
        if [ "$UI_KEY" -le "$count" ]; then sel=$((UI_KEY - 1)); break; fi
        ;;
    esac
  done
  ui_menu_draw "$sel" true true "$count" "${options[@]}"
  ui_cursor_show
  printf -v "$var" '%s' "${options[$sel]}"
}

# ── Argumentos ──
usage() {
  cat << 'EOF'
Uso: update-oozedots.sh [opciones]

  Sin opciones, en una terminal, se abre un menú para elegir qué hacer.

  --check     Solo informa si hay una actualización disponible
  --system    También hace una actualización completa del sistema (Arch)
  --force     Repite la descompresión, la compilación nativa y la revisión de enlaces
              aunque no haya cambios
  --replace   Respalda y reemplaza los archivos reales que bloquean un enlace (sin preguntar)
  --keep      Conserva los archivos reales que bloquean un enlace (sin preguntar)
  -y, --yes   No pregunta; usa la respuesta segura en cada pregunta
  -h, --help  Muestra esta ayuda
EOF
}

parse_args() {
  while [ "$#" -gt 0 ]; do
    ARGS_GIVEN=true
    case "$1" in
      --check) CHECK=true ;;
      --system) SYSTEM=true ;;
      --force) FORCE=true ;;
      --replace) CONFLICT_POLICY="backup" ;;
      --keep) CONFLICT_POLICY="skip" ;;
      -y|--yes) ASSUME_YES=true ;;
      -h|--help) usage; exit 0 ;;
      *) ui_err "Opción desconocida: $1"; usage; exit 1 ;;
    esac
    shift
  done
}

quick_arch() {
  if [ -f /etc/arch-release ] && command -v pacman >/dev/null 2>&1; then
    IS_ARCH=true
  fi
}

show_menu() {
  local choice options=()
  options=("Actualizar ahora (recomendado)" "Solo buscar novedades (no cambia nada)")
  if $IS_ARCH; then options+=("Actualizar y también todo el sistema"); fi
  options+=("Forzar: repetir descompresión y compilaciones" "Salir")
  ask_choice choice "¿Qué quieres hacer?" 1 \
    "Muévete con las flechas y pulsa Enter." \
    -- "${options[@]}"
  case "$choice" in
    "Solo buscar"*) CHECK=true ;;
    "Actualizar y también"*) SYSTEM=true ;;
    "Forzar"*) FORCE=true ;;
    "Salir") ui_info "Cancelado. No se cambió nada."; exit 0 ;;
  esac
}

# ── Utilidades ──
resolve_conflict() {
  case "$CONFLICT_POLICY" in
    backup) return 0 ;;
    skip) return 1 ;;
    *) ask_yes_no "¿Reemplazarlo por la versión de los dotfiles?" n \
         "El actual se mueve a ${1}.bak-${STAMP}; no se borra nada." ;;
  esac
}

sudo_keepalive_start() {
  if $SUDO_READY; then return 0; fi
  if ! sudo -v; then
    ui_err "Falló la autenticación de sudo."
    exit 1
  fi
  ( while kill -0 "$$" 2>/dev/null; do sudo -n true 2>/dev/null; sleep 50; done ) &
  SUDO_PID=$!
  SUDO_READY=true
}

on_exit() {
  local rc=$?
  if [ -n "$SUDO_PID" ]; then kill "$SUDO_PID" 2>/dev/null || true; fi
  ui_cursor_show
  if [ "$rc" -ne 0 ]; then
    if $STASHED; then
      ui_warn "Se detuvo antes de terminar. Tus cambios locales están en el stash: git -C ~/dotfiles stash pop"
    fi
    if [ -n "$AUTOGEN_BAK" ] && [ -d "$AUTOGEN_BAK" ]; then
      ui_warn "Se detuvo antes de terminar. Tus archivos de apariencia generados están en: $AUTOGEN_BAK"
    fi
  fi
}
trap on_exit EXIT
trap 'exit 130' INT

state_get() {
  if [ ! -f "$STATE_FILE" ]; then return 0; fi
  sed -n "s/^$1=//p" "$STATE_FILE" | head -n1
}

state_set() {
  local tmp="$STATE_FILE.tmp"
  mkdir -p "$(dirname "$STATE_FILE")"
  if [ -f "$STATE_FILE" ]; then
    grep -v "^$1=" "$STATE_FILE" > "$tmp" || true
  else
    : > "$tmp"
  fi
  echo "$1=$2" >> "$tmp"
  mv -f "$tmp" "$STATE_FILE"
}

file_hash() {
  sha256sum "$1" | cut -d' ' -f1
}

oozeshell_tools() {
  if [ -d "$QS_DIR/OozeShell/Tools" ]; then
    printf '%s\n' "$QS_DIR/OozeShell/Tools"
  else
    printf '%s\n' "$QS_DIR/OozeShell/tools"
  fi
}

changed_in() {
  printf '%s\n' "$CHANGED_FILES" | awk -v p="$1" 'index($0, p) == 1 { found = 1 } END { exit !found }'
}

git_exclude() {
  local excl
  excl="$(git -C "$DOTFILES" rev-parse --absolute-git-dir)/info/exclude"
  mkdir -p "$(dirname "$excl")"
  grep -qxF "$1" "$excl" 2>/dev/null || echo "$1" >> "$excl"
}

qt_version() {
  if $IS_ARCH; then
    pacman -Q qt6-base 2>/dev/null | awk '{print $2}' || true
  fi
}

qt_changed() {
  if [ -z "$QT_RECORDED" ] || [ -z "$QT_NOW" ]; then return 1; fi
  [ "$QT_RECORDED" != "$QT_NOW" ]
}

zip_changed() {
  [ -n "$CUR_ZIP" ] && [ "$CUR_ZIP" != "$INSTALLED_ZIP" ]
}

oozewalls_installed() {
  [ -x "$HOME/.local/bin/oozewalls" ]
}

oozewalls_zip_changed() {
  oozewalls_installed && [ -n "$CUR_OW_ZIP" ] && [ "$CUR_OW_ZIP" != "$INSTALLED_OW_ZIP" ]
}

# ── Descompresión de los zips ──
unzip_to() {
  local zip="$1" dest="$2"
  if command -v unzip >/dev/null 2>&1; then
    unzip -qo "$zip" -d "$dest"
  elif ! $IS_ARCH && command -v nix-shell >/dev/null 2>&1; then
    nix-shell -p unzip --run "unzip -qo '$zip' -d '$dest'"
  else
    return 1
  fi
}

oozewalls_root() {
  local d
  if [ -f "$OOZEWALLS_SRC/Cargo.toml" ]; then
    printf '%s\n' "$OOZEWALLS_SRC"
    return 0
  fi
  for d in "$OOZEWALLS_SRC"/*/; do
    if [ -f "${d}Cargo.toml" ]; then
      printf '%s\n' "${d%/}"
      return 0
    fi
  done
  return 1
}

extract_oozewalls() {
  mkdir -p "$OOZEWALLS_SRC"
  find "$OOZEWALLS_SRC" -mindepth 1 -maxdepth 1 ! -name target -exec rm -rf {} +
  unzip_to "$OOZEWALLS_ZIP" "$OOZEWALLS_SRC" || return 1
  oozewalls_root >/dev/null
}

# ── Comprobaciones previas ──
pre_checks() {
  local gitdir

  if [ "$(id -u)" -eq 0 ]; then
    ui_err "No ejecutes este actualizador como root. Úsalo con tu usuario normal."
    exit 1
  fi
  if [ ! -d "$DOTFILES" ]; then
    ui_err "No se encontró la carpeta de los dotfiles: $DOTFILES"
    exit 1
  fi
  if ! git -C "$DOTFILES" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    ui_err "$DOTFILES no es un repositorio git."
    exit 1
  fi
  if [ ! -L "$HOME/.config/hypr" ] || [ "$(readlink "$HOME/.config/hypr")" != "$DOTFILES/.config/hypr" ]; then
    ui_err "No hay una instalación existente (~/.config/hypr no está enlazado a los dotfiles)."
    ui_more "Ejecuta primero install-oozedots.sh."
    exit 1
  fi
  if [ ! -f "$INSTALLER" ]; then
    ui_err "No se encontró $INSTALLER"
    exit 1
  fi

  gitdir="$(git -C "$DOTFILES" rev-parse --absolute-git-dir)"
  if [ -e "$gitdir/MERGE_HEAD" ] || [ -d "$gitdir/rebase-merge" ] || [ -d "$gitdir/rebase-apply" ]; then
    ui_err "Hay un merge o rebase en curso en $DOTFILES. Termínalo o abórtalo primero."
    exit 1
  fi
  if ! UPSTREAM="$(git -C "$DOTFILES" rev-parse --abbrev-ref '@{u}' 2>/dev/null)"; then
    ui_err "La rama actual no tiene upstream."
    ui_more "Defínelo con: git -C ~/dotfiles branch --set-upstream-to=origin/main"
    exit 1
  fi
  ui_ok "Instalación encontrada: $DOTFILES (sigue a $UPSTREAM)"
}

detect_distro() {
  local h
  if $IS_ARCH; then
    for h in paru yay; do
      if command -v "$h" >/dev/null 2>&1; then AUR_HELPER="$h"; break; fi
    done
    ui_ok "Arch Linux detectado (ayudante del AUR: ${AUR_HELPER:-ninguno})"
  else
    ui_ok "Sistema que no es Arch: los paquetes se gestionan fuera de este actualizador"
  fi
}

snapshot_state() {
  local d
  for d in swaync swayosd; do
    if [ -L "$HOME/.config/$d" ] && [ "$(readlink "$HOME/.config/$d")" = "$DOTFILES/.config/$d" ]; then
      INSTALL_LEGACY=true
    fi
  done
  if grep -qE '^hl\.env\("(LIBVA_DRIVER_NAME|__GLX_VENDOR_LIBRARY_NAME)", "nvidia"\)' "$ENVLUA" 2>/dev/null; then
    HAS_NVIDIA=true
  fi
  if [ -f "$ZIP_FILE" ]; then CUR_ZIP="$(file_hash "$ZIP_FILE")"; fi
  INSTALLED_ZIP="$(state_get zip)"
  if [ -z "$INSTALLED_ZIP" ] && git -C "$DOTFILES" cat-file -e "HEAD:OozeShell.zip" 2>/dev/null; then
    INSTALLED_ZIP="$(git -C "$DOTFILES" show "HEAD:OozeShell.zip" | sha256sum | cut -d' ' -f1)"
  fi
  if [ -f "$OOZEWALLS_ZIP" ]; then CUR_OW_ZIP="$(file_hash "$OOZEWALLS_ZIP")"; fi
  INSTALLED_OW_ZIP="$(state_get oozewalls_zip)"
  if [ -z "$INSTALLED_OW_ZIP" ] && git -C "$DOTFILES" cat-file -e "HEAD:OozeWalls.zip" 2>/dev/null; then
    INSTALLED_OW_ZIP="$(git -C "$DOTFILES" show "HEAD:OozeWalls.zip" | sha256sum | cut -d' ' -f1)"
  fi
  QT_RECORDED="$(state_get qt)"
  QT_NOW="$(qt_version)"
}

# ── Repositorio ──
fetch_remote() {
  ui_task "Consultando $UPSTREAM"
  if ! git -C "$DOTFILES" fetch --quiet; then
    ui_err "No se pudo conectar con el remoto. Revisa tu conexión."
    exit 1
  fi
  read -r AHEAD BEHIND < <(git -C "$DOTFILES" rev-list --left-right --count "HEAD...@{u}")
  if [ "$BEHIND" -gt 0 ]; then
    ui_info "$BEHIND commit(s) nuevos disponibles:"
    git -C "$DOTFILES" log --oneline --no-decorate -n 10 "HEAD..@{u}" | sed 's/^/      /'
    if [ "$BEHIND" -gt 10 ]; then ui_more "... y $((BEHIND - 10)) más"; fi
  else
    ui_ok "No hay commits nuevos en $UPSTREAM"
  fi
  if [ "$AHEAD" -gt 0 ]; then
    ui_info "Tienes $AHEAD commit(s) locales sin subir."
  fi
}

nothing_to_do() {
  if [ "$BEHIND" -gt 0 ] || $FORCE || $SYSTEM; then return 1; fi
  if [ ! -d "$QS_DIR/OozeShell" ]; then return 1; fi
  if zip_changed; then return 1; fi
  if oozewalls_zip_changed; then return 1; fi
  if qt_changed; then return 1; fi
  return 0
}

save_autogen() {
  local f
  AUTOGEN_BAK="$(mktemp -d)"
  while IFS= read -r -d '' f; do
    if [ -f "$DOTFILES/$f" ]; then
      mkdir -p "$AUTOGEN_BAK/$(dirname "$f")"
      cp -f "$DOTFILES/$f" "$AUTOGEN_BAK/$f"
    fi
  done < <(git -C "$DOTFILES" ls-files -z "$AUTOGEN_REL")
  git -C "$DOTFILES" ls-files -z "$AUTOGEN_REL" | xargs -0 -r git -C "$DOTFILES" update-index --no-skip-worktree
  git -C "$DOTFILES" ls-files -z "$AUTOGEN_REL" | xargs -0 -r git -C "$DOTFILES" checkout --quiet --
}

restore_autogen() {
  local f
  while IFS= read -r -d '' f; do
    if [ -f "$AUTOGEN_BAK/$f" ]; then cp -f "$AUTOGEN_BAK/$f" "$DOTFILES/$f"; fi
  done < <(git -C "$DOTFILES" ls-files -z "$AUTOGEN_REL")
  rm -rf "$AUTOGEN_BAK"
  AUTOGEN_BAK=""
  if [ -n "$(git -C "$DOTFILES" ls-files "$AUTOGEN_REL")" ]; then
    git -C "$DOTFILES" ls-files -z "$AUTOGEN_REL" | xargs -0 git -C "$DOTFILES" update-index --skip-worktree
    git_exclude "$AUTOGEN_REL/"
  fi
}

stash_local() {
  if [ -n "$(git -C "$DOTFILES" status --porcelain --untracked-files=no)" ]; then
    git -C "$DOTFILES" stash push --quiet -m "oozedots-update-${STAMP}"
    STASHED=true
    ui_ok "Tus cambios locales se apartaron (stash)"
  fi
}

unstash_local() {
  if ! $STASHED; then return 0; fi
  if git -C "$DOTFILES" stash pop --quiet; then
    ui_ok "Tus cambios locales se volvieron a aplicar"
  else
    git -C "$DOTFILES" reset --hard --quiet HEAD
    STASH_KEPT=true
    ui_warn "Tus cambios locales chocan con la actualización."
    ui_more "El repositorio quedó limpio en la versión nueva; no se perdió nada, tus cambios"
    ui_more "siguen en el stash. Revísalos y vuelve a aplicarlos a mano:"
    ui_more "  git -C ~/dotfiles stash show -p"
    ui_more "  git -C ~/dotfiles stash pop"
  fi
  STASHED=false
}

pull_upstream() {
  if [ "$BEHIND" -eq 0 ]; then return 0; fi
  if [ "$AHEAD" -eq 0 ]; then
    if git -C "$DOTFILES" merge --ff-only --quiet '@{u}'; then
      ui_ok "Avance rápido hasta $UPSTREAM"
      return 0
    fi
    ui_err "Falló el avance rápido."
    return 1
  fi
  ui_warn "Tu rama se separó de $UPSTREAM ($AHEAD locales, $BEHIND remotos)."
  if ask_yes_no "¿Hacer rebase de tus commits locales sobre los remotos?" n \
    "Si el rebase tiene conflictos se aborta y no cambia nada."; then
    if git -C "$DOTFILES" rebase --quiet '@{u}'; then
      ui_ok "Rebase hecho sobre $UPSTREAM"
      return 0
    fi
    git -C "$DOTFILES" rebase --abort || true
    ui_err "El rebase tuvo conflictos y se abortó. No se cambió nada."
    return 1
  fi
  ui_more "Omitido. Resuélvelo a mano: git -C ~/dotfiles pull --rebase"
  return 1
}

sync_repo() {
  OLD_HEAD="$(git -C "$DOTFILES" rev-parse HEAD)"
  save_autogen
  stash_local
  if ! pull_upstream; then PULL_FAILED=true; fi
  unstash_local
  restore_autogen
  NEW_HEAD="$(git -C "$DOTFILES" rev-parse HEAD)"
  if [ "$OLD_HEAD" != "$NEW_HEAD" ]; then
    CHANGED_FILES="$(git -C "$DOTFILES" diff --name-only "$OLD_HEAD" "$NEW_HEAD")"
    RESTART_NEEDED=true
  fi
}

# ── Arch ──
pkg_installed() { pacman -Qq "$1" >/dev/null 2>&1; }

install_pkgs() {
  local repo=() aur=() p
  for p in "$@"; do
    if pkg_installed "$p"; then
      continue
    elif pacman -Si "$p" >/dev/null 2>&1; then
      repo+=("$p")
    else
      aur+=("$p")
    fi
  done

  if [ "${#repo[@]}" -gt 0 ]; then
    sudo_keepalive_start
    if ! sudo pacman -S --needed --noconfirm "${repo[@]}"; then
      ui_warn "Falló el lote; reintentando uno por uno..."
      for p in "${repo[@]}"; do
        sudo pacman -S --needed --noconfirm "$p" || FAILED+=("$p")
      done
    fi
  fi

  if [ "${#aur[@]}" -gt 0 ]; then
    if [ -z "$AUR_HELPER" ]; then
      for p in "${aur[@]}"; do FAILED+=("$p (AUR, sin ayudante)"); done
    elif $ASSUME_YES; then
      for p in "${aur[@]}"; do FAILED+=("$p (AUR, no se compila con --yes)"); done
    elif ! "$AUR_HELPER" -S --needed "${aur[@]}"; then
      ui_warn "Falló el lote; reintentando uno por uno..."
      for p in "${aur[@]}"; do
        "$AUR_HELPER" -S --needed "$p" || FAILED+=("$p")
      done
    fi
  fi
}

install_first() {
  local p
  for p in "$@"; do
    if pkg_installed "$p"; then return 0; fi
  done
  if $ASSUME_YES && [ -z "$AUR_HELPER" ]; then
    FAILED+=("$* (no se pudo instalar ninguna variante)")
    return 0
  fi
  sudo_keepalive_start
  for p in "$@"; do
    if pacman -Si "$p" >/dev/null 2>&1; then
      if sudo pacman -S --needed --noconfirm "$p"; then return 0; fi
    elif [ -n "$AUR_HELPER" ] && ! $ASSUME_YES && "$AUR_HELPER" -Si "$p" >/dev/null 2>&1; then
      if "$AUR_HELPER" -S --needed "$p"; then return 0; fi
    fi
  done
  FAILED+=("$* (no se pudo instalar ninguna variante)")
}

check_hyprland() {
  local ver
  ver="$(pacman -Q hyprland 2>/dev/null | awk '{print $2}')"
  ver="${ver#*:}"
  ver="${ver%%-*}"
  [ -n "$ver" ] || return 0
  if [ "$(printf '%s\n%s\n' "0.55.0" "$ver" | sort -V | head -n1)" != "0.55.0" ]; then
    ui_warn "hyprland $ver es anterior a la 0.55: la configuración Lua (hyprland.lua) necesita 0.55 o superior."
  fi
}

system_update() {
  if ! $IS_ARCH; then return 0; fi
  if ! $SYSTEM; then
    if ! ask_yes_no "¿Hacer una actualización completa del sistema (sudo pacman -Syu)?" n \
      "Arch no admite actualizaciones parciales: se actualiza todo o nada." \
      "Recomendado cuando las versiones de Qt o Hyprland están atrasadas."; then
      return 0
    fi
  fi
  sudo_keepalive_start
  ui_task "Actualizando el sistema"
  if ! sudo pacman -Syu --noconfirm; then
    FAILED+=("actualización del sistema (pacman -Syu)")
    return 0
  fi
  QT_NOW="$(qt_version)"
  if [ -z "$AUR_HELPER" ]; then return 0; fi
  if $ASSUME_YES; then
    ui_info "No se actualizaron los paquetes del AUR (--yes). Ejecuta: $AUR_HELPER -Sua --devel"
  elif ! "$AUR_HELPER" -Sua --devel; then
    FAILED+=("actualización del AUR ($AUR_HELPER -Sua)")
  fi
}

check_variants() {
  local group p found
  local missing=()
  for group in "quickshell quickshell-git" "awww awww-git" "wl-clipboard wl-clipboard-rs" "cliphist cliphist-git"; do
    found=false
    for p in $group; do
      if pkg_installed "$p"; then found=true; fi
    done
    if ! $found; then missing+=("$group"); fi
  done
  if [ "${#missing[@]}" -eq 0 ]; then return 0; fi
  ui_info "Faltan (sirve cualquier variante): ${missing[*]}"
  if ask_yes_no "¿Instalarlos?" y \
    "Versión estable o -git, la que haya, igual que en el instalador."; then
    for group in "${missing[@]}"; do
      install_first $group
    done
  fi
}

update_packages() {
  local missing=() p
  if ! $IS_ARCH; then return 0; fi

  mapfile -t BASE < <(sed -n '/^  BASE=(/,/^  )/p' "$INSTALLER" | sed '1d;$d' | tr -s ' \t' '\n\n' | grep -v '^$')
  if [ "${#BASE[@]}" -eq 0 ]; then
    ui_warn "No se pudo leer la lista BASE de install-oozedots.sh; se omite la revisión de paquetes."
    return 0
  fi
  for p in "${BASE[@]}"; do
    if ! pkg_installed "$p"; then missing+=("$p"); fi
  done
  if [ "${#missing[@]}" -eq 0 ]; then
    ui_ok "Todos los paquetes base están instalados"
  else
    ui_info "Faltan paquetes base: ${missing[*]}"
    if ask_yes_no "¿Instalarlos?" y "Paquetes agregados al instalador desde tu última ejecución."; then
      install_pkgs "${missing[@]}"
    fi
  fi
  check_variants
  check_hyprland
}

update_tachidesk_ctl() {
  local tmp
  if ! $IS_ARCH || [ ! -e "$TACHIDESK_CTL_SYS" ]; then return 0; fi
  tmp="$(mktemp)"
  cat > "$tmp" << 'EOF'
#!/usr/bin/env bash
case "$1" in
  start|stop|restart|enable|disable) systemctl --user "$1" tachidesk.service ;;
  status) systemctl --user status tachidesk.service --no-pager ;;
  *) echo "Uso: tachidesk {start|stop|restart|status|enable|disable}"; exit 1 ;;
esac
EOF
  chmod +x "$tmp"
  if cmp -s "$tmp" "$TACHIDESK_CTL_SYS"; then
    rm -f "$tmp"
    return 0
  fi
  if ask_yes_no "¿Actualizar el comando de control 'tachidesk'?" y \
    "La copia instalada difiere de la que escribe el instalador." \
    "La antigua se guarda como ${TACHIDESK_CTL_SYS}.bak-${STAMP}."; then
    sudo_keepalive_start
    sudo cp -f "$TACHIDESK_CTL_SYS" "${TACHIDESK_CTL_SYS}.bak-${STAMP}" || true
    if sudo install -Dm755 "$tmp" "$TACHIDESK_CTL_SYS"; then
      ui_ok "Actualizado: $TACHIDESK_CTL_SYS"
    else
      FAILED+=("comando de control de tachidesk")
    fi
  fi
  rm -f "$tmp"
}

# ── OozeShell ──
extract_oozeshell() {
  local zip="$1" backup="" ok=false

  if ! command -v unzip >/dev/null 2>&1 && $IS_ARCH; then
    install_pkgs unzip
  fi
  if ! command -v unzip >/dev/null 2>&1 && { $IS_ARCH || ! command -v nix-shell >/dev/null 2>&1; }; then
    ui_err "Falta 'unzip'. Instálalo y vuelve a ejecutar."
    return 1
  fi
  mkdir -p "$QS_DIR"
  if [ -d "$QS_DIR/OozeShell" ]; then
    mkdir -p "$BACKUP_DIR"
    backup="$BACKUP_DIR/OozeShell.bak-${STAMP}"
    mv "$QS_DIR/OozeShell" "$backup"
  fi

  if unzip_to "$zip" "$QS_DIR" && [ -f "$QS_DIR/OozeShell/shell.qml" ]; then ok=true; fi

  if ! $ok; then
    rm -rf "$QS_DIR/OozeShell"
    if [ -n "$backup" ]; then mv "$backup" "$QS_DIR/OozeShell"; fi
    ui_err "Falló la descompresión (o el zip no trae OozeShell/shell.qml); se restauró tu OozeShell anterior."
    return 1
  fi
  rm -rf "$QS_DIR/OozeShell/native/AnimationController/build"
  if [ -n "$backup" ]; then
    ui_ok "OozeShell anterior guardado en $backup"
  fi
  ui_ok "OozeShell descomprimido desde $(basename "$zip")"
}

update_oozeshell() {
  if [ ! -f "$ZIP_FILE" ]; then
    ui_err "No se encontró $ZIP_FILE"
    FAILED+=("OozeShell.zip (no encontrado)")
    EXTRACT_FAILED=true
    return 0
  fi
  CUR_ZIP="$(file_hash "$ZIP_FILE")"

  if [ -n "$(git -C "$DOTFILES" ls-files ".config/quickshell/OozeShell" | head -n1)" ] && ! $FORCE; then
    ui_info "OozeShell está versionado en git aquí: el pull ya lo actualizó, no se descomprime el zip."
    ui_more "Usa --force para descomprimir el zip encima."
    if changed_in ".config/quickshell/OozeShell/"; then SHELL_CHANGED=true; fi
    return 0
  fi

  if ! $FORCE && [ -d "$QS_DIR/OozeShell" ] && [ "$CUR_ZIP" = "$INSTALLED_ZIP" ]; then
    ui_ok "OozeShell ya está al día"
    return 0
  fi

  ui_task "Descomprimiendo el OozeShell nuevo"
  if extract_oozeshell "$ZIP_FILE"; then
    SHELL_CHANGED=true
    RESTART_NEEDED=true
  else
    EXTRACT_FAILED=true
    FAILED+=("OozeShell (descompresión)")
  fi
}

update_native() {
  local script shellnix ok=false
  script="$(oozeshell_tools)/build-native.sh"
  shellnix="$QS_DIR/OozeShell/native/shell.nix"

  if [ ! -d "$NATIVE_PREFIX/OozeShell/Native" ]; then return 0; fi
  if ! $FORCE && ! $SHELL_CHANGED && ! qt_changed; then
    ui_ok "El núcleo nativo está al día"
    return 0
  fi
  if [ ! -f "$script" ]; then
    ui_info "Esta versión de OozeShell no trae módulo nativo; se omite."
    return 0
  fi

  ui_task "Recompilando el núcleo nativo con tu Qt actual"
  rm -rf "$QS_DIR/OozeShell/native/AnimationController/build"
  if $IS_ARCH; then install_pkgs cmake pkgconf; fi
  if ! $IS_ARCH && command -v nix-shell >/dev/null 2>&1; then
    nix-shell "$shellnix" --run "bash '$script' '$NATIVE_PREFIX'" && ok=true
  elif command -v cmake >/dev/null 2>&1; then
    bash "$script" "$NATIVE_PREFIX" && ok=true
  else
    ui_warn "Falta cmake."
  fi

  if $ok; then
    if [ -n "$QT_NOW" ]; then state_set qt "$QT_NOW"; fi
    git_exclude ".config/quickshell/OozeShell/native/AnimationController/build/"
    RESTART_NEEDED=true
    ui_ok "Núcleo nativo instalado en $NATIVE_PREFIX/OozeShell/Native"
  else
    FAILED+=("núcleo nativo (compilación)")
    ui_warn "El núcleo nativo no compiló. OozeShell sigue funcionando en QML puro."
    if ! $IS_ARCH && command -v nix-shell >/dev/null 2>&1; then
      ui_more "En NixOS el Qt de native/shell.nix debe ser el MISMO que usa quickshell."
      ui_more "Reintenta con:  nix-shell $shellnix --run 'bash $script'"
    else
      ui_more "Reintenta con:  bash $script"
    fi
  fi
}

# ── Enlaces y permisos ──
is_cachyos() {
  [ -r /etc/os-release ] && (. /etc/os-release && [ "${ID:-}" = "cachyos" ])
}

eac_opted_in() {
  [ -L "$HOME/.local/bin/cachyeac" ] || [ -L "$HOME/.config/zsh/cachyos-eac.zsh" ]
}

create_symlink() {
  local source="$1" target="$2"

  if [ ! -e "$source" ]; then
    ui_err "El origen no existe: $source"
    return 0
  fi
  mkdir -p "$(dirname "$target")"

  if [ -L "$target" ]; then
    if [ "$(readlink "$target")" != "$source" ]; then FOREIGN_LINKS+=("$target"); fi
    return 0
  fi
  if [ -e "$target" ]; then
    ui_warn "El destino ya existe (no es un enlace): $target"
    if resolve_conflict "$target"; then
      mv "$target" "${target}.bak-${STAMP}"
      ui_ok "Respaldo: ${target}.bak-${STAMP}"
    else
      ui_more "Omitido (se conserva tu archivo)."
      return 0
    fi
  fi
  ln -s "$source" "$target"
  ui_ok "Enlazado: $target -> $source"
}

link_configs() {
  local items=() item wm tool
  mapfile -t items < <(sed -n '/^config_items=(/,/^)/p' "$INSTALLER" | grep -o '"[^"]*"' | tr -d '"')
  if [ "${#items[@]}" -eq 0 ]; then
    ui_warn "No se pudo leer config_items de install-oozedots.sh; se omite la revisión de enlaces."
    return 0
  fi
  if $INSTALL_LEGACY; then items+=("swaync" "swayosd"); fi
  for wm in niri mango umbriel; do
    if [ -e "$DOTFILES/.config/$wm" ]; then items+=("$wm"); fi
  done

  mkdir -p "$HOME/.config" "$HOME/.local/bin"
  for item in "${items[@]}"; do
    create_symlink "$DOTFILES/.config/$item" "$HOME/.config/$item"
  done
  create_symlink "$DOTFILES/.config/VK-Th/themes" "$HOME/.config/vesktop/themes"
  create_symlink "$DOTFILES/.zshrc" "$HOME/.zshrc"
  create_symlink "$DOTFILES/random-fastfetch" "$HOME/.local/bin/random-fastfetch"
  if is_cachyos && eac_opted_in && [ -f "$DOTFILES/cachyeac.sh" ] && [ -f "$DOTFILES/cachyos-eac.zsh" ]; then
    create_symlink "$DOTFILES/cachyos-eac.zsh" "$HOME/.config/zsh/cachyos-eac.zsh"
    create_symlink "$DOTFILES/cachyeac.sh" "$HOME/.local/bin/cachyeac"
  fi
  if ! $IS_ARCH; then
    create_symlink "$DOTFILES/nix-rofi" "$HOME/.local/bin/nix-rofi"
  fi
  tool="$(oozeshell_tools)/oozeshell"
  if [ -f "$tool" ]; then
    chmod +x "$tool"
    create_symlink "$tool" "$HOME/.local/bin/oozeshell"
  fi

  ui_ok "Enlaces verificados"
  if [ "${#FOREIGN_LINKS[@]}" -gt 0 ]; then
    ui_info "Se dejaron tal cual (enlazados a otro sitio, quizá Home Manager): ${FOREIGN_LINKS[*]}"
  fi
}

fix_permissions() {
  if [ -f "$DOTFILES/random-fastfetch" ]; then chmod +x "$DOTFILES/random-fastfetch"; fi
  if [ -f "$DOTFILES/cachyeac.sh" ]; then chmod +x "$DOTFILES/cachyeac.sh"; fi
  if ! $IS_ARCH && [ -f "$DOTFILES/nix-rofi" ]; then chmod +x "$DOTFILES/nix-rofi"; fi
  find "$DOTFILES/.config" -type f \( -name '*.sh' -o -name '*.py' \) \
    -not -path '*/native/*/build/*' ! -perm -u+x -exec chmod +x {} + 2>/dev/null || true
  ui_ok "Los scripts son ejecutables"
}

migrate_ipc_binds() {
  local f legacy=() bak
  for f in \
    "$HOME/.config/hypr/modules/input/keybinds.lua" \
    "$HOME/.config/hypr/modules/startup/programs.lua" \
    "$HOME/.config/niri/modules/binds.kdl" \
    "$HOME/.config/mango/conf/keybinds.conf"; do
    [ -f "$f" ] || continue
    if grep -qE 'pacsearch|OozeShell-mango|OozeShell call apps|spawn "(qs|quickshell) ipc|,spawn,(qs|quickshell) ipc' "$f"; then
      legacy+=("$f")
    fi
  done
  if [ "${#legacy[@]}" -eq 0 ]; then
    ui_ok "Las llamadas IPC de los atajos están al día"
    return 0
  fi
  ui_warn "Llamadas IPC antiguas encontradas en: ${legacy[*]}"
  if ! ask_yes_no "¿Migrarlas ahora?" y \
    "Solo cambia la sintaxis de la llamada IPC; se guarda un respaldo en $BACKUP_DIR."; then
    ui_more "Omitido. Ejecuta install-oozedots.sh más tarde: también las migra."
    return 0
  fi
  mkdir -p "$BACKUP_DIR"
  for f in "${legacy[@]}"; do
    bak="$BACKUP_DIR/$(basename "$f").bak-${STAMP}"
    cp -f "$f" "$bak"
    sed -i -E \
      -e 's/(call( --)? )pacsearch /\1nixsearch /' \
      -e 's#spawn "(qs|quickshell) ipc#spawn-sh "\1 ipc#' \
      -e 's#,spawn,(qs|quickshell) ipc#,spawn_shell,\1 ipc#' \
      -e 's#OozeShell-mango/shell\.qml#OozeShell/shell.qml#g' \
      -e 's#(qs|quickshell) ipc -p (/home/[^/ ]+|~|\$HOME)/\.config/quickshell/OozeShell call (--[[:space:]]+)?apps #quickshell ipc -p ~/.config/quickshell/OozeShell/shell.qml call -- apps #g' \
      "$f"
    ui_ok "Llamadas IPC actualizadas en $f (respaldo: $bak)"
  done
  RESTART_NEEDED=true
}

update_fontconfig() {
  local src dst
  src="$(oozeshell_tools)/fonts/99-oozeshell-pixel.conf"
  dst="$HOME/.config/fontconfig/conf.d/99-oozeshell-pixel.conf"
  if ! $IS_ARCH || [ ! -f "$src" ]; then return 0; fi
  if ! cmp -s "$src" "$dst"; then
    mkdir -p "$(dirname "$dst")"
    cp -f "$src" "$dst"
    fc-cache -f >/dev/null 2>&1 || true
    ui_ok "fontconfig actualizado (iconos de respaldo)"
  fi
}

# ── Entorno ──
apply_env_lua() {
  local tmp qml_line
  qml_line='hl.env("QML_IMPORT_PATH", os.getenv("HOME") .. "/.local/share/oozeshell/qml")'

  if [ ! -f "$ENVLUA" ]; then
    ui_warn "No se encontró env.lua: $ENVLUA"
    ui_more "Si usas el núcleo nativo, agrega esto al entorno de tu sesión de Hyprland a mano:"
    ui_more "  $qml_line"
    return 0
  fi
  tmp="$(mktemp)"
  cp "$ENVLUA" "$tmp"

  if $IS_ARCH; then
    sed -i -E 's/^--[[:space:]]*(hl\.env\("ELECTRON_OZONE_PLATFORM_HINT", "auto"\).*)$/\1/' "$tmp"
    if $HAS_NVIDIA; then
      sed -i -E 's/^--[[:space:]]*(hl\.env\("LIBVA_DRIVER_NAME", "nvidia"\).*)$/\1/' "$tmp"
      sed -i -E 's/^--[[:space:]]*(hl\.env\("__GLX_VENDOR_LIBRARY_NAME", "nvidia"\).*)$/\1/' "$tmp"
    fi
  fi
  if [ -d "$NATIVE_PREFIX/OozeShell/Native" ] && ! grep -q 'QML_IMPORT_PATH' "$tmp"; then
    printf '\n-- OozeShell native core (added by install-oozedots.sh)\n%s\n' "$qml_line" >> "$tmp"
  fi

  if cmp -s "$tmp" "$ENVLUA"; then
    ui_ok "env.lua está al día"
  else
    mkdir -p "$BACKUP_DIR"
    cp -f "$ENVLUA" "$BACKUP_DIR/env.lua.bak-${STAMP}"
    cat "$tmp" > "$ENVLUA"
    ENV_CHANGED=true
    ui_ok "env.lua reaplicado (respaldo: $BACKUP_DIR/env.lua.bak-${STAMP})"
  fi
  rm -f "$tmp"
}

# ── Procesos residentes de OozeWalls ──
refresh_oozewalls() {
  local bin="$HOME/.local/bin/oozewalls" bg_re='oozewalls(-bin)? [_]_bg' live_re='oozewalls-live(-bin)? [_]_live'
  if [ ! -x "$bin" ]; then return 0; fi
  if ! pgrep -f "$bg_re" >/dev/null 2>&1 && ! pgrep -f "$live_re" >/dev/null 2>&1; then return 0; fi
  pkill -f "$bg_re" >/dev/null 2>&1 || true
  pkill -f "$live_re" >/dev/null 2>&1 || true
  if [ -n "${WAYLAND_DISPLAY:-}" ]; then
    sleep 1
    PATH="$HOME/.local/bin:$PATH" setsid -f "$bin" restore </dev/null >/dev/null 2>&1 || true
    ui_ok "Fondo reiniciado con el OozeWalls nuevo"
  else
    ui_info "Hay procesos de OozeWalls de la versión anterior; se renuevan al reaplicar el fondo o al reiniciar la sesión."
  fi
}

# ── Rust ──
cargo_works() {
  command -v cargo >/dev/null 2>&1 && cargo --version >/dev/null 2>&1
}

ensure_rust() {
  case ":$PATH:" in
    *":$HOME/.cargo/bin:"*) ;;
    *) export PATH="$HOME/.cargo/bin:$PATH" ;;
  esac
  if cargo_works; then
    ui_ok "Rust listo: $(cargo --version)"
    return 0
  fi
  if command -v rustup >/dev/null 2>&1; then
    ui_task "rustup está instalado pero sin toolchain: descargando la estable"
    rustup default stable || return 1
  elif sudo pacman -S --needed --noconfirm rust; then
    :
  elif sudo pacman -S --needed --noconfirm rustup && rustup default stable; then
    :
  else
    return 1
  fi
  hash -r
  if cargo_works; then
    ui_ok "Rust listo: $(cargo --version)"
    return 0
  fi
  return 1
}

# ── Partes opcionales ──
update_oozewalls() {
  local dir ok=false
  if ! oozewalls_installed; then return 0; fi
  if [ ! -f "$OOZEWALLS_ZIP" ]; then
    ui_info "No se encontró OozeWalls.zip en $DOTFILES; el motor instalado se deja como está."
    return 0
  fi
  if ! $FORCE && ! oozewalls_zip_changed; then
    ui_ok "OozeWalls está al día"
    return 0
  fi
  if ! ask_yes_no "OozeWalls cambió. ¿Recompilarlo ahora?" y \
    "Escrito en Rust; tarda unos minutos. Si dices que no, el binario viejo sigue funcionando." \
    "El código se descomprime de OozeWalls.zip en $OOZEWALLS_SRC."; then
    ui_info "Sin recompilar, SlideView y otras novedades del motor no estarán disponibles; OozeShell recorta la imagen mientras tanto."
    return 0
  fi

  if $IS_ARCH; then
    install_pkgs base-devel pkgconf mpv wayland libxkbcommon mesa libglvnd fontconfig freetype2 \
      libx11 libxcursor libxrandr libxi xdg-desktop-portal xdg-desktop-portal-gtk
    if ! ensure_rust; then
      ui_warn "No se pudo dejar Rust listo; el motor instalado se deja como está."
      ui_more "Prueba a mano:  sudo pacman -Syu rust   (o: rustup default stable)"
      FAILED+=("oozewalls (rust)")
      return 0
    fi
  fi

  ui_task "Descomprimiendo OozeWalls.zip en $OOZEWALLS_SRC"
  if ! extract_oozewalls; then
    FAILED+=("oozewalls (descompresión)")
    ui_warn "No se pudo descomprimir OozeWalls.zip; el motor instalado se deja como está."
    return 0
  fi
  dir="$(oozewalls_root)"
  chmod +x "$dir/install.sh"

  ui_task "Compilando el motor OozeWalls"
  if ! $IS_ARCH && [ -d /nix/store ] && command -v nix-shell >/dev/null 2>&1 && [ -f "$dir/shell.nix" ]; then
    nix-shell "$dir/shell.nix" --run "bash '$dir/install.sh'" && ok=true
  elif cargo_works; then
    bash "$dir/install.sh" && ok=true
  else
    ui_warn "Cargo no está disponible o no tiene toolchain."
  fi

  if $ok; then
    state_set oozewalls_zip "$CUR_OW_ZIP"
    ui_ok "OozeWalls recompilado: $HOME/.local/bin/oozewalls"
    refresh_oozewalls
  else
    FAILED+=("oozewalls (compilación)")
    if ! $IS_ARCH && [ -d /nix/store ] && [ -f "$dir/shell.nix" ]; then
      ui_warn "OozeWalls no compiló. Reintenta con:  nix-shell $dir/shell.nix --run 'bash $dir/install.sh'"
    else
      ui_warn "OozeWalls no compiló. Reintenta con:  bash $dir/install.sh"
    fi
  fi
}

# ── Resumen ──
summary() {
  local f
  ui_rule
  if [ "${#FAILED[@]}" -gt 0 ]; then
    ui_big "CASI LISTO" 2 yellow
    ui_center "La actualización terminó, pero faltó algo" "$C_BOLD"
    echo
    ui_warn "Estos pasos NO se completaron:"
    for f in "${FAILED[@]}"; do ui_more "- $f"; done
    ui_more "Revisa los nombres con: pacman -Ss <nombre>  /  ${AUR_HELPER:-paru} -Ss <nombre>"
  else
    ui_big "LISTO" 2 green
    ui_center "OozeDots se actualizó correctamente" "$C_BOLD"
  fi
  echo
  if [ "$OLD_HEAD" != "$NEW_HEAD" ]; then
    ui_row "Repositorio" "${OLD_HEAD:0:7} -> ${NEW_HEAD:0:7}"
  fi
  if $STASH_KEPT; then
    ui_row "Cambios locales" "siguen en el stash (mira el aviso de arriba)"
  fi
  if $ENV_CHANGED; then
    ui_row "env.lua" "cambió: cierra sesión y vuelve a entrar"
  fi
  if ! $IS_ARCH && changed_in "NixOSInstallation.md"; then
    ui_row "Dependencias" "la lista cambió: revisa $NIXOS_MD"
  fi
  if changed_in "update-oozedots.sh"; then
    ui_row "Actualizador" "cambió: ejecútalo otra vez para usar los pasos nuevos"
  fi
  if changed_in "install-oozedots.sh"; then
    ui_row "Instalador" "cambió: lee las diferencias si dependes de sus preguntas"
  fi
}

restart_shell() {
  local launch
  launch="$(oozeshell_tools)/ooze-launch.sh"
  if ! $RESTART_NEEDED; then return 0; fi
  if [ ! -f "$launch" ] || [ -z "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then
    echo
    printf '  %sReinicio:%s  cierra sesión y vuelve a entrar (o ejecuta: bash %s)\n' "$C_BOLD" "$C_RESET" "$launch"
    return 0
  fi
  if ask_yes_no "¿Recargar Hyprland y reiniciar OozeShell ahora?" n \
    "Cierra y vuelve a abrir el shell; tus ventanas no se tocan."; then
    if command -v hyprctl >/dev/null 2>&1; then timeout 15 hyprctl reload </dev/null >/dev/null 2>&1 || true; fi
    setsid -f bash "$launch" </dev/null >/dev/null 2>&1
    ui_ok "OozeShell se está reiniciando"
  else
    echo
    printf '  %sMás tarde:%s  hyprctl reload  ·  bash %s\n' "$C_BOLD" "$C_RESET" "$launch"
  fi
}

# ── Principal ──
main() {
  parse_args "$@"
  quick_arch

  ui_hero "OOZEDOTS" "Actualizador · Hyprland + OozeShell"

  if ! $ARGS_GIVEN && $UI_TTY; then
    show_menu
  fi

  if $CHECK; then
    UI_PHASE_TOTAL=0
  elif $IS_ARCH; then
    UI_PHASE_TOTAL=6
  else
    UI_PHASE_TOTAL=5
  fi

  ui_phase "Revisando" "REVISANDO"
  pre_checks
  detect_distro
  snapshot_state
  fetch_remote

  if $CHECK; then
    if zip_changed; then ui_info "OozeShell.zip es distinto del instalado."; fi
    if oozewalls_zip_changed; then ui_info "OozeWalls.zip es distinto del instalado."; fi
    if qt_changed; then ui_info "Qt cambió ($QT_RECORDED -> $QT_NOW): el núcleo nativo necesita recompilarse."; fi
    ui_rule
    if [ "$BEHIND" -gt 0 ] || zip_changed || oozewalls_zip_changed || qt_changed; then
      ui_big "HAY NOVEDADES" 1 yellow
      ui_center "Ejecuta update-oozedots.sh para aplicarlas" "$C_BOLD"
    else
      ui_big "AL DIA" 2 green
      ui_center "Ya está todo al día" "$C_BOLD"
    fi
    echo
    exit 0
  fi
  if nothing_to_do; then
    ui_rule
    ui_big "AL DIA" 2 green
    ui_center "Ya está todo al día" "$C_BOLD"
    echo
    exit 0
  fi

  ui_phase "Repositorio" "REPOSITORIO"
  sync_repo
  if $PULL_FAILED; then
    ui_err "El repositorio no se actualizó; se omitió el resto de la actualización."
    exit 1
  fi

  if $IS_ARCH; then
    ui_phase "Arch Linux" "ARCH LINUX"
    system_update
    update_packages
    update_tachidesk_ctl
  fi

  ui_phase "OozeShell" "OOZESHELL"
  update_oozeshell
  update_native

  ui_phase "Enlaces y permisos" "ENLACES Y PERMISOS"
  link_configs
  fix_permissions
  migrate_ipc_binds
  update_fontconfig

  ui_phase "Entorno" "ENTORNO"
  apply_env_lua
  update_oozewalls

  if ! $EXTRACT_FAILED && [ -n "$CUR_ZIP" ]; then state_set zip "$CUR_ZIP"; fi
  if [ -z "$(state_get qt)" ] && [ -n "$QT_NOW" ]; then state_set qt "$QT_NOW"; fi

  summary
  restart_shell
}

if [ "${BASH_SOURCE[0]}" = "$0" ]; then
  main "$@"
  exit 0
fi

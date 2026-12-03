#!/usr/bin/env bash

set -euo pipefail

DOTFILES="$HOME/dotfiles"
NIXOS_MD="$DOTFILES/NixOSInstallation.md"
QS_DIR="$DOTFILES/.config/quickshell"
STAMP="$(date +%Y%m%d-%H%M%S)"
BACKUP_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/oozeshell/backups"

INSTALL_LEGACY=false
IS_ARCH=false
IS_UPDATE=false
HAS_NVIDIA=false
SUWAYOMI_OK=false
NATIVE_OK=false
OOZEWALLS_OK=false
NATIVE_PREFIX="$HOME/.local/share/oozeshell/qml"
AUR_HELPER=""
FAILED=()

ASSUME_YES=false
DRY_RUN=false
QUICK=false
ARCH_DETECTED=false
ZIP_FILE="$DOTFILES/OozeShell.zip"
OOZEWALLS_ZIP="$DOTFILES/OozeWalls.zip"
OOZEWALLS_SRC="${XDG_DATA_HOME:-$HOME/.local/share}/oozewalls/src"
STATE_FILE="${XDG_DATA_HOME:-$HOME/.local/share}/oozeshell/update-state"
TERM_SKIP="Ya tengo una"
TERM_CHOICE="$TERM_SKIP"
CONFLICT_POLICY="ask"
OPT_PARU=false
OPT_UPDATE=false
OPT_SERVICES=false
OPT_WAYBAR=false
OPT_EXTRAS=false
OPT_SUWAYOMI=false
OPT_SUWAYOMI_START=false
OPT_NATIVE=false
OPT_OOZEWALLS=false
OPT_OOZELOGIN=false
OOZELOGIN_OK=false
OOZELOGIN_REPO="https://github.com/oozeux/oozelogin"
OOZELOGIN_SRC="${XDG_DATA_HOME:-$HOME/.local/share}/oozeshell/oozelogin"
OOZELOGIN_LAYOUTS="us"
OPT_CACHYEAC=false
SUDO_PID=""
WIZ_INDEX=0
WIZ_TOTAL=0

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

# ── Cuestionario ──
ui_wizard_section() {
  WIZ_INDEX=$((WIZ_INDEX + 1))
  printf '\n%s%s┃ SECCIÓN %s de %s · %s%s\n' "$C_BOLD" "$C_CYAN" "$WIZ_INDEX" "$WIZ_TOTAL" "$1" "$C_RESET"
  printf '  %s\n' "$(ui_bar "$WIZ_INDEX" "$WIZ_TOTAL")"
}

show_about() {
  ui_phase "Qué incluye" "INCLUYE"
  ui_intro \
    "• Enlaces a tu configuración: Hyprland, OozeShell, terminales, rofi, waybar y más." \
    "• OozeShell: se descomprime OozeShell.zip en ~/dotfiles/.config/quickshell." \
    "• Opcional: núcleo nativo (C++) y motor de fondos OozeWalls (Rust)." \
    "• En Arch: instala los paquetes con pacman y el AUR. En NixOS: solo enlaza," \
    "  y deja la lista de dependencias en NixOSInstallation.md." \
    "• Nada se borra: lo que ya exista se respalda como nombre.bak-<fecha>."
}

on_exit() {
  if [ -n "$SUDO_PID" ]; then kill "$SUDO_PID" 2>/dev/null || true; fi
  ui_cursor_show
}
trap on_exit EXIT
trap 'exit 130' INT

# ── Utilidades ──
resolve_conflict() {
  case "$CONFLICT_POLICY" in
    backup) return 0 ;;
    skip) return 1 ;;
    *) ask_yes_no "¿Reemplazarlo por la versión de los dotfiles?" y \
         "El actual se mueve a ${1}.bak-${STAMP}; no se borra nada." ;;
  esac
}

sudo_keepalive_start() {
  if ! sudo -v; then
    ui_err "Falló la autenticación de sudo."
    exit 1
  fi
  ( while kill -0 "$$" 2>/dev/null; do sudo -n true 2>/dev/null; sleep 50; done ) &
  SUDO_PID=$!
}

create_symlink() {
  local source="$1"
  local target="$2"

  if [ ! -e "$source" ]; then
    ui_err "El origen no existe: $source"
    return 0
  fi

  mkdir -p "$(dirname "$target")"

  if [ -L "$target" ]; then
    if [ "$(readlink "$target")" = "$source" ]; then
      ui_ok "Ya enlazado: $target"
      return 0
    fi
    ui_warn "Reemplazando enlace existente: $target"
    rm "$target"
  elif [ -e "$target" ]; then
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

oozeshell_tools() {
  if [ -d "$QS_DIR/OozeShell/Tools" ]; then
    printf '%s\n' "$QS_DIR/OozeShell/Tools"
  else
    printf '%s\n' "$QS_DIR/OozeShell/tools"
  fi
}

oozeshell_services() {
  if [ -d "$QS_DIR/OozeShell/Services" ]; then
    printf '%s\n' "$QS_DIR/OozeShell/Services"
  else
    printf '%s\n' "$QS_DIR/OozeShell"
  fi
}

file_hash() {
  sha256sum "$1" | cut -d' ' -f1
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

extract_oozeshell() {
  local zip="$1" backup="" ok=false
  mkdir -p "$QS_DIR"
  if [ -d "$QS_DIR/OozeShell" ]; then
    mkdir -p "$BACKUP_DIR"
    backup="$BACKUP_DIR/OozeShell.bak-${STAMP}"
    mv "$QS_DIR/OozeShell" "$backup"
  fi
  if unzip_to "$zip" "$QS_DIR" && [ -f "$QS_DIR/OozeShell/shell.qml" ]; then
    ok=true
  fi
  if ! $ok; then
    rm -rf "$QS_DIR/OozeShell"
    if [ -n "$backup" ]; then mv "$backup" "$QS_DIR/OozeShell"; fi
    ui_err "No se pudo descomprimir OozeShell.zip (o no trae OozeShell/shell.qml)."
    if [ -n "$backup" ]; then ui_more "Se restauró tu OozeShell anterior."; fi
    return 1
  fi
  if [ -n "$backup" ]; then
    ui_ok "OozeShell anterior guardado en $backup"
  fi
  rm -rf "$QS_DIR/OozeShell/native/AnimationController/build"
  state_set zip "$(file_hash "$zip")"
  ui_ok "OozeShell descomprimido en $QS_DIR/OozeShell"
}

# ── Núcleo nativo ──
build_native() {
  local runner="${1:-}"
  local script="$(oozeshell_tools)/build-native.sh"
  local shellnix="$QS_DIR/OozeShell/native/shell.nix"
  local ok=false

  if [ ! -f "$script" ]; then
    ui_info "Esta versión de OozeShell no trae módulo nativo; se omite."
    return 0
  fi
  if [ -d "$NATIVE_PREFIX/OozeShell/Native" ]; then
    ui_info "El núcleo nativo ya existe: se recompila con tu Qt actual."
  fi

  if [ "$runner" = "nix" ]; then
    nix-shell "$shellnix" --run "bash '$script' '$NATIVE_PREFIX'" && ok=true
  else
    bash "$script" "$NATIVE_PREFIX" && ok=true
  fi

  if $ok; then
    NATIVE_OK=true
    ui_ok "Núcleo nativo instalado en $NATIVE_PREFIX/OozeShell/Native"
    if git -C "$DOTFILES" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
      local excl
      excl="$(git -C "$DOTFILES" rev-parse --git-path info/exclude)"
      mkdir -p "$(dirname "$excl")"
      grep -qxF ".config/quickshell/OozeShell/native/AnimationController/build/" "$excl" 2>/dev/null \
        || echo ".config/quickshell/OozeShell/native/AnimationController/build/" >> "$excl"
    fi
  else
    ui_warn "El núcleo nativo no compiló. OozeShell sigue funcionando en QML puro."
    if [ "$runner" = "nix" ]; then
      ui_more "En NixOS el Qt de native/shell.nix debe ser el MISMO que usa quickshell"
      ui_more "(mira el encabezado de native/shell.nix). Reintenta con:"
      ui_more "  nix-shell $shellnix --run 'bash $script'"
    else
      ui_more "Reintenta con:  bash $script"
    fi
  fi
  return 0
}

maybe_build_native_other() {
  local runner=""
  if ! $OPT_NATIVE; then return 0; fi
  if [ ! -f "$(oozeshell_tools)/build-native.sh" ]; then return 0; fi
  if command -v nix-shell >/dev/null 2>&1; then
    runner="nix"
  elif ! command -v cmake >/dev/null 2>&1; then
    ui_info "Núcleo nativo omitido (no hay nix-shell ni cmake)."
    return 0
  fi
  build_native "$runner"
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

# ── Motor OozeWalls ──
install_oozewalls() {
  local dir ok=false
  if ! $OPT_OOZEWALLS; then
    return 0
  fi
  if [ ! -f "$OOZEWALLS_ZIP" ]; then
    ui_info "No se encontró OozeWalls.zip en $DOTFILES; se omite."
    return 0
  fi
  ui_task "Compilando el motor OozeWalls"

  if $IS_ARCH; then
    install_pkgs base-devel pkgconf mpv wayland libxkbcommon mesa libglvnd fontconfig freetype2 \
      libx11 libxcursor libxrandr libxi xdg-desktop-portal xdg-desktop-portal-gtk
    if ! ensure_rust; then
      ui_warn "No se pudo dejar Rust listo (pacman y rustup fallaron)."
      ui_more "Prueba a mano:  sudo pacman -Syu rust   (o: rustup default stable)"
      FAILED+=("oozewalls (rust)")
      return 0
    fi
  fi

  ui_task "Descomprimiendo OozeWalls.zip en $OOZEWALLS_SRC"
  if ! extract_oozewalls; then
    ui_warn "No se pudo descomprimir OozeWalls.zip (¿está instalado 'unzip'?)."
    FAILED+=("oozewalls (descompresión)")
    return 0
  fi
  dir="$(oozewalls_root)"
  if [ ! -f "$dir/install.sh" ]; then
    ui_warn "OozeWalls.zip no trae install.sh."
    FAILED+=("oozewalls (sin install.sh)")
    return 0
  fi
  chmod +x "$dir/install.sh"

  if ! $IS_ARCH && [ -d /nix/store ] && command -v nix-shell >/dev/null 2>&1 && [ -f "$dir/shell.nix" ]; then
    nix-shell "$dir/shell.nix" --run "bash '$dir/install.sh'" && ok=true
  elif cargo_works; then
    bash "$dir/install.sh" && ok=true
  else
    ui_warn "Cargo no está disponible o no tiene toolchain; no se puede compilar OozeWalls."
  fi

  if $ok; then
    OOZEWALLS_OK=true
    state_set oozewalls_zip "$(file_hash "$OOZEWALLS_ZIP")"
    ui_ok "OozeWalls instalado: $HOME/.local/bin/oozewalls"
    refresh_oozewalls
  else
    if ! $IS_ARCH && [ -d /nix/store ] && [ -f "$dir/shell.nix" ]; then
      ui_warn "OozeWalls no compiló. Reintenta con:  nix-shell $dir/shell.nix --run 'bash $dir/install.sh'"
    else
      ui_warn "OozeWalls no compiló. Reintenta con:  bash $dir/install.sh"
    fi
    FAILED+=("oozewalls (compilación)")
  fi
  return 0
}

# ── OozeLogin ──
detect_layouts() {
  local l
  l="$(localectl status 2>/dev/null | sed -n 's/^ *X11 Layout: *//p' | head -n1)"
  l="${l//[[:space:]]/}"
  if [ -z "$l" ] || [ "$l" = "n/a" ]; then l="us"; fi
  printf '%s\n' "$l"
}

install_oozelogin() {
  local ok=false
  if ! $OPT_OOZELOGIN; then
    return 0
  fi
  if [ -d "$OOZELOGIN_SRC/.git" ]; then
    ui_task "Actualizando el repositorio de OozeLogin"
    git -C "$OOZELOGIN_SRC" pull --ff-only || ui_warn "No se pudo actualizar; se usa la copia local."
  else
    ui_task "Descargando OozeLogin desde $OOZELOGIN_REPO"
    mkdir -p "$(dirname "$OOZELOGIN_SRC")"
    rm -rf "$OOZELOGIN_SRC"
    if ! git clone --depth 1 "$OOZELOGIN_REPO" "$OOZELOGIN_SRC"; then
      ui_warn "No se pudo descargar OozeLogin (¿hay conexión?)."
      FAILED+=("oozelogin (descarga)")
      return 0
    fi
  fi
  if [ ! -f "$OOZELOGIN_SRC/install.sh" ]; then
    ui_warn "El repositorio de OozeLogin no trae install.sh."
    FAILED+=("oozelogin (sin install.sh)")
    return 0
  fi

  ui_task "Instalando OozeLogin y activando greetd (teclado: $OOZELOGIN_LAYOUTS)"
  if bash "$OOZELOGIN_SRC/install.sh" --compositor hyprland --layouts "$OOZELOGIN_LAYOUTS" --sync --enable; then
    ok=true
  fi

  if $ok; then
    OOZELOGIN_OK=true
    ui_ok "OozeLogin instalado; greetd quedó activado para el próximo arranque"
  else
    ui_warn "OozeLogin no se instaló. Reintenta con:  bash $OOZELOGIN_SRC/install.sh --compositor hyprland --layouts $OOZELOGIN_LAYOUTS --sync --enable"
    FAILED+=("oozelogin (instalación)")
  fi
  return 0
}

# ── CachyOS ──
is_cachyos() {
  [ -r /etc/os-release ] && (. /etc/os-release && [ "${ID:-}" = "cachyos" ])
}

# ── Modo prueba ──
show_plan() {
  local item target found=false
  ui_phase "Plan" "PLAN"
  ui_intro "Esto es lo que haría el instalador. No se aplicó nada."
  echo
  if $IS_ARCH; then
    if [ -z "$AUR_HELPER" ] && $OPT_PARU; then ui_task "Instalar el ayudante del AUR: paru"; fi
    if $OPT_UPDATE; then ui_task "Actualizar el sistema (sudo pacman -Syu)"; fi
    ui_task "Instalar los paquetes base (solo los que falten)"
    if [ "$TERM_CHOICE" != "$TERM_SKIP" ]; then ui_task "Instalar la terminal: $TERM_CHOICE"; fi
    if $OPT_SERVICES; then ui_task "Activar NetworkManager, Bluetooth y power-profiles-daemon"; fi
    if $OPT_WAYBAR; then ui_task "Instalar Waybar"; fi
    if $INSTALL_LEGACY; then ui_task "Instalar swaync, swayosd y wlogout"; fi
    if $OPT_EXTRAS; then ui_task "Instalar el paquete de extras"; fi
    if $OPT_SUWAYOMI; then ui_task "Instalar Suwayomi y crear su servicio de usuario"; fi
    if $HAS_NVIDIA; then ui_task "Activar las variables de Nvidia en env.lua (con respaldo)"; fi
  else
    ui_task "No se instalan paquetes; la lista de dependencias queda en $NIXOS_MD"
  fi
  ui_task "Descomprimir OozeShell.zip en $QS_DIR (el actual se respalda en $BACKUP_DIR)"
  if $OPT_NATIVE; then ui_task "Compilar el núcleo nativo de animaciones"; fi
  ui_task "Enlazar las configuraciones de $DOTFILES/.config en ~/.config"
  if $OPT_OOZEWALLS; then ui_task "Descomprimir y compilar OozeWalls en $OOZEWALLS_SRC"; fi
  if $OPT_OOZELOGIN; then ui_task "Descargar OozeLogin en $OOZELOGIN_SRC, instalarlo y activar greetd"; fi
  if $OPT_CACHYEAC; then ui_task "Enlazar el asistente cachyeac y el comando play-fortnite (zsh)"; fi
  echo
  ui_task "Configuraciones de ~/.config que ya existen y NO son enlaces a los dotfiles:"
  while IFS= read -r item; do
    target="$HOME/.config/$item"
    if [ -e "$target" ] || [ -L "$target" ]; then
      if [ -L "$target" ] && [ "$(readlink "$target")" = "$DOTFILES/.config/$item" ]; then continue; fi
      found=true
      ui_more "$target  ->  política elegida: $CONFLICT_CHOICE"
    fi
  done < <(sed -n '/^config_items=(/,/^)/p' "$0" | grep -o '"[^"]*"' | tr -d '"')
  if ! $found; then ui_more "Ninguna: no habría conflictos."; fi
  echo
  ui_info "Para instalar de verdad, ejecuta el instalador sin --dry-run."
}

# ── Argumentos ──
for arg in "$@"; do
  case "$arg" in
    -y|--yes) ASSUME_YES=true ;;
    -n|--dry-run) DRY_RUN=true ;;
    -h|--help)
      printf 'Uso: %s [-y|--yes] [-n|--dry-run]\n' "$0"
      printf '  -y, --yes       acepta la respuesta sugerida en todas las preguntas (sin preguntar)\n'
      printf '  -n, --dry-run   modo prueba: hace las preguntas y muestra el plan, sin cambiar nada\n'
      exit 0
      ;;
    *)
      printf 'Opción desconocida: %s\n' "$arg" >&2
      exit 1
      ;;
  esac
done

# ── Bienvenida y comprobaciones ──
ui_hero "OOZEDOTS" "Instalador interactivo · Hyprland + OozeShell"
if $DRY_RUN; then ui_warn "MODO PRUEBA: se harán las preguntas, pero no se cambiará nada."; fi

if [ "$(id -u)" -eq 0 ]; then
  ui_err "No ejecutes este instalador como root (makepkg se niega y los enlaces"
  ui_more "terminarían en /root). Úsalo con tu usuario normal; sudo se pide solo"
  ui_more "donde hace falta."
  exit 1
fi

if [ ! -d "$DOTFILES" ]; then
  ui_err "No se encontró la carpeta de los dotfiles: $DOTFILES"
  exit 1
fi
ui_ok "Carpeta de dotfiles encontrada: $DOTFILES"

if [ ! -f "$ZIP_FILE" ]; then
  ui_err "No se encontró $ZIP_FILE"
  ui_more "Ponlo ahí y vuelve a ejecutar el instalador."
  exit 1
fi
ui_ok "Encontrado $(basename "$ZIP_FILE")"

if [ -f "$OOZEWALLS_ZIP" ]; then
  ui_ok "Encontrado $(basename "$OOZEWALLS_ZIP")"
else
  ui_info "No hay OozeWalls.zip: la opción del motor de fondos no aparecerá."
fi

if [ -L "$HOME/.config/hypr" ] && [ "$(readlink "$HOME/.config/hypr")" = "$DOTFILES/.config/hypr" ]; then
  IS_UPDATE=true
  ui_info "Ya hay una instalación: se ejecuta en modo actualización."
  ui_more "Para actualizar normalmente usa:  bash ~/dotfiles/update-oozedots.sh"
fi

# ── Menú principal ──
if ! $ASSUME_YES && $UI_TTY; then
  while true; do
    ask_choice MENU_CHOICE "¿Qué quieres hacer?" 1 \
      "Muévete con las flechas y pulsa Enter." \
      -- "Instalación rápida (recomendada)" "Instalación personalizada" "Ver qué incluye el instalador" "Salir"
    case "$MENU_CHOICE" in
      "Instalación rápida"*) QUICK=true; break ;;
      "Instalación personalizada"*) break ;;
      "Ver qué incluye"*) show_about ;;
      *) ui_info "Cancelado. No se cambió nada."; exit 0 ;;
    esac
  done
fi

# ── Cuestionario ──
ui_phase "Cuestionario" "CUESTIONARIO"
ui_intro \
  "No se cambia nada hasta que confirmes el resumen final." \
  "Pulsa Enter para aceptar la opción marcada."
if $ASSUME_YES; then
  ui_info "Modo sin preguntas: cada pregunta recibe su respuesta sugerida."
elif $QUICK; then
  ui_info "Modo rápido: se usan las respuestas sugeridas; las verás en el resumen."
fi

if [ -f /etc/arch-release ] && command -v pacman >/dev/null 2>&1; then
  ARCH_DETECTED=true
fi

if $ARCH_DETECTED; then
  ARCH_DEFAULT="y"
  ARCH_NOTE="Detectado: Arch Linux."
else
  ARCH_DEFAULT="n"
  ARCH_NOTE="Detectado: esto no parece Arch Linux."
fi

if ask_yes_no "¿Estás instalando en Arch Linux?" "$ARCH_DEFAULT" \
  "$ARCH_NOTE" \
  "Sí: los paquetes se instalan solos con pacman y el AUR." \
  "No (NixOS u otra distro): solo se enlazan las configuraciones y la lista de" \
  "dependencias se guarda en $NIXOS_MD."; then
  IS_ARCH=true
  if ! $ARCH_DETECTED; then
    ui_warn "No hay /etc/arch-release o falta pacman."
    ask_yes_no "¿Continuar con el camino de Arch de todos modos?" n \
      "Fallará en la primera llamada a pacman si esto no es Arch." || exit 1
  fi
fi

if $IS_ARCH; then WIZ_TOTAL=5; else WIZ_TOTAL=4; fi

ui_wizard_section "Sistema"
if $IS_ARCH; then
  for h in paru yay; do
    if command -v "$h" >/dev/null 2>&1; then AUR_HELPER="$h"; break; fi
  done
  if [ -n "$AUR_HELPER" ]; then
    ui_ok "Ayudante del AUR encontrado: $AUR_HELPER"
  elif ask_yes_no "¿Instalar el ayudante del AUR 'paru'?" y \
    "No se encontró ningún ayudante del AUR (paru/yay)." \
    "Algunos paquetes (matugen, mpvpaper, awww...) pueden estar solo en el AUR." \
    "Si dices que no, esos paquetes se omiten y se listan al final."; then
    OPT_PARU=true
  fi
  if ask_yes_no "¿Actualizar todo el sistema primero (sudo pacman -Syu)?" y \
    "Recomendado: instalar paquetes no refresca la base de datos, así que un" \
    "sistema viejo puede fallar por archivos que ya no existen. Omítelo solo si" \
    "ya actualizaste hoy."; then
    OPT_UPDATE=true
  fi
else
  if command -v unzip >/dev/null 2>&1; then
    ui_ok "unzip encontrado: nada que preguntar en esta sección."
  elif ! command -v nix-shell >/dev/null 2>&1; then
    ui_err "Falta 'unzip' y tampoco hay 'nix-shell'."
    ui_more "Instala 'unzip' con tu gestor de paquetes y vuelve a ejecutar el instalador."
    exit 1
  elif ask_yes_no "¿Abrir un nix-shell temporal solo para conseguir unzip?" y \
    "'unzip' no está instalado. El shell es temporal y no instala nada permanente." \
    "Si dices que no, el instalador se detiene: descomprime OozeShell.zip a mano en $QS_DIR."; then
    ui_ok "Se usará un nix-shell temporal para descomprimir los zips."
  else
    ui_err "Sin unzip el instalador no puede continuar."
    exit 1
  fi
fi

ui_wizard_section "Escritorio"
if $IS_ARCH; then
  ask_choice TERM_CHOICE "¿Qué terminal instalo?" 1 \
    "Los dotfiles traen configuración para cada una; puedes instalar más después." \
    -- foot kitty alacritty wezterm ghostty "$TERM_SKIP"
  if ask_yes_no "¿Activar NetworkManager, Bluetooth y power-profiles-daemon?" y \
    "Los paneles de red, Bluetooth y energía de OozeShell dependen de estos servicios." \
    "Di que no si usas iwd u otra pila de red."; then
    OPT_SERVICES=true
  fi
  if ask_yes_no "¿Instalar Waybar?" n \
    "Barra opcional que puedes elegir en OozeShell (Ajustes -> Barra)." \
    "Omitirla no cambia nada: la barra propia de OozeShell sigue funcionando."; then
    OPT_WAYBAR=true
  fi
  if ask_yes_no "¿Instalar y activar OozeLogin (pantalla de inicio de sesión)?" n \
    "Greeter para greetd hecho con Quickshell; se descarga de $OOZELOGIN_REPO." \
    "Reemplaza a tu gestor de sesión actual (SDDM, GDM...) en el próximo arranque." \
    "Tu config de greetd se respalda y puedes probarlo antes con oozelogin-preview."; then
    OPT_OOZELOGIN=true
    OOZELOGIN_LAYOUTS="$(detect_layouts)"
    ui_info "Teclado de la pantalla de inicio: $OOZELOGIN_LAYOUTS (cámbialo luego en /etc/oozelogin/oozelogin.conf)"
  fi
  LEGACY_TITLE="¿Instalar también swaync, swayosd y wlogout?"
else
  LEGACY_TITLE="¿Enlazar también las configuraciones de swaync y swayosd?"
fi
if ask_yes_no "$LEGACY_TITLE" n \
  "OozeShell ya reemplaza las notificaciones, el OSD de volumen/brillo y la pantalla de cierre." \
  "Di que sí solo si quieres usarlos por separado."; then
  INSTALL_LEGACY=true
fi

if $IS_ARCH; then
  ui_wizard_section "Extras y hardware"
  if ask_yes_no "¿Instalar el paquete de extras?" n \
    "Desarrollo (neovim, lazygit, vscodium...), juegos (lutris, wine, gamemode...)" \
    "y utilidades (yazi, dolphin...). Es una descarga grande." \
    "greetd y rtkit se instalan pero no se configuran."; then
    OPT_EXTRAS=true
  fi
  if ask_yes_no "¿Instalar el servidor de manga Suwayomi?" n \
    "Paquete del AUR, controlado desde OozeShell (Ajustes -> Servicios)." \
    "Si dices que no, los pasos manuales se guardan en SuwayomiSetup.md."; then
    OPT_SUWAYOMI=true
    if ask_yes_no "¿Iniciar Tachidesk justo después de instalarlo?" n \
      "Nunca se activa al arrancar; contrólalo desde OozeShell o con 'tachidesk start'."; then
      OPT_SUWAYOMI_START=true
    fi
  fi
  if grep -qs '0x10de' /sys/class/drm/card*/device/vendor 2>/dev/null; then
    NV_DEFAULT="y"
    NV_NOTE="Se detectó una GPU Nvidia."
  else
    NV_DEFAULT="n"
    NV_NOTE="No se detectó ninguna GPU Nvidia."
  fi
  if ask_yes_no "¿Activar las variables de Nvidia en el env.lua de Hyprland?" "$NV_DEFAULT" \
    "$NV_NOTE" \
    "En portátiles con gráficos híbridos, di que sí solo si Nvidia dibuja tu escritorio."; then
    HAS_NVIDIA=true
  fi
  if [ -f "$DOTFILES/cachyos-eac.zsh" ] && [ -f "$DOTFILES/cachyeac.sh" ] && is_cachyos; then
    if ask_yes_no "¿Enlazar el asistente de Easy Anti-Cheat y el comando play-fortnite?" n \
      "Detectado: CachyOS. Enlaza 'cachyeac' (guía los pasos de EAC y retoma tras cada reinicio)" \
      "y el comando 'play-fortnite' de zsh, que reinicia a la entrada EAC y abre el launcher." \
      "No toca tu arranque: eso lo haces tú después ejecutando 'cachyeac'."; then
      OPT_CACHYEAC=true
    fi
  fi
fi

ui_wizard_section "Compilaciones opcionales"
if $IS_ARCH || command -v nix-shell >/dev/null 2>&1 || command -v cmake >/dev/null 2>&1; then
  if ask_yes_no "¿Compilar el núcleo nativo de animaciones?" n \
    "Un pequeño módulo en C++ (cerca de 1 minuto; en Arch también instala cmake)." \
    "OozeShell funciona sin él en QML puro; con él, las animaciones se calculan de forma nativa."; then
    OPT_NATIVE=true
  fi
else
  ui_info "Núcleo nativo no disponible (no hay nix-shell ni cmake)."
fi
if [ -f "$OOZEWALLS_ZIP" ]; then
  if ask_yes_no "¿Compilar el motor de fondos OozeWalls?" n \
    "Escrito en Rust; tarda unos minutos. Luego lo eliges en Ajustes -> Wallpapers." \
    "En Arch se instalan Rust y las librerías necesarias (sin Nix)." \
    "En NixOS se usa un nix-shell temporal."; then
    OPT_OOZEWALLS=true
  fi
else
  ui_info "No hay OozeWalls.zip en $DOTFILES: se omite esa pregunta."
fi

ui_wizard_section "Archivos existentes"
ask_choice CONFLICT_CHOICE "¿Qué hago si ya existe una configuración en ~/.config?" 1 \
  "Aplica a archivos o carpetas reales, no a enlaces simbólicos." \
  "Los respaldos se guardan junto al original como nombre.bak-<fecha>." \
  -- "Preguntarme cada vez" "Respaldar y reemplazar todo" "Conservar mis archivos y omitir esos enlaces"
case "$CONFLICT_CHOICE" in
  "Respaldar"*) CONFLICT_POLICY="backup" ;;
  "Conservar"*) CONFLICT_POLICY="skip" ;;
  *) CONFLICT_POLICY="ask" ;;
esac
QUICK=false

# ── Resumen ──
ui_phase "Resumen" "RESUMEN"
if $IS_ARCH; then
  ui_row "Sistema" "Arch Linux"
  if [ -z "$AUR_HELPER" ]; then ui_row "Instalar paru" "$(ui_yn "$OPT_PARU")"; fi
  ui_row "Actualizar todo el sistema" "$(ui_yn "$OPT_UPDATE")"
  ui_row "Terminal" "$TERM_CHOICE"
  ui_row "Activar servicios del sistema" "$(ui_yn "$OPT_SERVICES")"
  ui_row "Waybar" "$(ui_yn "$OPT_WAYBAR")"
  ui_row "OozeLogin (pantalla de inicio)" "$(ui_yn "$OPT_OOZELOGIN")"
  if is_cachyos; then ui_row "Easy Anti-Cheat (play-fortnite)" "$(ui_yn "$OPT_CACHYEAC")"; fi
  ui_row "swaync, swayosd, wlogout" "$(ui_yn "$INSTALL_LEGACY")"
  ui_row "Paquete de extras" "$(ui_yn "$OPT_EXTRAS")"
  ui_row "Servidor Suwayomi" "$(ui_yn "$OPT_SUWAYOMI")"
  ui_row "Variables de Nvidia" "$(ui_yn "$HAS_NVIDIA")"
else
  ui_row "Sistema" "NixOS / otra"
  ui_row "Configs de swaync y swayosd" "$(ui_yn "$INSTALL_LEGACY")"
fi
ui_row "Núcleo nativo de animaciones" "$(ui_yn "$OPT_NATIVE")"
ui_row "Motor de fondos OozeWalls" "$(ui_yn "$OPT_OOZEWALLS")"
ui_row "Archivos existentes" "$CONFLICT_CHOICE"

if $DRY_RUN; then
  show_plan
  exit 0
fi

if ! ask_yes_no "¿Empezar la instalación?" y "Hasta ahora no se ha cambiado nada."; then
  ui_info "Cancelado. No se cambió nada."
  exit 0
fi

if $IS_ARCH; then UI_TOTAL=7; else UI_TOTAL=4; fi
if $OPT_OOZEWALLS; then UI_TOTAL=$((UI_TOTAL + 1)); fi
if $OPT_OOZELOGIN; then UI_TOTAL=$((UI_TOTAL + 1)); fi

# ── Rama de Arch ──
if $IS_ARCH; then
  ui_phase "Instalando" "INSTALANDO"
  sudo_keepalive_start

  ui_step "Preparando el sistema"
  if [ -z "$AUR_HELPER" ] && $OPT_PARU; then
    sudo pacman -S --needed --noconfirm base-devel git
    PARU_TMP="$(mktemp -d)"
    git clone https://aur.archlinux.org/paru-bin.git "$PARU_TMP/paru-bin"
    (cd "$PARU_TMP/paru-bin" && makepkg -si --noconfirm)
    rm -rf "$PARU_TMP"
    AUR_HELPER="paru"
  fi
  if [ -z "$AUR_HELPER" ]; then
    ui_warn "Sin ayudante del AUR: los paquetes solo del AUR se reportarán al final."
  fi
  ui_ok "Ayudante del AUR: ${AUR_HELPER:-ninguno}"

  if $OPT_UPDATE; then
    ui_task "Actualizando el sistema"
    sudo pacman -Syu --noconfirm
  fi
  echo

  # ── Ayudantes de paquetes ──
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
      else
        if ! "$AUR_HELPER" -S --needed "${aur[@]}"; then
          ui_warn "Falló el lote; reintentando uno por uno..."
          for p in "${aur[@]}"; do
            "$AUR_HELPER" -S --needed "$p" || FAILED+=("$p")
          done
        fi
      fi
    fi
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

  install_first() {
    local p
    for p in "$@"; do
      if pkg_installed "$p"; then return 0; fi
    done
    for p in "$@"; do
      if pacman -Si "$p" >/dev/null 2>&1; then
        if sudo pacman -S --needed --noconfirm "$p"; then return 0; fi
      elif [ -n "$AUR_HELPER" ] && "$AUR_HELPER" -Si "$p" >/dev/null 2>&1; then
        if "$AUR_HELPER" -S --needed "$p"; then return 0; fi
      fi
    done
    FAILED+=("$* (no se pudo instalar ninguna variante)")
  }

  # ── Ayudantes de Suwayomi ──
  SUWAYOMI_MD="$DOTFILES/SuwayomiSetup.md"
  TACHIDESK_CTL_SYS="/usr/local/bin/tachidesk"
  TACHIDESK_CTL_USER="$HOME/.local/bin/tachidesk"
  TACHIDESK_UNIT="$HOME/.config/systemd/user/tachidesk.service"

  find_suwayomi_bin() {
    local b f pkg
    for b in tachidesk-server suwayomi-server; do
      if command -v "$b" >/dev/null 2>&1; then command -v "$b"; return 0; fi
    done
    for pkg in suwayomi-server-bin suwayomi-server-preview-bin tachidesk; do
      pacman -Qq "$pkg" >/dev/null 2>&1 || continue
      f="$(pacman -Ql "$pkg" 2>/dev/null | awk '{print $2}' \
            | grep -E '^/usr/bin/[^/]+$' | grep -Ei 'suwayomi|tachidesk' | head -n1 || true)"
      if [ -n "$f" ]; then echo "$f"; return 0; fi
    done
    return 1
  }

  tachidesk_ctl_body() {
    cat << 'EOF'
#!/usr/bin/env bash
case "$1" in
  start|stop|restart|enable|disable) systemctl --user "$1" tachidesk.service ;;
  status) systemctl --user status tachidesk.service --no-pager ;;
  *) echo "Uso: tachidesk {start|stop|restart|status|enable|disable}"; exit 1 ;;
esac
EOF
  }

  tachidesk_unit_body() {
    cat << EOF
[Unit]
Description=Tachidesk Server
After=network-online.target
Wants=network-online.target

[Service]
ExecStart=$1
WorkingDirectory=%h/.local/share/Tachidesk
Environment=HOME=%h
Restart=on-failure
RestartSec=5
TimeoutStopSec=15
KillSignal=SIGTERM

[Install]
WantedBy=default.target
EOF
  }

  write_suwayomi_md() {
    {
      cat << 'MDEOF'
# Servidor Suwayomi en Arch (instalación manual)

El instalador omitió Suwayomi. Estos son los pasos para instalarlo más tarde y
controlarlo como un servicio, con el mismo comando `tachidesk` que se usa en NixOS.
OozeShell (Ajustes -> Servicios) usa ese comando, así que cuando esté en su sitio
podrás iniciar y detener el servidor desde el shell.

## 1. Instalar el paquete (AUR)

```bash
paru -S suwayomi-server-bin      # o: yay -S suwayomi-server-bin
```

Necesita Java 21 o superior (`sudo pacman -S jre21-openjdk` si no tienes ninguno).

## 2. Averiguar el nombre del ejecutable

```bash
pacman -Ql suwayomi-server-bin | grep 'bin/'
```

Probablemente sea `/usr/bin/tachidesk-server` o `/usr/bin/suwayomi-server`.
Usa esa ruta como `ExecStart` en el paso 4.

## 3. Crear los directorios

```bash
mkdir -p ~/.local/share/Tachidesk/extensions ~/.local/share/Tachidesk/backups
mkdir -p ~/Manga/Downloads ~/.config/systemd/user
```

## 4. Crear el servicio de usuario

Archivo: `~/.config/systemd/user/tachidesk.service`

```ini
[Unit]
Description=Tachidesk Server
After=network-online.target
Wants=network-online.target

[Service]
ExecStart=/usr/bin/tachidesk-server
WorkingDirectory=%h/.local/share/Tachidesk
Environment=HOME=%h
Restart=on-failure
RestartSec=5
TimeoutStopSec=15
KillSignal=SIGTERM

[Install]
WantedBy=default.target
```

## 5. Crear el comando de control `tachidesk`

Ponlo en `/usr/local/bin` (NO solo en `~/.local/bin`): OozeShell ejecuta el
comando con su propio PATH, y una sesión de Hyprland normalmente no incluye
`~/.local/bin`.

Archivo: `/usr/local/bin/tachidesk`

```bash
MDEOF
      tachidesk_ctl_body
      cat << 'MDEOF'
```

```bash
sudo install -Dm755 tachidesk /usr/local/bin/tachidesk   # desde el archivo anterior
systemctl --user daemon-reload
```

## 6. Usarlo

Desde OozeShell: Ajustes -> Servicios, o desde una terminal:

```bash
tachidesk start
tachidesk status
tachidesk stop
```

El servicio no se activa al arrancar el sistema. Ejecuta `tachidesk enable` si lo quieres así.
Si Suwayomi ya está corriendo a mano, páralo antes con
`pkill -TERM -f -i suwayomi`, o el puerto (4567) estará ocupado.
MDEOF
    } > "$SUWAYOMI_MD"
    ui_ok "Pasos guardados en: $SUWAYOMI_MD"
  }

  install_tachidesk_ctl() {
    local tmp
    tmp="$(mktemp)"
    tachidesk_ctl_body > "$tmp"
    chmod +x "$tmp"

    if [ -e "$TACHIDESK_CTL_SYS" ] && ! cmp -s "$tmp" "$TACHIDESK_CTL_SYS"; then
      sudo cp -f "$TACHIDESK_CTL_SYS" "${TACHIDESK_CTL_SYS}.bak-${STAMP}" || true
    fi

    if sudo install -Dm755 "$tmp" "$TACHIDESK_CTL_SYS"; then
      ui_ok "Comando de control: $TACHIDESK_CTL_SYS  (tachidesk start|stop|restart|status|enable|disable)"
      if [ -f "$TACHIDESK_CTL_USER" ] && [ ! -L "$TACHIDESK_CTL_USER" ]; then
        mv -f "$TACHIDESK_CTL_USER" "${TACHIDESK_CTL_USER}.bak-${STAMP}"
        ui_info "Copia antigua movida a ${TACHIDESK_CTL_USER}.bak-${STAMP}"
      fi
    else
      ui_warn "No se pudo escribir en $TACHIDESK_CTL_SYS (falló sudo); se usa ~/.local/bin."
      mkdir -p "$(dirname "$TACHIDESK_CTL_USER")"
      if [ -e "$TACHIDESK_CTL_USER" ]; then cp -f "$TACHIDESK_CTL_USER" "${TACHIDESK_CTL_USER}.bak-${STAMP}"; fi
      install -m755 "$tmp" "$TACHIDESK_CTL_USER"
      ui_ok "Comando de control: $TACHIDESK_CTL_USER"
      ui_warn "OozeShell solo lo encuentra si ~/.local/bin está en el PATH de tu sesión de Hyprland."
      ui_more "Si no, la página de Servicios no podrá controlar el servidor."
    fi
    rm -f "$tmp"
  }

  setup_suwayomi() {
    local bin

    if ! bin="$(find_suwayomi_bin)"; then
      ui_warn "No se encontró el ejecutable de Suwayomi; se omite la configuración del servicio."
      write_suwayomi_md
      return 0
    fi
    ui_ok "Ejecutable de Suwayomi: $bin"

    mkdir -p "$HOME/.local/share/Tachidesk/extensions" "$HOME/.local/share/Tachidesk/backups" \
             "$HOME/Manga/Downloads" "$HOME/.config/systemd/user"

    if [ -e "$TACHIDESK_UNIT" ]; then cp -f "$TACHIDESK_UNIT" "${TACHIDESK_UNIT}.bak-${STAMP}"; fi
    tachidesk_unit_body "$bin" > "$TACHIDESK_UNIT"
    ui_ok "Servicio de usuario: $TACHIDESK_UNIT"

    install_tachidesk_ctl

    if systemctl --user daemon-reload 2>/dev/null; then
      if systemctl --user cat tachidesk.service >/dev/null 2>&1; then
        ui_ok "systemd ve tachidesk.service"
        SUWAYOMI_OK=true
      else
        ui_warn "systemd no cargó tachidesk.service; revisa: systemctl --user cat tachidesk.service"
      fi
    else
      ui_warn "No se pudo recargar systemd de usuario; ejecuta 'systemctl --user daemon-reload' al iniciar sesión."
      SUWAYOMI_OK=true
    fi

    if ! systemctl --user is-active --quiet tachidesk.service 2>/dev/null \
       && pgrep -f -i 'java.*(suwayomi|tachidesk)' >/dev/null 2>&1; then
      ui_warn "Ya hay un proceso de Suwayomi en marcha (¿iniciado a mano?)."
      ui_more "Páralo antes de usar el servicio o el puerto estará ocupado:"
      ui_more "  pkill -TERM -f -i suwayomi"
    fi

    ui_info "No se inicia ni se activa al arrancar (igual que en NixOS)."
    ui_more "Contrólalo desde OozeShell (Ajustes -> Servicios) o con: tachidesk start"
    if $OPT_SUWAYOMI_START; then
      tachidesk start || ui_warn "'tachidesk start' falló; mira: tachidesk status"
      sleep 2
      tachidesk status 2>&1 | sed -n '1,6p' || true
    fi
  }

  # ── Paquetes base ──
  ui_step "Instalando paquetes base"
  BASE=(
    base-devel git curl unzip zip zsh jq python
    hyprland hyprpaper hypridle hyprlock
    hyprpolkitagent hyprshot hyprsunset hyprshutdown hyprsysteminfo
    xdg-desktop-portal xdg-desktop-portal-hyprland xdg-desktop-portal-gtk
    qt6-base qt6-declarative qt6-svg qt6-shadertools qt6ct
    pipewire pipewire-pulse wireplumber
    brightnessctl power-profiles-daemon upower
    networkmanager network-manager-applet
    playerctl bluez bluez-utils blueman
    mpv mpvpaper ffmpeg socat xdg-utils xdg-user-dirs libpulse
    libnotify imagemagick wtype wev grim slurp wf-recorder cava pavucontrol fastfetch
    qpwgraph rofi tmux
    matugen
    ttf-jetbrains-mono-nerd ttf-nerd-fonts-symbols-mono noto-fonts-emoji
    ttf-silkscreen ttf-dotgothic16 ttf-vt323
  )

  ui_task "Instalando dependencias base"
  install_pkgs "${BASE[@]}"
  if command -v xdg-user-dirs-update >/dev/null 2>&1; then
    xdg-user-dirs-update >/dev/null 2>&1 || true
  fi
  fc-cache -f >/dev/null 2>&1 || true
  ui_task "Instalando quickshell y awww (versión estable o -git, la que haya)"
  install_first quickshell quickshell-git
  install_first awww awww-git
  check_hyprland
  echo

  # ── Portapapeles ──
  ui_task "Instalando herramientas del portapapeles (wl-clipboard + cliphist)"
  if command -v wl-copy >/dev/null 2>&1 && command -v wl-paste >/dev/null 2>&1; then
    ui_ok "wl-copy / wl-paste ya están disponibles"
  else
    install_first wl-clipboard wl-clipboard-rs
  fi
  if command -v cliphist >/dev/null 2>&1; then
    ui_ok "cliphist ya está disponible"
  else
    install_first cliphist cliphist-git
  fi
  for c in wl-copy wl-paste cliphist; do
    if ! command -v "$c" >/dev/null 2>&1; then
      ui_warn "Sigue faltando '$c': el panel del historial del portapapeles mostrará el aviso de dependencias."
      FAILED+=("portapapeles: $c")
    fi
  done
  echo

  # ── Terminal y servicios ──
  ui_step "Terminal y servicios del sistema"
  if [ "$TERM_CHOICE" != "$TERM_SKIP" ]; then
    install_pkgs "$TERM_CHOICE"
  fi
  echo

  if $OPT_SERVICES; then
    for svc in NetworkManager bluetooth power-profiles-daemon; do
      sudo systemctl enable --now "$svc" || FAILED+=("servicio:$svc")
    done
  fi
  echo

  ui_info "Buscador de paquetes (SUPER+U): OozeShell detecta Arch por su cuenta y busca con"
  ui_more "paru/yay/pacman + AUR. En Arch no se instala ninguna herramienta ni paquete de Nix."
  ui_more "El atajo conserva el nombre IPC 'nixsearch' en todos los sistemas."
  echo

  # ── Paquetes opcionales ──
  ui_step "Paquetes opcionales"
  if $OPT_WAYBAR; then
    install_pkgs waybar
  fi
  if $INSTALL_LEGACY; then
    install_pkgs swaync swayosd wlogout
  fi
  if $OPT_EXTRAS; then
    EXTRAS=(
      greetd greetd-tuigreet udisks2 rtkit flatpak yazi neovim starship
      fd ripgrep dolphin nomacs gamemode lutris mangohud wine
      github-cli jdk21-openjdk lazygit python-pip tree
      qt6-quick3d wget vim uv ruff
      bibata-cursor-theme prismlauncher protonplus protontricks
      goverlay vscodium-bin pw-viz
    )
    install_pkgs "${EXTRAS[@]}"
    if $OPT_OOZELOGIN; then
      ui_info "rtkit se instaló pero NO se configuró; greetd lo configura OozeLogin."
    else
      ui_info "greetd y rtkit se instalaron pero NO se configuraron ni activaron; hazlo a mano si los quieres."
    fi
  fi

  echo
  if $OPT_SUWAYOMI; then
    install_first jre21-openjdk jdk21-openjdk jdk-openjdk jre-openjdk
    install_pkgs suwayomi-server-bin
    setup_suwayomi
  else
    ui_info "Se omite Suwayomi. Guardando los pasos manuales para más tarde..."
    write_suwayomi_md
  fi

  echo
  # ── Descompresión de OozeShell ──
  ui_step "Descomprimiendo OozeShell"
  extract_oozeshell "$ZIP_FILE" || exit 1

  # ── Fuentes ──
  FC_SRC="$(oozeshell_tools)/fonts/99-oozeshell-pixel.conf"
  if [ -f "$FC_SRC" ]; then
    mkdir -p "$HOME/.config/fontconfig/conf.d"
    cp -f "$FC_SRC" "$HOME/.config/fontconfig/conf.d/"
    fc-cache -f >/dev/null 2>&1 || true
    ui_ok "fontconfig instalado (iconos de respaldo)"
  fi

  # ── Núcleo nativo ──
  if [ -f "$(oozeshell_tools)/build-native.sh" ]; then
    echo
    if $OPT_NATIVE; then
      install_pkgs cmake pkgconf
      if command -v cmake >/dev/null 2>&1; then
        build_native
      else
        ui_warn "Falta cmake; se omite el núcleo nativo."
      fi
    fi
  fi

# ── Rama de NixOS y otras distros ──
else
  ui_phase "Instalando" "INSTALANDO"
  ui_info "Solo NixOS y Arch son totalmente compatibles. En otra distro, adapta la lista de $NIXOS_MD."

  ui_step "Descomprimiendo OozeShell"
  extract_oozeshell "$ZIP_FILE" || exit 1

  maybe_build_native_other

  ui_step "Lista de dependencias"
  if [ -f "$NIXOS_MD" ]; then
    ui_ok "La lista de dependencias ya está en los dotfiles: $NIXOS_MD"
  else
    ui_info "Escribiendo $NIXOS_MD con la lista de dependencias..."
    cat > "$NIXOS_MD" << 'EOF'
# Dependencias de OozeDots / OozeShell para NixOS

Esta lista es la misma que usa la rama de Arch del instalador. Está escrita como
«lo que necesitas tener disponible» y no como nombres exactos de atributos de
Nix, porque esos nombres cambian entre canales y overlays.

## Atajo: sáltate todo esto

Puedes usar directamente estos dos repositorios, que ya traen todo resuelto:

- Configuración del sistema lista para usar: https://github.com/shizukutakahashi55-del/nix-home
- Dotfiles de usuario listos para OozeShell: https://github.com/shizukutakahashi55-del/oozedots

## Cómo está ordenada esta lista

1. [Base](#1-base): lo mínimo para que el escritorio arranque.
2. [Terminal y fuentes](#2-terminal-y-fuentes)
3. [Opcionales](#3-opcionales): núcleo nativo, OozeWalls, NixSearch, Waybar y otros compositores.
4. [Herramientas que OozeShell reemplaza](#4-herramientas-que-oozeshell-reemplaza)
5. [Extras](#5-extras-desarrollo-juegos-y-utilidades)

---

## 1. Base

### Compositor

- Hyprland: `hyprland`, `hyprpolkitagent`, `hyprpaper`, `hyprshot`,
  `hyprsunset`, `hyprshutdown`, `hyprsysteminfo`, `hypridle`, `hyprlock`
- `awww` (el sucesor actual de `swww`)

### Shell

- Quickshell (`quickshell-git`): incluye el soporte de Qt Quick
- Qt6: QtQuick, QtQuick.Controls, QtQuick.Layouts, QtQuick.Shapes,
  QtQuick.Effects, QtQml y `qt6ct`
- `matugen` (genera la paleta a partir del fondo de pantalla)
- `python3` 3.11 o superior (`palette-apply.py` aplica las paletas fijas a las
  plantillas de matugen: terminales, Hyprland, Qt/KDE, etc.)

### Audio

- `wpctl`, `pw-dump`, `pw-link`, `pw-cli`, `pw-loopback` (PipeWire + WirePlumber)
- `pactl` (`libpulse`; la grabación de pantalla lo usa para elegir el dispositivo de audio)
- `pavucontrol`, `qpwgraph` (grafo de rutas de audio), `cava`
- `playerctl`

### Hardware, red y Bluetooth

- `brightnessctl`
- `powerprofilesctl` (`power-profiles-daemon`)
- `upower`
- `nmcli` (NetworkManager) y `networkmanagerapplet`
- `bluetoothd` (BlueZ) y Blueman

### Medios y capturas

- `mpvpaper` (+ `mpv`), `ffmpeg`, `socat`
- `grim`, `slurp`
- `wf-recorder` (grabación de pantalla)

### Utilidades

- `wl-copy` y `wl-paste` (`wl-clipboard`)
- `cliphist` (historial del portapapeles; también necesita `wl-clipboard`)
- `xdg-utils` (`xdg-open`)
- `xdg-user-dirs` (`xdg-user-dir`; localiza tus carpetas Imágenes y Vídeos)
- `jq`, `curl` (fondos en línea y descargas), `pgrep`
- `tmux` (sesiones del Launcher)
- `zsh` (los dotfiles enlazan un `.zshrc`)
- `rofi` (Launcher y PowerMenu alternativos)
- `fastfetch`
- `libnotify` (`notify-send`), `imagemagick`, `wtype`, `wev`

## 2. Terminal y fuentes

- Una terminal: `foot`, `kitty`, `alacritty`, `wezterm` o `ghostty`
- Nerd Fonts: «JetBrainsMono Nerd Font» y «Symbols Nerd Font Mono»
- Una fuente de emoji a color (Noto Color Emoji)

---

## 3. Opcionales

Nada de esto es obligatorio: OozeShell funciona sin ello.

### Pequeños extras

- GPU: `nvidia-smi` (NVIDIA) o los contadores sysfs de amdgpu, para las estadísticas
- Alarma de la lista de tareas: `pw-play` o `paplay` (PipeWire / libpulse)
- Descargas de fondos en línea más rápidas: `aria2` (si falta, se usa `curl`)
- Guardado más seguro de las claves de los agentes de IA: `libsecret`
  (`secret-tool`) y un llavero como `gnome-keyring` (si falta, se usa un
  archivo cifrado con `openssl`)

### Núcleo nativo de animación (C++)

OozeShell incluye un pequeño módulo en C++ (`OozeShell.Native`). Sin él todo
sigue funcionando en QML puro; con él, los cálculos de animación se hacen de forma nativa.

- Para compilarlo: `cmake` 3.21 o superior, un compilador C++17 y Qt6
  (`qtbase` + `qtdeclarative`, con los headers de desarrollo). En NixOS usa el
  shell incluido:

```bash
nix-shell ~/.config/quickshell/OozeShell/native/shell.nix \
  --run 'bash ~/.config/quickshell/OozeShell/Tools/build-native.sh'
```

- El Qt con el que compilas **debe ser el mismo** que usa tu `quickshell`; si no,
  Qt rechaza el plugin (detalles en `native/shell.nix`).
- Quickshell necesita saber dónde está el módulo. Se indica una sola vez en el
  entorno de la sesión de Hyprland (el instalador lo añade a `env.lua` cuando la
  compilación funciona):

```lua
hl.env("QML_IMPORT_PATH", os.getenv("HOME") .. "/.local/share/oozeshell/qml")
```

- Al arrancar, OozeShell escribe en el log `[theme] núcleo nativo: activo` (o el
  motivo por el que no está disponible).

### Motor OozeWalls

OozeWalls viaja como `OozeWalls.zip` en la raíz de los dotfiles. El instalador lo
extrae en `~/.local/share/oozewalls/src`, lo compila ahí y copia `oozewalls`,
`oozewalls-gui` y `oozewalls-live` a `~/.local/bin`. En NixOS compila dentro de
`nix-shell shell.nix` (el del propio OozeWalls, con mpv, GL y wayland).

- Compilación: `cargo` + `rustc` + `gcc` + `pkg-config`
- Ejecución: wayland, libxkbcommon, mesa/libglvnd (GL/EGL), fontconfig,
  freetype, libX11, libXcursor, libXrandr, libXi
- `xdg-desktop-portal` (+ un backend de FileChooser como
  `xdg-desktop-portal-gtk`) para el selector de carpetas de la app
- `mpvpaper` + `mpv` + `socat` para los fondos en vivo

SlideView (una imagen que se desplaza al cambiar de workspace) se activa en
Ajustes -> Wallpapers -> Ajuste de la imagen y exige el motor de imágenes
OozeWalls. Hyprland y niri se detectan solos; en MangoWM lo avisa OozeShell. Si
el OozeWalls instalado es anterior, OozeShell lo detecta y recorta la imagen
hasta que se actualice con `update-oozedots.sh`.

### NixSearch

- `nix-search` / `nix-search-cli` (la búsqueda se ejecuta desde el panel NixSearch de OozeShell)
- `nix` (`nix shell` / `nix profile install` desde NixSearch)

### Barra alternativa

- `waybar`: backend de barra que se elige en OozeShell (Ajustes → Barra). Su
  configuración siempre se enlaza; solo el paquete es opcional.

### Otros compositores

- `niri` o `mango` (`mmsg`): OozeShell los detecta por su cuenta.

---

## 4. Herramientas que OozeShell reemplaza

Ya no se necesitan para el uso normal (las notificaciones, el launcher y el
cierre de sesión están integrados en OozeShell), pero sus configuraciones se
quedan en los dotfiles por si quieres usarlas por separado:

- `swaync`
- `swayosd`
- `wlogout`

`rofi` **no** está en esta lista: es un backend de primera clase (Ajustes
avanzados → Launcher / PowerMenu) y su configuración siempre se instala.

## 5. Extras: desarrollo, juegos y utilidades

`greetd`, `udisks2`, `pw-viz`, `rtkit`, `flatpak`, `zip`, `unzip`, `yazi`,
`neovim`, `starship`, `fd`, `ripgrep`, `dolphin`, `nomacs`, tema oscuro estilo
Adwaita, cursores Bibata-Modern-Classic, `gamemode`, `lutris`, `mangohud`,
`prismlauncher`, `protonplus`, `wine`, `protontricks`, `goverlay`, `curl`, `git`,
`gh`, `jdk21`, `lazygit`, `python3`, `python3Packages.pip`, `vscodium-fhs`,
`nixd`, `nixfmt-rfc-style`, `ruff`, `tree`, `qt6.qtquick3d`,
`qt6.qtdeclarative`, `uv`, `wget`, `vim`
EOF
    ui_ok "Listo: $NIXOS_MD"
  fi
fi

# ── Enlaces y permisos ──
ui_step "Enlazando la configuración"

mkdir -p "$HOME/.config" "$HOME/.local/bin"

ui_task "Creando enlaces en ~/.config"

config_items=(
  "alacritty"
  "cava"
  "dolphin"
  "fastfetch"
  "foot"
  "ghostty"
  "hypr"
  "kitty"
  "matugen"
  "nvim"
  "quickshell"
  "rofi"
  "wezterm"
  "yazi"
  "waybar"
  "starship.toml"
)

if $INSTALL_LEGACY; then
  config_items+=("swaync" "swayosd")
fi

for wm in niri mango umbriel; do
  if [ -e "$DOTFILES/.config/$wm" ]; then config_items+=("$wm"); fi
done

for item in "${config_items[@]}"; do
  create_symlink "$DOTFILES/.config/$item" "$HOME/.config/$item"
done

create_symlink "$DOTFILES/.config/VK-Th/themes" "$HOME/.config/vesktop/themes"

echo
ui_task "Creando enlaces en el home y en los binarios"

create_symlink "$DOTFILES/.zshrc" "$HOME/.zshrc"
create_symlink "$DOTFILES/random-fastfetch" "$HOME/.local/bin/random-fastfetch"
if $OPT_CACHYEAC; then
  chmod +x "$DOTFILES/cachyeac.sh"
  create_symlink "$DOTFILES/cachyos-eac.zsh" "$HOME/.config/zsh/cachyos-eac.zsh"
  create_symlink "$DOTFILES/cachyeac.sh" "$HOME/.local/bin/cachyeac"
fi
if ! $IS_ARCH; then
  create_symlink "$DOTFILES/nix-rofi" "$HOME/.local/bin/nix-rofi"
fi

echo
ui_task "Dando permisos de ejecución"

scripts=(
  "$(oozeshell_services)/OozeAudio/backend/audio.sh"
  "$(oozeshell_services)/PackageSearch/installed.sh"
  "$(oozeshell_tools)/build-native.sh"
  "$(oozeshell_tools)/live-optimize.sh"
  "$(oozeshell_tools)/online-wallpapers.sh"
  "$(oozeshell_tools)/ooze-launch.sh"
  "$(oozeshell_tools)/ooze-run.sh"
  "$(oozeshell_tools)/check.sh"
  "$(oozeshell_tools)/palette-apply.py"
  "$(oozeshell_tools)/oozeshell"
  "$QS_DIR/OozeShell/Modules/Keybinds/keybinds_tool.py"
  "$QS_DIR/OozeShell/Backends/python/ooze-daemon.py"
  "$DOTFILES/random-fastfetch"
  "$DOTFILES/.config/rofi/Launcher/launcher.sh"
  "$DOTFILES/.config/rofi/Powermenu/powermenu.sh"
  "$DOTFILES/.config/rofi/Bluetooth/bluetooth.sh"
  "$DOTFILES/.config/dolphin/apply.sh"
  "$DOTFILES/.config/waybar/waybar-launcher.sh"
  "$DOTFILES/.config/waybar/scripts/notify-state.sh"
  "$DOTFILES/.config/waybar/themes/waybar-theme-switcher.sh"
  "$DOTFILES/.config/matugen/scripts/reload-waybar.sh"
)

if ! $IS_ARCH; then
  scripts+=("$DOTFILES/nix-rofi")
fi

for script in "${scripts[@]}"; do
  if [ -f "$script" ]; then
    chmod +x "$script"
    ui_ok "Ejecutable: $script"
  else
    ui_err "No se encontró el script: $script"
  fi
done

if [ -d "$QS_DIR/OozeShell" ]; then
  find "$QS_DIR/OozeShell" -type f \( -name '*.sh' -o -name '*.py' \) \
    -not -path '*/native/*/build/*' ! -perm -u+x -exec chmod +x {} + 2>/dev/null || true
  ui_ok "Revisados el resto de *.sh / *.py dentro de OozeShell"
fi

# ── Atajos: migrar llamadas IPC antiguas ──
migrate_ipc_binds() {
  local f
  for f in \
    "$HOME/.config/hypr/modules/input/keybinds.lua" \
    "$HOME/.config/hypr/modules/startup/programs.lua" \
    "$HOME/.config/niri/modules/binds.kdl" \
    "$HOME/.config/mango/conf/keybinds.conf"; do
    [ -f "$f" ] || continue
    if grep -qE 'pacsearch|OozeShell-mango|OozeShell call apps|spawn "(qs|quickshell) ipc|,spawn,(qs|quickshell) ipc' "$f"; then
      cp -f "$f" "${f}.bak-${STAMP}"
      sed -i -E \
        -e 's/(call( --)? )pacsearch /\1nixsearch /' \
        -e 's#spawn "(qs|quickshell) ipc#spawn-sh "\1 ipc#' \
        -e 's#,spawn,(qs|quickshell) ipc#,spawn_shell,\1 ipc#' \
        -e 's#OozeShell-mango/shell\.qml#OozeShell/shell.qml#g' \
        -e 's#(qs|quickshell) ipc -p (/home/[^/ ]+|~|\$HOME)/\.config/quickshell/OozeShell call (--[[:space:]]+)?apps #quickshell ipc -p ~/.config/quickshell/OozeShell/shell.qml call -- apps #g' \
        "$f"
      ui_ok "Llamadas IPC actualizadas en $f (respaldo: ${f}.bak-${STAMP})"
    fi
  done
}
ui_step "Últimos ajustes"
migrate_ipc_binds
echo

OOZESHELL_TOOL="$(oozeshell_tools)/oozeshell"
if [ -f "$OOZESHELL_TOOL" ]; then
  chmod +x "$OOZESHELL_TOOL"
  create_symlink "$OOZESHELL_TOOL" "$HOME/.local/bin/oozeshell"
  case ":$PATH:" in
    *":$HOME/.local/bin:"*) ;;
    *) ui_warn "~/.local/bin no está en el PATH; agrégalo para usar 'oozeshell' desde una terminal." ;;
  esac
  echo
fi

# ── Entorno: env.lua ──
if $IS_ARCH; then
  ENVLUA="$HOME/.config/hypr/modules/system/env.lua"
  if [ -f "$ENVLUA" ]; then
    cp -f "$ENVLUA" "${ENVLUA}.bak-${STAMP}"
    sed -i -E 's/^--[[:space:]]*(hl\.env\("ELECTRON_OZONE_PLATFORM_HINT", "auto"\).*)$/\1/' "$ENVLUA"
    ui_ok "env.lua: ELECTRON_OZONE_PLATFORM_HINT activado"
    if $HAS_NVIDIA; then
      sed -i -E 's/^--[[:space:]]*(hl\.env\("LIBVA_DRIVER_NAME", "nvidia"\).*)$/\1/' "$ENVLUA"
      sed -i -E 's/^--[[:space:]]*(hl\.env\("__GLX_VENDOR_LIBRARY_NAME", "nvidia"\).*)$/\1/' "$ENVLUA"
      ui_ok "env.lua: variables de Nvidia activadas (LIBVA_DRIVER_NAME, __GLX_VENDOR_LIBRARY_NAME)"
    fi
    ui_more "Respaldo: ${ENVLUA}.bak-${STAMP}"
  else
    ui_err "No se encontró env.lua: $ENVLUA"
  fi
  echo
fi

if $NATIVE_OK; then
  ENVLUA="$HOME/.config/hypr/modules/system/env.lua"
  QML_LINE='hl.env("QML_IMPORT_PATH", os.getenv("HOME") .. "/.local/share/oozeshell/qml")'
  if [ -f "$ENVLUA" ]; then
    if grep -q 'QML_IMPORT_PATH' "$ENVLUA"; then
      ui_ok "env.lua ya define QML_IMPORT_PATH"
    else
      [ -f "${ENVLUA}.bak-${STAMP}" ] || cp -f "$ENVLUA" "${ENVLUA}.bak-${STAMP}"
      printf '\n-- OozeShell native core (added by install-oozedots.sh)\n%s\n' "$QML_LINE" >> "$ENVLUA"
      ui_ok "env.lua: QML_IMPORT_PATH agregado (cierra sesión y vuelve a entrar para aplicarlo)"
    fi
  else
    ui_warn "No se encontró env.lua: $ENVLUA"
    ui_more "Agrega esto al entorno de tu sesión de Hyprland a mano:"
    ui_more "  $QML_LINE"
  fi
  echo
fi

# ── Modo actualización: archivos generados ──
if $IS_UPDATE && git -C "$DOTFILES" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  AUTOGEN_REL=".config/hypr/modules/appearance/autogen"
  if [ -n "$(git -C "$DOTFILES" ls-files "$AUTOGEN_REL")" ]; then
    git -C "$DOTFILES" ls-files -z "$AUTOGEN_REL" \
      | xargs -0 git -C "$DOTFILES" update-index --skip-worktree
    EXCL="$(git -C "$DOTFILES" rev-parse --git-path info/exclude)"
    mkdir -p "$(dirname "$EXCL")"
    grep -qxF "$AUTOGEN_REL/" "$EXCL" 2>/dev/null || echo "$AUTOGEN_REL/" >> "$EXCL"
    ui_ok "Git ahora ignora los cambios locales en $AUTOGEN_REL (los genera OozeShell)"
    ui_more "Deshacer: git -C ~/dotfiles ls-files -z $AUTOGEN_REL | xargs -0 git -C ~/dotfiles update-index --no-skip-worktree"
    echo
  fi
fi

# ── Motor OozeWalls ──
if $OPT_OOZEWALLS; then
  ui_step "Motor OozeWalls"
  install_oozewalls
  echo
fi

# ── OozeLogin ──
if $OPT_OOZELOGIN; then
  ui_step "OozeLogin"
  install_oozelogin
  echo
fi

# ── Resultado ──
if [ "${#FAILED[@]}" -gt 0 ]; then
  ui_rule
  ui_big "CASI LISTO" 2 yellow
  ui_center "La instalación terminó, pero faltó algo" "$C_BOLD"
  echo
  ui_warn "Estos componentes NO se completaron:"
  for f in "${FAILED[@]}"; do ui_more "- $f"; done
  ui_more "Revisa los nombres con: pacman -Ss <nombre>  /  ${AUR_HELPER:-paru} -Ss <nombre>"
else
  ui_rule
  ui_big "LISTO" 2 green
  ui_center "OozeDots se instaló correctamente" "$C_BOLD"
fi
echo
ui_row "Siguiente paso" "Cierra sesión y elige Hyprland"
ui_more "Reiniciar la sesión (o el equipo) aplica el entorno y el inicio automático sin problemas."
echo
printf '  %sInicio manual:%s  bash %s/ooze-launch.sh\n' "$C_BOLD" "$C_RESET" "$(oozeshell_tools)"
printf '  %sIPC:%s            oozeshell list  ·  oozeshell apps open browser\n' "$C_BOLD" "$C_RESET"
printf '  %sActualizar:%s     bash ~/dotfiles/update-oozedots.sh\n' "$C_BOLD" "$C_RESET"
printf '  %sAtajos:%s         SUPER+I atajos · SUPER+L monitor · SUPER+G idioma\n' "$C_BOLD" "$C_RESET"
if ! command -v waybar >/dev/null 2>&1; then
  printf '  %sWaybar:%s         no instalado; la opción de Ajustes -> Barra queda desactivada hasta que lo instales\n' "$C_BOLD" "$C_RESET"
fi
if $NATIVE_OK; then
  printf '  %sNúcleo nativo:%s  tras reiniciar, el log debe decir "[theme] núcleo nativo: activo"\n' "$C_BOLD" "$C_RESET"
fi
if $OOZEWALLS_OK; then
  printf '  %sOozeWalls:%s      Ajustes -> Wallpapers -> motor OozeWalls (SlideView: Ajuste de la imagen)  ·  oozewalls status --json\n' "$C_BOLD" "$C_RESET"
  case ":$PATH:" in
    *":$HOME/.local/bin:"*) ;;
    *) printf '                  ~/.local/bin no está en el PATH de tu sesión; el shell lo agrega solo, una terminal quizá lo necesite\n' ;;
  esac
fi
if $OOZELOGIN_OK; then
  printf '  %sOozeLogin:%s      se ve en el próximo arranque  ·  oozelogin-preview (probar)  ·  oozelogin-settings\n' "$C_BOLD" "$C_RESET"
  printf '                  quitarlo:  sudo bash %s/uninstall.sh\n' "$OOZELOGIN_SRC"
fi
if $OPT_CACHYEAC; then
  printf '  %sEasy Anti-Cheat:%s cachyeac (pasos guiados; retoma tras cada reinicio)  ·  luego: play-fortnite\n' "$C_BOLD" "$C_RESET"
fi
if $IS_ARCH && $SUWAYOMI_OK; then
  printf '  %sTachidesk:%s      OozeShell -> Ajustes -> Servicios, o:  tachidesk start|stop|restart|status|enable|disable\n' "$C_BOLD" "$C_RESET"
fi
if ! $IS_ARCH; then
  printf '  %sDependencias:%s   mira %s\n' "$C_BOLD" "$C_RESET" "$NIXOS_MD"
fi
echo

# ── Interfaz compartida ──
if [ -n "${OOZE_UI_LOADED:-}" ]; then return 0; fi
OOZE_UI_LOADED=1

# ── Detección del terminal ──
UI_UTF8=true
case "$(locale charmap 2>/dev/null)" in
  UTF-8|utf8|UTF8) ;;
  *)
    if [ "$(LC_ALL=C.UTF-8 locale charmap 2>/dev/null)" = "UTF-8" ]; then
      export LC_ALL=C.UTF-8
    else
      UI_UTF8=false
    fi
    ;;
esac

UI_REQ="${OOZE_UI:-auto}"
UI_VT=false
case "${TERM:-}" in linux) UI_VT=true ;; esac
case "$(tty 2>/dev/null || true)" in /dev/tty[0-9]*) UI_VT=true ;; esac

UI_NOUNI=false
if $UI_VT && [ -t 0 ] && [ -t 1 ] && command -v kbd_mode >/dev/null 2>&1; then
  case "$(kbd_mode 2>/dev/null || true)" in
    *ASCII*) UI_UTF8=false; UI_NOUNI=true ;;
  esac
fi

UI_COLOR=false
UI_TTY=false
UI_256=false
UI_NCOL="$(tput colors 2>/dev/null || echo 0)"
if ! [[ "$UI_NCOL" =~ ^[0-9]+$ ]]; then UI_NCOL=0; fi
if [ -t 1 ] && [ -z "${NO_COLOR:-}" ] && [ "${TERM:-dumb}" != "dumb" ] && [ "$UI_NCOL" -ge 8 ]; then
  UI_COLOR=true
fi
if $UI_COLOR && [ "$UI_NCOL" -ge 256 ]; then UI_256=true; fi
if [ -t 0 ] && [ -t 1 ] && [ "${TERM:-dumb}" != "dumb" ]; then UI_TTY=true; fi

UI_GLYPHS=rich
if ! $UI_UTF8 || [ "${TERM:-dumb}" = "dumb" ]; then
  UI_GLYPHS=ascii
elif $UI_VT; then
  UI_GLYPHS=vt
fi
case "$UI_REQ" in
  rich) if $UI_UTF8; then UI_GLYPHS=rich; UI_VT=false; fi ;;
  vt) if $UI_UTF8; then UI_GLYPHS=vt; fi; UI_VT=true ;;
  ascii) UI_GLYPHS=ascii ;;
  plain) UI_GLYPHS=ascii; UI_COLOR=false; UI_256=false; UI_TTY=false ;;
esac

if $UI_NOUNI; then
  printf 'Aviso: la consola no esta en modo UTF-8. Ejecuta "unicode_start" para ver bien acentos y simbolos.\n' >&2
fi

# ── Símbolos ──
case "$UI_GLYPHS" in
  rich)
    G_OK='✓' G_ERR='✗' G_TASK='•' G_WARN='!' G_INFO='i'
    G_H='─' G_V='│' G_TL='╭' G_TR='╮' G_BL='╰' G_BR='╯'
    G_FULL='█' G_EMPTY='░' G_PTR='▶' G_PTR_L='◀' G_STEP='▶' G_SEC='┃' G_SEP='·'
    G_UD='↑/↓' G_LR='←/→' G_ELL='…'
    ;;
  vt)
    G_OK='+' G_ERR='x' G_TASK='•' G_WARN='!' G_INFO='i'
    G_H='─' G_V='│' G_TL='┌' G_TR='┐' G_BL='└' G_BR='┘'
    G_FULL='█' G_EMPTY='░' G_PTR='►' G_PTR_L='◄' G_STEP='►' G_SEC='│' G_SEP='·'
    G_UD='↑/↓' G_LR='←/→' G_ELL='...'
    ;;
  *)
    G_OK='+' G_ERR='x' G_TASK='*' G_WARN='!' G_INFO='i'
    G_H='-' G_V='|' G_TL='+' G_TR='+' G_BL='+' G_BR='+'
    G_FULL='#' G_EMPTY='.' G_PTR='>' G_PTR_L='<' G_STEP='>' G_SEC='|' G_SEP='.'
    G_UD='Arriba/Abajo' G_LR='Izq/Der' G_ELL='...'
    ;;
esac

# ── Colores ──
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
  C_BG_YELLOW=$'\033[43;30m'
  if $UI_VT && ! $UI_256; then
    C_DIM=$'\033[1;30m'
    C_BLUE=$'\033[1;34m'
    C_BG_RED=$'\033[41;1;37m'
  fi
else
  C_RESET="" C_BOLD="" C_DIM="" C_RED="" C_GREEN="" C_YELLOW="" C_BLUE="" C_CYAN=""
  C_BG_GREEN="" C_BG_RED="" C_BG_CYAN="" C_BG_YELLOW=""
fi

# ── Tamaño ──
UI_WIDTH=70
UI_COLS=80
UI_ROWS=24
UI_COMPACT=false

ui_measure() {
  local c r
  c="$(tput cols 2>/dev/null || true)"
  r="$(tput lines 2>/dev/null || true)"
  if ! [[ "$c" =~ ^[0-9]+$ ]]; then c="${COLUMNS:-80}"; fi
  if ! [[ "$r" =~ ^[0-9]+$ ]]; then r="${LINES:-24}"; fi
  if ! [[ "$c" =~ ^[0-9]+$ ]] || [ "$c" -lt 1 ]; then c=80; fi
  if ! [[ "$r" =~ ^[0-9]+$ ]] || [ "$r" -lt 1 ]; then r=24; fi
  UI_COLS="$c"
  UI_WIDTH=$((c - 2))
  if [ "$UI_WIDTH" -gt 76 ]; then UI_WIDTH=76; fi
  if [ "$UI_WIDTH" -lt 24 ]; then UI_WIDTH=24; fi
  UI_ROWS="$r"
  if [ "$UI_ROWS" -lt 30 ]; then UI_COMPACT=true; else UI_COMPACT=false; fi
}
ui_measure
trap ui_measure WINCH

UI_STEP=0
UI_TOTAL=0
UI_PHASE=0
UI_PHASE_TOTAL=0
UI_KEY=""
WIZ_INDEX="${WIZ_INDEX:-0}"
WIZ_TOTAL="${WIZ_TOTAL:-0}"

# ── Eventos ──
ui_event() {
  if [ -n "${OOZE_EVENTS:-}" ]; then
    printf '%s\n' "$*" >> "$OOZE_EVENTS" 2>/dev/null || true
  fi
}

# ── Fuente de letras grandes ──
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

# ── Texto y medidas ──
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

ui_clip() {
  local text="$1" max="$2"
  if [ "${#text}" -le "$max" ]; then
    printf '%s' "$text"
  else
    printf '%s%s' "${text:0:$((max - ${#G_ELL}))}" "$G_ELL"
  fi
}

ui_wrapped() {
  local text="$1" width="$2" line="" word
  local words=()
  read -ra words <<< "$text"
  for word in "${words[@]}"; do
    if [ -z "$line" ]; then
      line="$word"
    elif [ $((${#line} + 1 + ${#word})) -le "$width" ]; then
      line+=" $word"
    else
      printf '%s\n' "$line"
      line="$word"
    fi
  done
  printf '%s\n' "$line"
}

ui_center() {
  local text="$1" style="${2:-}" left
  text="$(ui_clip "$text" "$UI_WIDTH")"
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

# ── Bloques de título ──
ui_rule() {
  printf '\n%s%s%s\n' "$C_DIM" "$(ui_repeat "$G_H" "$UI_WIDTH")" "$C_RESET"
}

ui_title() {
  local text="$1" tone="${2:-$C_CYAN}"
  text="$(ui_clip "${text^^}" $((UI_WIDTH - 4)))"
  printf '\n  %s%s%s %s%s\n' "$C_BOLD" "$tone" "$G_SEC" "$text" "$C_RESET"
}

ui_big() {
  local text scale="${2:-1}" tone="${3:-cyan}" n i r c ch g px width left line row paint
  local block space gap
  local colors=() rows=() fallback="$C_CYAN" title_tone="$C_CYAN"
  case "$tone" in
    green) title_tone="$C_GREEN" ;;
    red) title_tone="$C_RED" ;;
    yellow) title_tone="$C_YELLOW" ;;
  esac
  if [ "$UI_ROWS" -lt 24 ] || { ! $UI_COLOR && ! $UI_TTY; }; then
    ui_title "$1" "$title_tone"
    return 0
  fi
  text="$(ui_ascii "$1")"
  text="${text^^}"
  n=${#text}
  width=$((n * 4 * scale - scale))
  if [ "$width" -gt "$UI_WIDTH" ] && [ "$scale" -gt 1 ]; then
    scale=1
    width=$((n * 4 - 1))
  fi
  if [ "$width" -gt "$UI_WIDTH" ]; then
    ui_title "$1" "$title_tone"
    return 0
  fi
  case "$tone" in
    green) colors=(82 46 40 34 28); fallback="$C_GREEN" ;;
    red) colors=(210 203 202 196 160); fallback="$C_RED" ;;
    yellow) colors=(226 220 214 208 202); fallback="$C_YELLOW" ;;
    *) colors=(87 51 45 39 33) ;;
  esac
  block="$(ui_repeat "$G_FULL" "$scale")"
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
  if [ "$UI_WIDTH" -lt 50 ]; then width=12; fi
  filled=$((cur * width / tot))
  if [ "$filled" -gt "$width" ]; then filled="$width"; fi
  printf '%s%s%s%s%s %s%d%%%s' "$C_GREEN" "$(ui_repeat "$G_FULL" "$filled")" "$C_DIM" \
    "$(ui_repeat "$G_EMPTY" $((width - filled)))" "$C_RESET" "$C_BOLD" $((cur * 100 / tot)) "$C_RESET"
}

ui_phase() {
  local title="$1" big="${2:-$1}" pct=0
  ui_measure
  printf '\n'
  printf '  %s%s%s\n' "$C_CYAN" "$(ui_repeat "$G_H" $((UI_WIDTH - 2)))" "$C_RESET"
  if $UI_COMPACT; then
    ui_title "$big"
  else
    ui_big "$big" 1 cyan
  fi
  printf '  %s%s%s\n' "$C_DIM" "$(ui_repeat "$G_H" $((UI_WIDTH - 2)))" "$C_RESET"
  if [ "$UI_PHASE_TOTAL" -gt 0 ]; then
    UI_PHASE=$((UI_PHASE + 1))
    ui_event "phase|$UI_PHASE|$UI_PHASE_TOTAL|$title"
    pct=$((UI_PHASE * 100 / UI_PHASE_TOTAL))
    printf '\n  %sFASE %s/%s%s  %s%s%s\n' "$C_BOLD" "$UI_PHASE" "$UI_PHASE_TOTAL" "$C_RESET" \
      "$C_CYAN" "$(ui_bar "$UI_PHASE" "$UI_PHASE_TOTAL")" "$C_RESET"
  fi
  printf '\n'
}

ui_step() {
  UI_STEP=$((UI_STEP + 1))
  ui_event "step|$UI_STEP|$UI_TOTAL|$1"
  printf '\n%s%s%s PASO %s de %s %s %s%s\n' "$C_BOLD" "$C_CYAN" "$G_STEP" "$UI_STEP" "$UI_TOTAL" "$G_SEP" "$1" "$C_RESET"
  printf '  %s\n' "$(ui_bar "$UI_STEP" "$UI_TOTAL")"
}

ui_wizard_section() {
  WIZ_INDEX=$((WIZ_INDEX + 1))
  local title="$1" count="$WIZ_INDEX/$WIZ_TOTAL"
  printf '\n  %s%s %s%s%s\n' "$C_CYAN" "$G_SEC" "$C_BOLD" "${title^^}" "$C_RESET"
  printf '  %s%s%s  %s%s%s\n' "$C_DIM" "$(ui_bar "$WIZ_INDEX" "$WIZ_TOTAL")" "$C_RESET" \
    "$C_DIM" "$count" "$C_RESET"
}

ui_intro() {
  local line l first limit=$((UI_COLS - 4))
  for line in "$@"; do
    if [ "${#line}" -le "$limit" ]; then
      printf '  %s%s%s\n' "$C_DIM" "$line" "$C_RESET"
      continue
    fi
    first=true
    while IFS= read -r l; do
      if $first; then
        printf '  %s%s%s\n' "$C_DIM" "$l" "$C_RESET"
        first=false
      else
        printf '    %s%s%s\n' "$C_DIM" "$l" "$C_RESET"
      fi
    done < <(ui_wrapped "$line" "$limit")
  done
}

ui_line() {
  local color="$1" glyph="$2" text="$3" dim="${4:-}" first=true l limit=$((UI_COLS - 6))
  if [ "${#text}" -le "$limit" ]; then
    printf '  %s%s%s %s%s%s\n' "$color" "$glyph" "$C_RESET" "$dim" "$text" "$C_RESET"
    return 0
  fi
  while IFS= read -r l; do
    if $first; then
      printf '  %s%s%s %s%s%s\n' "$color" "$glyph" "$C_RESET" "$dim" "$l" "$C_RESET"
      first=false
    else
      printf '    %s%s%s\n' "$dim" "$l" "$C_RESET"
    fi
  done < <(ui_wrapped "$text" "$limit")
}

ui_task() { ui_line "$C_BLUE" "$G_TASK" "$1"; }
ui_ok() { ui_line "$C_GREEN" "$G_OK" "$1"; }
ui_warn() { ui_line "$C_YELLOW" "$G_WARN" "$1"; }
ui_err() { ui_line "$C_RED" "$G_ERR" "$1"; }
ui_info() { ui_line "$C_BLUE" "$G_INFO" "$1" "$C_DIM"; }
ui_more() { printf '      %s\n' "$1"; }

ui_yn() {
  if "$1"; then printf 'Sí'; else printf 'No'; fi
}

ui_badge() {
  local kind="$1" text="$2" bg
  case "$kind" in
    ok) bg="$C_BG_GREEN" ;;
    warn) bg="$C_BG_YELLOW" ;;
    err) bg="$C_BG_RED" ;;
    *) bg="$C_BG_CYAN" ;;
  esac
  if $UI_COLOR; then
    printf '%s%s %s %s' "$bg" "$C_BOLD" "$text" "$C_RESET"
  else
    printf '[%s]' "$text"
  fi
}

ui_row() {
  local label="$1" value="$2" dots style room max
  max=$((UI_WIDTH - 6 - ${#label}))
  room=$((max - 3))
  [ "$room" -lt 4 ] && room=4
  value="$(ui_clip "$value" "$room")"
  dots=$((34 - ${#label}))
  [ "$dots" -gt $((max - ${#value} - 1)) ] && dots=$((max - ${#value} - 1))
  [ "$dots" -lt 3 ] && dots=3
  case "$value" in
    "Sí"|"Si") style="$C_GREEN$C_BOLD" ;;
    "No"|"Ninguno") style="$C_DIM" ;;
    *) style="$C_CYAN$C_BOLD" ;;
  esac
  printf '    %s%s%s %s%s%s %s%s%s\n' "$C_BOLD" "$label" "$C_RESET" "$C_DIM" \
    "$(ui_repeat "$G_SEP" $((dots - 1)))" "$C_RESET" "$style" "$value" "$C_RESET"
}

ui_box() {
  local tone="${1:-$C_CYAN}" title="$2" inner line l
  shift 2
  inner=$((UI_WIDTH - 6))
  printf '  %s%s%s%s%s\n' "$tone" "$G_TL" "$(ui_repeat "$G_H" $((inner + 2)))" "$G_TR" "$C_RESET"
  if [ -n "$title" ]; then
    line="$(ui_clip "$title" "$inner")"
    printf '  %s%s%s %s%s%s%*s %s%s%s\n' "$tone" "$G_V" "$C_RESET" "$C_BOLD" "$line" "$C_RESET" \
      $((inner - ${#line})) "" "$tone" "$G_V" "$C_RESET"
  fi
  for line in "$@"; do
    while IFS= read -r l; do
      printf '  %s%s%s %s%*s %s%s%s\n' "$tone" "$G_V" "$C_RESET" "$l" \
        $((inner - ${#l})) "" "$tone" "$G_V" "$C_RESET"
    done < <(ui_wrapped "$line" "$inner")
  done
  printf '  %s%s%s%s%s\n' "$tone" "$G_BL" "$(ui_repeat "$G_H" $((inner + 2)))" "$G_BR" "$C_RESET"
}

# ── Cursor y teclado ──
ui_cursor_hide() {
  if $UI_TTY; then printf '\033[?25l'; fi
}

ui_cursor_show() {
  if $UI_TTY; then printf '\033[?25h'; fi
}

ui_restore() {
  ui_cursor_show
  if $UI_TTY; then
    printf '\033[0m'
    stty echo icanon 2>/dev/null || true
  fi
}

ui_key() {
  local k rest="" c rc=0 final
  IFS= read -rsn1 k || rc=$?
  if [ "$rc" -gt 128 ]; then
    UI_KEY="resize"
    return 0
  fi
  if [ "$rc" -ne 0 ]; then
    UI_KEY="eof"
    return 0
  fi
  case "$k" in
    $'\e')
      IFS= read -rsn2 -t 0.1 rest || true
      case "${rest:0:1}" in
        '['|O)
          while ! [[ "$rest" =~ [A-Za-z~]$ ]]; do
            IFS= read -rsn1 -t 0.05 c || break
            rest+="$c"
          done
          final="${rest: -1}"
          case "$final" in
            A) UI_KEY="up" ;;
            B) UI_KEY="down" ;;
            C) UI_KEY="right" ;;
            D) UI_KEY="left" ;;
            *) UI_KEY="esc" ;;
          esac
          ;;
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
  local title="$1" line l
  shift
  printf '\n  %s%s %s%s%s\n' "$C_CYAN" "$G_PTR" "$C_BOLD" "$title" "$C_RESET"
  for line in "$@"; do
    if [ "${#line}" -le $((UI_WIDTH - 6)) ]; then
      printf '    %s%s%s\n' "$C_DIM" "$line" "$C_RESET"
      continue
    fi
    while IFS= read -r l; do
      printf '    %s%s%s\n' "$C_DIM" "$l" "$C_RESET"
    done < <(ui_wrapped "$line" $((UI_WIDTH - 6)))
  done
}

ui_button_line() {
  local row="$1" active="$2" label="$3" bg="$4" text bar
  bar="$(ui_repeat "$G_H" 14)"
  case "$row" in
    0) text="$G_TL$bar$G_TR" ;;
    1)
      if [ "$active" = true ]; then label="$G_PTR $label $G_PTR_L"; else label="  $label  "; fi
      text="$G_V$(ui_pad_center "$label" 14)$G_V"
      ;;
    *) text="$G_BL$bar$G_BR" ;;
  esac
  if [ "$active" = true ]; then
    printf '%s%s%s' "$bg" "$C_BOLD" "$text"
  else
    printf '%s%s' "$C_DIM" "$text"
  fi
  printf '%s' "$C_RESET"
}

ui_buttons() {
  local sel="$1" redraw="$2" final="$3" row yes_on=false no_on=false yes_l="SÍ" no_l="NO"
  if ! $UI_UTF8; then yes_l="SI"; fi
  if [ "$sel" -eq 0 ]; then yes_on=true; else no_on=true; fi
  if [ "$redraw" = true ]; then printf '\033[4A'; fi
  for row in 0 1 2; do
    printf '\r\033[2K      %s    %s\n' \
      "$(ui_button_line "$row" "$yes_on" "$yes_l" "$C_BG_GREEN")" \
      "$(ui_button_line "$row" "$no_on" "$no_l" "$C_BG_RED")"
  done
  if [ "$final" = true ]; then
    if [ "$sel" -eq 0 ]; then
      printf '\r\033[2K    %s%s Elegiste: Sí%s\n' "$C_GREEN" "$G_OK" "$C_RESET"
    else
      printf '\r\033[2K    %s%s Elegiste: No%s\n' "$C_DIM" "$G_OK" "$C_RESET"
    fi
  else
    printf '\r\033[2K    %s%s elegir %s Enter confirmar %s S / N atajo%s\n' "$C_DIM" "$G_LR" "$G_SEP" "$G_SEP" "$C_RESET"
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
  if ! $UI_TTY || [ "$UI_ROWS" -lt 12 ]; then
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

# ── Menú de opciones ──
ui_menu_draw() {
  local sel="$1" redraw="$2" final="$3" count="$4" i label inner pad marker
  shift 4
  local options=("$@")
  inner=$((UI_WIDTH - 12))
  if [ "$redraw" = true ]; then printf '\033[%dA' $((count + 1)); fi
  for ((i = 0; i < count; i++)); do
    label="$(ui_clip "${options[$i]}" "$((inner - 5))")"
    pad=$((inner - ${#label} - 5))
    [ "$pad" -lt 0 ] && pad=0
    if [ "$i" -eq "$sel" ]; then
      printf '\r\033[2K    %s%s %s %02d  %s%*s%s\n' \
        "$C_CYAN" "$G_SEC" "$G_PTR" $((i + 1)) "$C_BOLD$label" "$pad" "" "$C_RESET"
    else
      printf '\r\033[2K      %s%02d%s  %s\n' "$C_DIM" $((i + 1)) "$C_RESET" "$label"
    fi
  done
  if [ "$final" = true ]; then
    printf '\r\033[2K    %s%s Selección: %s%s\n' "$C_GREEN" "$G_OK" \
      "$(ui_clip "${options[$sel]}" $((UI_WIDTH - 18)))" "$C_RESET"
  else
    printf '\r\033[2K    %s%s mover %s Enter elegir %s 1-%d atajo%s\n' \
      "$C_DIM" "$G_UD" "$G_SEP" "$G_SEP" "$count" "$C_RESET"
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
  if ! $UI_TTY || [ "$UI_ROWS" -lt $((count + 6)) ]; then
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

# ── Selección múltiple ──
MS_IDS=()
MS_LABELS=()
MS_DESCS=()
MS_SEL=()
MS_INST=()

ui_multi_draw() {
  local cur="$1" redraw="$2" final="$3" count="${#MS_IDS[@]}"
  local i mark inst pad inner picked=0 names="" text label line
  inner=$((UI_WIDTH - 10))
  if [ "$redraw" = true ]; then printf '\033[%dA' $((count + 2)); fi
  for ((i = 0; i < count; i++)); do
    if [ "${MS_SEL[$i]}" -eq 1 ]; then
      picked=$((picked + 1))
      names="${names:+$names, }${MS_LABELS[$i]}"
    fi
  done
  for ((i = 0; i < count; i++)); do
    inst=""
    if [ "${MS_INST[$i]}" = true ]; then inst=" · instalado"; fi
    if [ "${MS_SEL[$i]}" -eq 1 ]; then mark="[✓]"; else mark="[ ]"; fi
    label="$(ui_clip "${MS_LABELS[$i]}" $((inner - 7 - ${#inst})))"
    line="$mark $label$inst"
    if [ "$final" != true ] && [ "$i" -eq "$cur" ]; then
      pad=$((inner - ${#line} - 2))
      [ "$pad" -lt 0 ] && pad=0
      printf '\r\033[2K    %s%s %s %s%*s%s\n' \
        "$C_CYAN" "$G_SEC" "$G_PTR" "$C_BOLD$line" "$pad" "" "$C_RESET"
    elif [ "${MS_SEL[$i]}" -eq 1 ]; then
      printf '\r\033[2K      %s%s%s %s%s%s%s\n' \
        "$C_GREEN" "$mark" "$C_RESET" "$C_BOLD$label" "$C_DIM" "$inst" "$C_RESET"
    else
      printf '\r\033[2K      %s%s%s %s%s%s\n' \
        "$C_DIM" "$mark" "$C_RESET" "$label" "$C_DIM$inst" "$C_RESET"
    fi
  done
  if [ "$final" = true ]; then
    printf '\r\033[2K    %s%s %d de %d seleccionados%s\n' \
      "$C_GREEN" "$G_OK" "$picked" "$count" "$C_RESET"
    text="${names:-Ninguno}"
    printf '\r\033[2K    %s%s%s\n' "$C_DIM" "$(ui_clip "$text" $((UI_WIDTH - 4)))" "$C_RESET"
  else
    printf '\r\033[2K    %s%s%s\n' "$C_DIM" "$(ui_clip "${MS_DESCS[$cur]}" $((UI_WIDTH - 4)))" "$C_RESET"
    if [ "$UI_WIDTH" -lt 64 ]; then
      text="$picked/$count · Espacio marcar · A todo · N nada"
    else
      text="$picked de $count  ·  $G_UD mover  ·  Espacio marcar  ·  A todo  ·  N nada  ·  Enter listo"
    fi
    printf '\r\033[2K    %s%s%s\n' "$C_BOLD" "$(ui_clip "$text" $((UI_WIDTH - 4)))" "$C_RESET"
  fi
}

multi_fallback() {
  local var="$1" i reply tok ok
  local picked=() toks=()
  local -n out="$var"
  local defaults=()
  for ((i = 0; i < ${#MS_IDS[@]}; i++)); do
    if [ "${MS_SEL[$i]}" -eq 1 ]; then defaults+=("${MS_IDS[$i]}"); fi
  done
  if ui_auto; then
    out=("${defaults[@]}")
    printf '    %s› respuesta automática: %s%s\n' "$C_YELLOW" "$(ui_labels "${defaults[@]}")" "$C_RESET"
    return 0
  fi
  for ((i = 0; i < ${#MS_IDS[@]}; i++)); do
    printf '    %s%d)%s %s %s%s %s%s\n' "$C_YELLOW" $((i + 1)) "$C_RESET" "${MS_LABELS[$i]}" "$C_DIM" "$G_SEP" "${MS_DESCS[$i]}" "$C_RESET"
  done
  while true; do
    read -r -p "    ${C_YELLOW}›${C_RESET} Números separados por coma (a = todo, 0 = ninguno, Enter = sugerido): " reply || { echo; reply=""; }
    reply="${reply// /}"
    picked=()
    ok=true
    case "${reply,,}" in
      "") out=("${defaults[@]}"); return 0 ;;
      0) out=(); return 0 ;;
      a) out=("${MS_IDS[@]}"); return 0 ;;
    esac
    IFS=',' read -r -a toks <<< "$reply"
    for tok in "${toks[@]}"; do
      if [[ "$tok" =~ ^[0-9]+$ ]] && [ "$tok" -ge 1 ] && [ "$tok" -le "${#MS_IDS[@]}" ]; then
        picked+=("${MS_IDS[$((tok - 1))]}")
      else
        ok=false
      fi
    done
    if $ok; then out=("${picked[@]}"); return 0; fi
    ui_warn "Escribe números entre 1 y ${#MS_IDS[@]}, separados por coma."
  done
}

ask_multi() {
  local var="$1" title="$2" entry id label desc sel i cur=0 drawn=false count
  local help=()
  local -n result="$var"
  shift 2
  while [ "$#" -gt 0 ] && [ "$1" != "--" ]; do
    help+=("$1")
    shift
  done
  if [ "$#" -gt 0 ]; then shift; fi
  MS_IDS=()
  MS_LABELS=()
  MS_DESCS=()
  MS_SEL=()
  MS_INST=()
  for entry in "$@"; do
    sel=0
    case "$entry" in +*) sel=1; entry="${entry#+}" ;; esac
    IFS='|' read -r id label desc <<< "$entry"
    MS_IDS+=("$id")
    MS_LABELS+=("$label")
    MS_DESCS+=("$desc")
    MS_SEL+=("$sel")
    if declare -F multi_installed >/dev/null 2>&1; then
      MS_INST+=("$(multi_installed "$id")")
    else
      MS_INST+=("false")
    fi
  done
  count=${#MS_IDS[@]}

  ui_question "$title" "${help[@]}"

  if ui_auto || ! $UI_TTY || [ "$UI_ROWS" -lt $((count + 9)) ]; then
    multi_fallback "$var"
    return 0
  fi

  ui_cursor_hide
  while true; do
    ui_multi_draw "$cur" "$drawn" false
    drawn=true
    ui_key
    case "$UI_KEY" in
      up) cur=$(((cur + count - 1) % count)) ;;
      down|tab) cur=$(((cur + 1) % count)) ;;
      " ") MS_SEL[cur]=$((1 - MS_SEL[cur])) ;;
      a|A) for ((i = 0; i < count; i++)); do MS_SEL[i]=1; done ;;
      n|N) for ((i = 0; i < count; i++)); do MS_SEL[i]=0; done ;;
      enter|eof) break ;;
    esac
  done
  ui_multi_draw "$cur" true true
  ui_cursor_show

  result=()
  for ((i = 0; i < count; i++)); do
    if [ "${MS_SEL[$i]}" -eq 1 ]; then result+=("${MS_IDS[$i]}"); fi
  done
}

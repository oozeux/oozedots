if [ -n "${OOZE_TUI_LOADED:-}" ]; then return 0; fi
OOZE_TUI_LOADED=1

# ── Estado de pantalla ──
TUI_ON=false
TUI_RESIZED=true
TUI_W=80
TUI_H=24
TUI_MX=0
TUI_MAXW=118
TUI_MINW=60
TUI_MINH=18
TUI_ALT=true
if $UI_VT; then TUI_ALT=false; fi
FRAME=()
WRAP=()
LINE=""
LW=0
LMAX=0
C_REV=$'\033[7m'

# ── Símbolos ──
case "$UI_GLYPHS" in
  rich)
    G_CHK='[✓]' G_UNC='[ ]' G_DOT='●' G_RING='○' G_MORE='›'
    G_SPIN=('⠋' '⠙' '⠹' '⠸' '⠼' '⠴' '⠦' '⠧' '⠇' '⠏')
    ;;
  vt)
    G_CHK='[x]' G_UNC='[ ]' G_DOT='+' G_RING='-' G_MORE='>'
    G_SPIN=('|' '/' '-' '\')
    ;;
  *)
    G_CHK='[x]' G_UNC='[ ]' G_DOT='+' G_RING='-' G_MORE='>'
    G_SPIN=('|' '/' '-' '\')
    ;;
esac
if [ "$UI_GLYPHS" = ascii ]; then G_UP='^' G_DN='v'; else G_UP='↑' G_DN='↓'; fi

# ── Terminal ──
tui_measure() {
  ui_measure
  TUI_H="$UI_ROWS"
  TUI_W="$UI_COLS"
  if [ "$TUI_W" -gt "$TUI_MAXW" ]; then TUI_W="$TUI_MAXW"; fi
  TUI_MX=$(((UI_COLS - TUI_W) / 2))
}

tui_on_resize() {
  TUI_RESIZED=true
  tui_measure
}

tui_enter() {
  TUI_ON=true
  stty -echo 2>/dev/null || true
  if $TUI_ALT; then printf '\033[?1049h'; fi
  printf '\033[?25l\033[2J\033[H'
  trap tui_on_resize WINCH
  tui_measure
  TUI_RESIZED=true
}

tui_leave() {
  if ! $TUI_ON; then return 0; fi
  TUI_ON=false
  printf '\033[0m\033[?25h'
  if $TUI_ALT; then printf '\033[?1049l'; else printf '\033[2J\033[H'; fi
  stty echo icanon 2>/dev/null || true
}

tui_too_small() {
  [ "$UI_COLS" -lt "$TUI_MINW" ] || [ "$UI_ROWS" -lt "$TUI_MINH" ]
}

# ── Texto ──
tui_rep_v() {
  local -n _o="$1"
  local _s
  if [ "$3" -le 0 ]; then _o=""; return 0; fi
  printf -v _s '%*s' "$3" ''
  _o="${_s// /$2}"
}

tui_clip_v() {
  local -n _o="$1"
  local _t="$2" _m="$3"
  if [ "$_m" -le 0 ]; then _o=""; return 0; fi
  if [ "${#_t}" -le "$_m" ]; then
    _o="$_t"
  else
    _o="${_t:0:$((_m - ${#G_ELL}))}${G_ELL}"
  fi
}

tui_wrap() {
  local text="$1" width="$2" line="" word
  local words=()
  WRAP=()
  if [ "$width" -lt 8 ]; then width=8; fi
  read -ra words <<< "$text"
  for word in "${words[@]}"; do
    if [ -z "$line" ]; then
      line="$word"
    elif [ $((${#line} + 1 + ${#word})) -le "$width" ]; then
      line+=" $word"
    else
      WRAP+=("$line")
      line="$word"
    fi
  done
  WRAP+=("$line")
}

# ── Líneas ──
lbegin() {
  LINE=""
  LW=0
  LMAX="$1"
}

lp() {
  local style="$1" text="$2" room=$((LMAX - LW))
  if [ "$room" -le 0 ]; then return 0; fi
  if [ "${#text}" -gt "$room" ]; then text="${text:0:$room}"; fi
  if [ -n "$style" ]; then LINE+="${style}${text}${C_RESET}"; else LINE+="$text"; fi
  LW=$((LW + ${#text}))
}

lgap() {
  local n="$1" pad
  if [ "$n" -gt $((LMAX - LW)) ]; then n=$((LMAX - LW)); fi
  if [ "$n" -le 0 ]; then return 0; fi
  printf -v pad '%*s' "$n" ''
  LINE+="$pad"
  LW=$((LW + n))
}

lfill() {
  lgap $((LMAX - LW))
}

lright() {
  local style="$1" text="$2" room
  if [ "${#text}" -gt $((LMAX - LW)) ]; then tui_clip_v text "$text" $((LMAX - LW)); fi
  room=$((LMAX - LW - ${#text}))
  lgap "$room"
  lp "$style" "$text"
}

lbar() {
  local cur="$1" tot="$2" width="$3" filled full empty
  if [ "$tot" -le 0 ]; then tot=1; fi
  if [ "$cur" -gt "$tot" ]; then cur="$tot"; fi
  filled=$((cur * width / tot))
  tui_rep_v full "$G_FULL" "$filled"
  tui_rep_v empty "$G_EMPTY" $((width - filled))
  lp "$C_GREEN" "$full"
  lp "$C_DIM" "$empty"
  lp "$C_BOLD" "$(printf ' %3d%%' $((cur * 100 / tot)))"
}

# ── Paneles ──
tui_panel() {
  local -n _po="$1"
  local title="$2" focus="$3" w="$4" h="$5" i inner fill hbar border
  local -n _pr="$6"
  inner=$((w - 4))
  if $focus; then border="$C_CYAN"; else border="$C_DIM"; fi
  _po=()
  tui_clip_v title "$title" $((w - 6))
  tui_rep_v fill "$G_H" $((w - 5 - ${#title}))
  _po+=("${border}${G_TL}${G_H} ${C_RESET}${C_BOLD}${title}${C_RESET}${border} ${fill}${G_TR}${C_RESET}")
  for ((i = 0; i < h - 2; i++)); do
    if [ -n "${_pr[$i]+x}" ]; then
      _po+=("${border}${G_V}${C_RESET} ${_pr[$i]} ${border}${G_V}${C_RESET}")
    else
      printf -v fill '%*s' "$inner" ''
      _po+=("${border}${G_V}${C_RESET} ${fill} ${border}${G_V}${C_RESET}")
    fi
  done
  tui_rep_v hbar "$G_H" $((w - 2))
  _po+=("${border}${G_BL}${hbar}${G_BR}${C_RESET}")
}

# ── Teclado ──
TUI_K=""
tui_key() {
  local k c rest="" rc=0
  TUI_K=""
  IFS= read -rsn1 -t "${1:-0.25}" k || rc=$?
  if [ "$rc" -gt 128 ]; then return 0; fi
  if [ "$rc" -ne 0 ]; then TUI_K="eof"; return 0; fi
  case "$k" in
    $'\e')
      IFS= read -rsn1 -t 0.05 c || c=""
      if [ -z "$c" ]; then TUI_K="esc"; return 0; fi
      if [ "$c" = "[" ] || [ "$c" = "O" ]; then
        rest="$c"
        if [ "$c" = "O" ]; then
          IFS= read -rsn1 -t 0.05 c || c=""
          rest+="$c"
        else
          while IFS= read -rsn1 -t 0.05 c; do
            rest+="$c"
            if [[ "$c" =~ [A-Za-z~] ]]; then break; fi
          done
        fi
        case "$rest" in
          "[A"|OA) TUI_K="up" ;;
          "[B"|OB) TUI_K="down" ;;
          "[C"|OC) TUI_K="right" ;;
          "[D"|OD) TUI_K="left" ;;
          "[H"|OH|"[1~"|"[7~") TUI_K="home" ;;
          "[F"|OF|"[4~"|"[8~") TUI_K="end" ;;
          "[5~") TUI_K="pgup" ;;
          "[6~") TUI_K="pgdn" ;;
          "[Z") TUI_K="btab" ;;
          *) TUI_K="" ;;
        esac
      else
        TUI_K="esc"
      fi
      ;;
    "") TUI_K="enter" ;;
    " ") TUI_K="space" ;;
    $'\t') TUI_K="tab" ;;
    $'\177'|$'\b') TUI_K="backspace" ;;
    $'\003') TUI_K="ctrl-c" ;;
    *) TUI_K="$k" ;;
  esac
}

# ── Salida ──
tui_flush() {
  local out=$'\033[H' i n="${#FRAME[@]}" pad=""
  if [ "$TUI_MX" -gt 0 ]; then printf -v pad '%*s' "$TUI_MX" ''; fi
  if $TUI_RESIZED; then out=$'\033[2J\033[H'; TUI_RESIZED=false; fi
  for ((i = 0; i < n; i++)); do
    out+="${pad}${FRAME[$i]}"$'\033[K'
    if [ "$i" -lt $((n - 1)) ]; then out+=$'\r\n'; fi
  done
  printf '%s' "$out"
}

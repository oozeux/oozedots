# Tools/ooze-capture.sh
set -u
set -o pipefail
SUB="${1:-}"
[ "$#" -gt 0 ] && shift

resolve_dir() {
  local d="$1" key="$2" fallback="$3" sub="$4" b
  if [ -z "$d" ]; then
    b="$(xdg-user-dir "$key" 2>/dev/null)"
    [ -z "$b" ] && b="$HOME/$fallback"
    d="$b/$sub"
  fi
  case "$d" in
    "~") d="$HOME" ;;
    "~/"*) d="$HOME/${d#\~/}" ;;
  esac
  mkdir -p "$d" 2>/dev/null
  printf %s "$d"
}

stamp() { date +"$1" | tr '/' '_'; }

unique_path() {
  local dir="$1" name="$2" ext="$3" f n=1
  f="$dir/$name.$ext"
  while [ -e "$f" ]; do f="$dir/${name}_$n.$ext"; n=$((n + 1)); done
  printf %s "$f"
}

warn() { notify-send -u critical -a OozeShell "$CAP_T_TITLE" "$1"; }
info() { [ "${CAP_NOTIFY:-1}" = 1 ] && notify-send -a OozeShell "$CAP_T_TITLE" "$1"; return 0; }

mime_of() { case "$1" in jpeg) echo image/jpeg ;; *) echo image/png ;; esac; }

grab() {
  local fmt="$1" target="$2" vf codec ga=()
  if [ -n "${CAP_GEO:-}" ] && [ -s "${CAP_SNAP:-}" ] && command -v ffmpeg >/dev/null 2>&1; then
    vf="crop=w=round(iw*${CAP_RW}/${CAP_SW}):h=round(ih*${CAP_RH}/${CAP_SH}):x=round(iw*${CAP_RX}/${CAP_SW}):y=round(ih*${CAP_RY}/${CAP_SH})"
    if [ "$fmt" = jpeg ]; then
      codec=(-c:v mjpeg -pix_fmt yuvj420p -q:v "$(( (100 - ${CAP_Q:-90}) * 29 / 100 + 2 ))")
    else
      codec=(-c:v png)
    fi
    if [ "$target" = - ]; then
      ffmpeg -v error -y -i "$CAP_SNAP" -vf "$vf" "${codec[@]}" -frames:v 1 -f image2pipe -
    else
      ffmpeg -v error -y -i "$CAP_SNAP" -vf "$vf" "${codec[@]}" -frames:v 1 -update 1 "$target"
    fi
    return
  fi
  [ -n "${CAP_GEO:-}" ] && ga+=(-g "$CAP_GEO")
  ga+=(-c)
  if [ "$fmt" = jpeg ]; then ga+=(-t jpeg -q "${CAP_Q:-90}"); else ga+=(-t png); fi
  grim "${ga[@]}" "$target"
}

shot() {
  command -v grim >/dev/null 2>&1 || { warn "$CAP_T_MISSFULL"; exit 127; }
  local fmt="${CAP_FMT:-png}" f dir name

  if [ "${CAP_COPY_ONLY:-0}" = 1 ]; then
    command -v wl-copy >/dev/null 2>&1 || { warn "$CAP_T_MISSCOPY"; exit 127; }
    if grab "$fmt" - | wl-copy --type "$(mime_of "$fmt")"; then
      info "$CAP_T_COPIED"
    else
      warn "$CAP_T_COPYFAIL"
      exit 1
    fi
    return
  fi

  dir="$(resolve_dir "${CAP_DIR:-}" PICTURES Pictures Screenshots)"
  name="$(stamp "$CAP_PATTERN")"
  f="$(unique_path "$dir" "$name" "$CAP_EXT")"
  if grab "$fmt" "$f"; then
    if [ "${CAP_CLIP:-0}" = 1 ] && command -v wl-copy >/dev/null 2>&1; then
      wl-copy --type "$(mime_of "$fmt")" < "$f"
    fi
    info "$f"
  else
    warn "$CAP_T_SAVEFAIL"
    exit 1
  fi
}

editshot() {
  command -v grim >/dev/null 2>&1 || { warn "$CAP_T_MISSFULL"; exit 127; }
  mkdir -p "$(dirname "$CAP_OUT")" 2>/dev/null
  grab png "$CAP_OUT" || { warn "$CAP_T_SAVEFAIL"; exit 1; }
}

editclean() { rm -f "${CAP_SRC:-}" "${CAP_RAW:-}"; }

editfinish() {
  local ext="${CAP_EXT:-png}" dir name f qv
  case "${CAP_ACTION:-save}" in
    copy)
      command -v wl-copy >/dev/null 2>&1 || { warn "$CAP_T_MISSCOPY"; editclean; exit 127; }
      if wl-copy --type image/png < "$CAP_SRC"; then
        info "$CAP_T_COPIED"
      else
        warn "$CAP_T_COPYFAIL"
      fi
      ;;
    *)
      dir="$(resolve_dir "${CAP_DIR:-}" PICTURES Pictures Screenshots)"
      name="$(stamp "$CAP_PATTERN")"
      if [ "$ext" = jpg ] && command -v ffmpeg >/dev/null 2>&1; then
        f="$(unique_path "$dir" "$name" jpg)"
        qv=$(( (100 - ${CAP_Q:-90}) * 29 / 100 + 2 ))
        ffmpeg -y -loglevel error -i "$CAP_SRC" -q:v "$qv" "$f" || { warn "$CAP_T_SAVEFAIL"; editclean; exit 1; }
      else
        f="$(unique_path "$dir" "$name" png)"
        cp "$CAP_SRC" "$f" || { warn "$CAP_T_SAVEFAIL"; editclean; exit 1; }
      fi
      if [ "${CAP_CLIP:-0}" = 1 ] && command -v wl-copy >/dev/null 2>&1; then
        wl-copy --type image/png < "$CAP_SRC"
      fi
      info "$f"
      ;;
  esac
  editclean
}

colorpick() {
  command -v grim >/dev/null 2>&1 || { warn "$CAP_T_MISSFULL"; exit 127; }
  local hex
  hex="$(grim -g "$CAP_GEO" -t ppm - 2>/dev/null | tail -c 3 | od -An -tx1 | tr -d ' \n')"
  [ "${#hex}" -eq 6 ] || { warn "$CAP_T_COLORFAIL"; exit 1; }
  hex="#$hex"
  command -v wl-copy >/dev/null 2>&1 && printf %s "$hex" | wl-copy
  notify-send -a OozeShell "$CAP_T_COLOR" "$hex"
}

recpath() {
  local dir name final tmp
  dir="$(resolve_dir "${CAP_DIR:-}" VIDEOS Videos Recordings)"
  name="$(stamp "$CAP_PATTERN")"
  final="$(unique_path "$dir" "$name" "$CAP_EXT")"
  tmp="${XDG_CACHE_HOME:-$HOME/.cache}/oozeshell/rec/$name-$$"
  mkdir -p "$tmp" || exit 1
  printf '%s\n%s\n' "$final" "$tmp"
}

default_node() {
  local kind="$1" n=""
  if command -v pactl >/dev/null 2>&1; then
    n="$(pactl "get-default-$kind" 2>/dev/null)"
  fi
  if [ -z "$n" ] && command -v wpctl >/dev/null 2>&1; then
    case "$kind" in
      sink) n="$(wpctl inspect @DEFAULT_AUDIO_SINK@ 2>/dev/null | sed -n 's/.*node\.name = "\(.*\)".*/\1/p' | head -n1)" ;;
      source) n="$(wpctl inspect @DEFAULT_AUDIO_SOURCE@ 2>/dev/null | sed -n 's/.*node\.name = "\(.*\)".*/\1/p' | head -n1)" ;;
    esac
  fi
  printf %s "$n"
}

audio_device() {
  local s dev=""
  case "$1" in
    system)
      s="$(default_node sink)"
      [ -n "$s" ] && dev="$s.monitor"
      if command -v pactl >/dev/null 2>&1; then
        if [ -z "$dev" ] || ! pactl list short sources 2>/dev/null | cut -f2 | grep -qx "$dev"; then
          dev="$(pactl list short sources 2>/dev/null | cut -f2 | grep '\.monitor$' | head -n1)"
        fi
      fi
      ;;
    mic)
      dev="$(default_node source)"
      if command -v pactl >/dev/null 2>&1; then
        if [ -z "$dev" ] || ! pactl list short sources 2>/dev/null | cut -f2 | grep -qx "$dev"; then
          dev="$(pactl list short sources 2>/dev/null | cut -f2 | grep -v '\.monitor$' | head -n1)"
        fi
      fi
      ;;
  esac
  printf %s "$dev"
}

recseg() {
  command -v wf-recorder >/dev/null 2>&1 || exit 127
  local args=(-f "$CAP_OUT" -r "${CAP_FPS:-30}" -y) dev log
  log="${XDG_CACHE_HOME:-$HOME/.cache}/oozeshell/rec.log"
  mkdir -p "$(dirname "$log")"
  if [ -n "${CAP_GEO:-}" ]; then
    args+=(-g "$CAP_GEO")
  elif [ -n "${CAP_MON:-}" ]; then
    args+=(-o "$CAP_MON")
  fi
  case "${CAP_CODEC:-x264}" in
    vaapi) args+=(-c h264_vaapi -d "${CAP_DRI:-/dev/dri/renderD128}" -p "qp=${CAP_CRF:-22}") ;;
    nvenc) args+=(-c h264_nvenc -p preset=p5 -p tune=hq -p rc=vbr -p "cq=${CAP_CRF:-24}" -p b=0 -p profile=high) ;;
    vp8) args+=(-c libvpx -p "crf=${CAP_CRF:-30}" -p b=0 -p deadline=realtime -p cpu-used=6) ;;
    *) args+=(-c libx264 -p "crf=${CAP_CRF:-24}" -p "preset=${CAP_PRESET:-veryfast}") ;;
  esac
  if [ "${CAP_AUDIO:-none}" != none ]; then
    dev="$(audio_device "$CAP_AUDIO")"
    if [ -n "$dev" ]; then args+=("--audio=$dev"); else args+=(--audio); fi
    case "${CAP_CODEC:-x264}" in
      vp8) args+=(-C libopus) ;;
      *) args+=(-C aac) ;;
    esac
    args+=(-R 48000)
  fi
  {
    printf '%s audio=%s dev=%s\n' "$(date +%T)" "${CAP_AUDIO:-none}" "${dev:-}"
    printf '%q ' wf-recorder "${args[@]}"
    printf '\n'
  } >> "$log"
  exec wf-recorder "${args[@]}" 2>> "$log"
}

recjoin() {
  local final="$CAP_FINAL" tmp list f base ext i=1 rc=0
  [ "$#" -gt 0 ] || exit 1
  tmp="$(dirname "$1")"
  mkdir -p "$(dirname "$final")"
  if [ "$#" -eq 1 ]; then
    mv -f "$1" "$final" || rc=1
  elif command -v ffmpeg >/dev/null 2>&1; then
    list="$tmp/list.txt"
    : > "$list"
    for f in "$@"; do
      printf "file '%s'\n" "$(printf %s "$f" | sed "s/'/'\\\\''/g")" >> "$list"
    done
    ffmpeg -v error -y -f concat -safe 0 -i "$list" -c copy "$final" || rc=1
  else
    base="${final%.*}"
    ext="${final##*.}"
    for f in "$@"; do
      mv -f "$f" "${base}_part$i.$ext" || rc=1
      i=$((i + 1))
    done
  fi
  [ "$rc" -eq 0 ] && rm -rf "$tmp"
  exit "$rc"
}

openfolder() {
  local d
  case "${1:-}" in
    rec) d="$(resolve_dir "${CAP_DIR:-}" VIDEOS Videos Recordings)" ;;
    *) d="$(resolve_dir "${CAP_DIR:-}" PICTURES Pictures Screenshots)" ;;
  esac
  exec xdg-open "$d"
}

case "$SUB" in
  shot) shot ;;
  editshot) editshot ;;
  editfinish) editfinish ;;
  colorpick) colorpick ;;
  recpath) recpath ;;
  recseg) recseg ;;
  recjoin) recjoin "$@" ;;
  open) openfolder "$@" ;;
  *) echo "uso: $0 shot|editshot|editfinish|colorpick|recpath|recseg|recjoin|open" >&2; exit 1 ;;
esac

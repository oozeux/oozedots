#!/usr/bin/env bash

# ── Módulo: emulate ──

EMU_CAP_KB="${OOZE_EMU_CAP_KB:-102400}"
EMU_SHIM_NAMES="sudo systemctl chsh usermod loginctl reboot shutdown poweroff pkill makepkg"
EMU_SHIM_IF_PRESENT="pacman paru yay cargo rustup cmake ninja make meson qmake qmake6 nix nix-shell uv pip pip3 npm fc-cache gsettings dconf update-desktop-database gtk-update-icon-cache hyprctl"
EMU_SHIM_ALWAYS_NETWORK="git curl wget"

emu_color() {
  if [ -t 1 ] && [ -z "${NO_COLOR:-}" ]; then printf '\033[%sm' "$1"; fi
}

emu_title() {
  printf '\n%s%s%s\n' "$(emu_color '1;36')" "$1" "$(emu_color 0)"
}

emu_line() {
  printf '  %s\n' "$1"
}

# ── Bloque: entorno aislado ──

emu_seed_repo() {
  mkdir -p "$2"
  (cd "$1" && tar --exclude=./.git --exclude=./OozeWalls -cf - .) | (cd "$2" && tar -xf -)
}

emu_items() {
  local src="$1"
  sed -n '/^config_items=(/,/^)/p' "$src/install-oozedots.sh" | grep -o '"[^"]*"' | tr -d '"' | sed 's#^#.config/#'
  printf '%s\n' \
    .config/swaync .config/swayosd .config/niri .config/mango .config/umbriel \
    .config/vesktop/themes .config/quickshell .config/fontconfig/conf.d .config/zsh \
    .config/systemd/user/tachidesk.service .zshrc \
    .local/bin/random-fastfetch .local/bin/oozeshell .local/bin/oozewalls .local/bin/oozewalls-gui \
    .local/bin/oozewalls-live .local/bin/oozeaudio .local/bin/cachyeac .local/bin/nix-rofi .local/bin/tachidesk \
    .local/share/oozeshell .local/share/oozewalls
}

emu_rewrite_links() {
  local root="$1" real_dot="$2" sbx_dot="$3" link target
  while IFS= read -r link; do
    target="$(readlink "$link")"
    case "$target" in
      "$real_dot"|"$real_dot"/*) ln -sfn "$sbx_dot${target#"$real_dot"}" "$link" ;;
    esac
  done < <(find "$root" -type l 2>/dev/null)
}

emu_copy_item() {
  local rel="$1" real_home="$2" sbx_home="$3"
  local real_dot="$real_home/dotfiles" sbx_dot="$sbx_home/dotfiles"
  local src="$real_home/$rel" dst="$sbx_home/$rel" target kb
  if [ ! -e "$src" ] && [ ! -L "$src" ]; then return 0; fi
  mkdir -p "$(dirname "$dst")"
  if [ -L "$src" ]; then
    target="$(readlink "$src")"
    case "$target" in
      "$real_dot"|"$real_dot"/*) target="$sbx_dot${target#"$real_dot"}" ;;
    esac
    ln -s "$target" "$dst"
    return 0
  fi
  kb="$(du -sk "$src" 2>/dev/null | awk '{print $1}')"
  if [ -d "$src" ] && [ "${kb:-0}" -gt "$EMU_CAP_KB" ]; then
    mkdir -p "$dst"
    return 0
  fi
  cp -a "$src" "$dst" 2>/dev/null || true
  if [ -d "$dst" ]; then emu_rewrite_links "$dst" "$real_dot" "$sbx_dot"; fi
}

emu_seed_home() {
  local src="$1" real_home="$2" sbx_home="$3" rel
  while IFS= read -r rel; do
    emu_copy_item "$rel" "$real_home" "$sbx_home"
  done < <(emu_items "$src" | sort -u)
}

emu_snapshot() {
  find "$1" -mindepth 1 -path "$1/dotfiles" -prune -o \( -type f -o -type l \) \
    -printf '%P\t%y\t%s\t%T@\t%l\n' 2>/dev/null | sort
}

# ── Bloque: comandos interceptados ──

emu_write_shim() {
  cat > "$1/_shim" << 'SHIM'
#!/usr/bin/env bash
name="$(basename "$0")"
shims="$(dirname "$0")"
log() { printf '%s\t%s\t%s\n' "$1" "$2" "${3:-0}" >> "$OOZE_EMU_LOG"; }
real() { PATH="$OOZE_EMU_REALPATH" command "$name" "$@"; }
appear() { [ -e "$shims/$1" ] || ln -s "$shims/_shim" "$shims/$1"; }
query() {
  local cmd="$1" op pkg
  shift
  op="${1:-}"
  pkg="${*: -1}"
  if [ "$cmd" = pacman ] && [ -f "$OOZE_EMU_ROOT/fake-installed" ] && grep -qxF "$pkg" "$OOZE_EMU_ROOT/fake-installed"; then
    case "$op" in
      -Qq) printf '%s\n' "$pkg"; exit 0 ;;
      -Q) printf '%s 99.0.0-1\n' "$pkg"; exit 0 ;;
      -Qi|-Qs|-Ql) printf 'Name : %s\n' "$pkg"; exit 0 ;;
    esac
  fi
  PATH="$OOZE_EMU_REALPATH" command "$cmd" "$@"
  exit $?
}
fake_install() {
  local p
  for p in "$@"; do
    printf '%s\n' "$p" >> "$OOZE_EMU_ROOT/fake-installed"
    case "$p" in
      cmake) appear cmake ;;
      ninja) appear ninja ;;
      base-devel) appear make; appear makepkg ;;
      meson) appear meson ;;
      rust|rustup) appear cargo; appear rustup ;;
      paru|paru-bin) appear paru ;;
      yay) appear yay ;;
      suwayomi-server-bin|tachidesk) appear tachidesk-server ;;
    esac
  done
}
is_query() {
  local a
  for a in "$@"; do
    case "$a" in
      -Q*|-Si|-Ss|-Sl|-Sg|-F*|-T|--version|-V) return 0 ;;
    esac
  done
  return 1
}
non_flags() {
  local a
  for a in "$@"; do case "$a" in -*) ;; *) printf '%s ' "$a" ;; esac; done
}
case "$name" in
  sudo)
    args=("$@")
    while [ "${#args[@]}" -gt 0 ]; do
      case "${args[0]}" in
        -n|-v|-k|-S|-E|-H|-b|-i|-s|--) args=("${args[@]:1}") ;;
        -u|-g|-p|-C) args=("${args[@]:2}") ;;
        *) break ;;
      esac
    done
    [ "${#args[@]}" -gt 0 ] || exit 0
    cmd="${args[0]}"
    rest=("${args[@]:1}")
    case "$cmd" in
      pacman|paru|yay)
        if is_query "${rest[@]}"; then query "$cmd" "${rest[@]}"; fi
        log "$cmd" "${rest[*]}" 1
        case " ${rest[*]} " in *" -S"*|*" -Sy"*) fake_install $(non_flags "${rest[@]}") ;; esac
        exit 0
        ;;
      *) log "$cmd" "${rest[*]:-}" 1; exit 0 ;;
    esac
    ;;
  pacman|paru|yay)
    if is_query "$@"; then query "$name" "$@"; fi
    log "$name" "$*" 0
    fake_install $(non_flags "$@")
    exit 0
    ;;
  systemctl)
    for a in "$@"; do
      case "$a" in
        is-active|is-enabled|is-failed|status|show|list-units|list-unit-files|cat) real "$@"; exit $? ;;
      esac
    done
    log systemctl "$*" 0
    exit 0
    ;;
  git)
    if [ "${1:-}" = "clone" ]; then
      log git "$*" 0
      last="${!#}"
      case "$last" in -*|*://*|git@*) ;; *) mkdir -p "$last" ;; esac
      exit 0
    fi
    real "$@"
    exit $?
    ;;
  curl|wget)
    case " $* " in
      *" /dev/null "*|*" -O- "*|*" --spider "*|*" -I "*|*" --head "*) real "$@"; exit $? ;;
    esac
    log "$name" "$*" 0
    exit 0
    ;;
  makepkg)
    log makepkg "$*" 0
    appear paru
    exit 0
    ;;
  cargo)
    if [ "${1:-}" = "--version" ] || [ "${1:-}" = "-V" ]; then echo "cargo (emulado)"; exit 0; fi
    log cargo "$*" 0
    exit 0
    ;;
  cmake|ninja|make|meson|qmake|qmake6|rustup|uv|pip|pip3|npm|nix|nix-shell)
    log "$name" "$*" 0
    exit 0
    ;;
  fc-cache|gsettings|dconf|update-desktop-database|gtk-update-icon-cache|hyprctl|chsh|usermod|loginctl|pkill)
    log "$name" "$*" 0
    exit 0
    ;;
  reboot|shutdown|poweroff)
    log "$name" "$*" 0
    exit 0
    ;;
  *)
    log "$name" "$*" 0
    exit 0
    ;;
esac
SHIM
  chmod +x "$1/_shim"
}

emu_write_shims() {
  local shims="$1" name
  emu_write_shim "$shims"
  for name in $EMU_SHIM_NAMES $EMU_SHIM_ALWAYS_NETWORK; do
    if [ "$name" = "makepkg" ] && ! PATH="$OOZE_EMU_REALPATH" command -v pacman >/dev/null 2>&1; then continue; fi
    ln -sf "$shims/_shim" "$shims/$name"
  done
  for name in $EMU_SHIM_IF_PRESENT; do
    if PATH="$OOZE_EMU_REALPATH" command -v "$name" >/dev/null 2>&1; then
      ln -sf "$shims/_shim" "$shims/$name"
    fi
  done
}

# ── Bloque: informe de acciones ──

emu_report_actions() {
  local log="$1"
  emu_title "Comandos que se habrían ejecutado (interceptados)"
  if [ ! -s "$log" ]; then
    emu_line "Ninguno: este sistema solo necesita enlaces y archivos."
    return 0
  fi
  awk -F'\t' '
    function add(kind, v,   k) {
      k = kind SUBSEP v
      if (k in seen) return
      seen[k] = 1
      cnt[kind]++
      list[kind] = list[kind] (list[kind] == "" ? "" : ", ") v
    }
    {
      cmd = $1; m = split($2, a, " ")
      if (cmd == "pacman") {
        sys = ($2 ~ /-S[a-z]*y/ && $2 ~ /-S[a-z]*u/)
        if (sys) add("sys", "actualizar el sistema (pacman -Syu)")
        else if ($2 ~ /-S/) for (i = 1; i <= m; i++) if (a[i] !~ /^-/) add("repo", a[i])
      } else if (cmd == "paru" || cmd == "yay") {
        if ($2 ~ /-S/) for (i = 1; i <= m; i++) if (a[i] !~ /^-/) add("aur", a[i])
      } else if (cmd == "systemctl") {
        add("svc", $2)
      } else if (cmd == "git") {
        for (i = 1; i <= m; i++) if (a[i] ~ /:\/\// || a[i] ~ /^git@/) add("clone", a[i])
      } else if (cmd == "curl" || cmd == "wget") {
        for (i = 1; i <= m; i++) if (a[i] ~ /^https?:\/\//) add("dl", a[i])
      } else if (cmd == "cargo" || cmd == "cmake" || cmd == "ninja" || cmd == "make" || cmd == "meson" || cmd == "makepkg" || cmd == "qmake" || cmd == "qmake6") {
        add("build", cmd)
      } else if (cmd == "reboot" || cmd == "shutdown" || cmd == "poweroff") {
        add("other", cmd " (bloqueado)")
      } else {
        add("other", substr(cmd " " $2, 1, 90))
      }
    }
    END {
      split("sys|repo|aur|svc|clone|dl|build|other", order, "|")
      title["sys"] = "Sistema"
      title["repo"] = "Paquetes de los repositorios oficiales"
      title["aur"] = "Paquetes del AUR"
      title["svc"] = "Servicios (systemctl)"
      title["clone"] = "Repositorios que se descargarían"
      title["dl"] = "Descargas"
      title["build"] = "Compilaciones"
      title["other"] = "Otros comandos"
      for (o = 1; o <= 8; o++) {
        k = order[o]
        if (cnt[k] > 0) printf "  %s (%d):\n    %s\n", title[k], cnt[k], list[k]
      }
    }
  ' "$log"
}

# ── Bloque: informe de archivos ──

emu_diff_lists() {
  awk -F'\t' '
    NR == FNR { before[$1] = $2 "\t" $3 "\t" $4 "\t" $5; next }
    {
      rest = $2 "\t" $3 "\t" $4 "\t" $5
      if (!($1 in before)) print "A\t" $2 "\t" $1 "\t" $5
      else {
        if (before[$1] != rest) print "M\t" $2 "\t" $1 "\t" $5
        delete before[$1]
      }
    }
    END { for (p in before) { split(before[p], b, "\t"); print "D\t" b[1] "\t" p "\t" b[4] } }
  ' "$1" "$2" | sort -t$'\t' -k3,3
}

emu_tilde() {
  case "$1" in
    "$EMU_REAL_HOME"/*) printf '~%s' "${1#"$EMU_REAL_HOME"}" ;;
    *) printf '%s' "$1" ;;
  esac
}

emu_report_links() {
  local listing="$1" real_home="$2" sbx_home="$3"
  local real_dot="$real_home/dotfiles" sbx_dot="$sbx_home/dotfiles"
  local path type size mtime target real_target new=0 repl=0 same=0 lines=() l
  while IFS=$'\t' read -r path type size mtime target; do
    [ "$type" = "l" ] || continue
    case "$path" in *.bak-*) continue ;; esac
    case "$target" in
      "$sbx_dot"|"$sbx_dot"/*) real_target="$real_dot${target#"$sbx_dot"}" ;;
      *) continue ;;
    esac
    if [ -L "$real_home/$path" ] && [ "$(readlink "$real_home/$path")" = "$real_target" ]; then
      same=$((same + 1))
    elif [ -L "$real_home/$path" ]; then
      repl=$((repl + 1))
      lines+=("↻ reemplaza el enlace   ~/$path  →  $(emu_tilde "$real_target")")
    elif [ -e "$real_home/$path" ]; then
      repl=$((repl + 1))
      lines+=("↻ respalda y reemplaza  ~/$path  →  $(emu_tilde "$real_target")")
    else
      new=$((new + 1))
      lines+=("✚ nuevo                 ~/$path  →  $(emu_tilde "$real_target")")
    fi
  done < "$listing"
  emu_title "Enlaces simbólicos"
  emu_line "$new nuevos · $repl reemplazados · $same ya estaban bien"
  for l in "${lines[@]:-}"; do
    if [ -n "$l" ]; then emu_line "$l"; fi
  done
  return 0
}

emu_report_files() {
  local changes="$1" real_home="$2" groups key a m d mark kind count
  emu_title "Archivos que se crearían o cambiarían en tu carpeta personal"
  groups="$(awk -F'\t' '
    function bakbase(path,   n, p, i, key, m) {
      n = split(path, p, "/"); key = ""
      for (i = 1; i <= n; i++) {
        if (match(p[i], /\.bak-[0-9]+-[0-9]+$/)) return key (i > 1 ? "/" : "") substr(p[i], 1, RSTART - 1)
        key = key (i > 1 ? "/" : "") p[i]
      }
      return ""
    }
    function covered(path,   n, p, i, key) {
      n = split(path, p, "/"); key = ""
      for (i = 1; i <= n; i++) {
        key = key (i > 1 ? "/" : "") p[i]
        if (key in bak) return 1
      }
      return 0
    }
    NR == FNR { if ($1 == "A") { b = bakbase($3); if (b != "") bak[b] = 1 } next }
    $2 != "l" {
      if ($1 == "D" && covered($3)) next
      n = split($3, p, "/"); key = ""; found = 0
      for (i = 1; i <= n; i++) {
        key = key (i > 1 ? "/" : "") p[i]
        if (p[i] ~ /\.bak-[0-9]+-[0-9]+$/) { found = 1; break }
      }
      if (!found) { if (n > 3) key = p[1] "/" p[2] "/" p[3]; else key = $3 }
      c[$1 "\t" key]++
    }
    END { for (k in c) print k "\t" c[k] }
  ' "$changes" "$changes" | sort -t$'\t' -k2,2)"
  if [ -z "$groups" ]; then
    emu_line "Ninguno."
    return 0
  fi
  declare -A add=() mod=() del=()
  while IFS=$'\t' read -r kind key count; do
    case "$kind" in
      A) add["$key"]=$count ;;
      M) mod["$key"]=$count ;;
      D) del["$key"]=$count ;;
    esac
  done <<< "$groups"
  local keys
  keys="$(printf '%s\n' "${!add[@]}" "${!mod[@]}" "${!del[@]}" | sort -u)"
  while IFS= read -r key; do
    [ -n "$key" ] || continue
    a="${add[$key]:-0}"; m="${mod[$key]:-0}"; d="${del[$key]:-0}"
    case "$key" in
      *.bak-*) mark="⎘ respaldo" ;;
      *) if [ -e "$real_home/$key" ] || [ -L "$real_home/$key" ]; then mark="~ modifica"; else mark="✚ nuevo"; fi ;;
    esac
    emu_line "$(printf '%-11s ~/%s   (+%s ~%s -%s)' "$mark" "$key" "$a" "$m" "$d")"
  done <<< "$keys"
}

emu_report_repo() {
  local src="$1" sbx_dot="$2" lines
  emu_title "Cambios que el instalador haría DENTRO del repositorio de dotfiles"
  lines="$(diff -rq -x .git -x OozeWalls -x OozeShell "$src" "$sbx_dot" 2>/dev/null || true)"
  if [ -z "$lines" ]; then
    emu_line "Ninguno."
    return 0
  fi
  local line f shown=0
  while IFS= read -r line; do
    case "$line" in
      "Files "*" differ")
        f="${line#Files }"; f="${f%% and *}"
        emu_line "~ modifica  ${f#"$src"/}"
        if [ "$shown" -lt 4 ]; then
          diff -u "$f" "${f/#$src/$sbx_dot}" 2>/dev/null | sed -n '3,14p' | sed 's/^/        /'
          shown=$((shown + 1))
        fi
        ;;
      "Only in $sbx_dot"*) f="${line#Only in }"; f="${f/: //}"; emu_line "✚ crea       ${f#"$sbx_dot"/}" ;;
      "Only in $src"*) f="${line#Only in }"; f="${f/: //}"; emu_line "✖ borra      ${f#"$src"/}" ;;
    esac
  done <<< "$lines"
}

emu_report() {
  local src="$1" real_home="$2" sbx_home="$3" root="$4" rc="$5" changes
  changes="$root/changes.lst"
  EMU_REAL_HOME="$real_home"
  emu_diff_lists "$root/before.lst" "$root/after.lst" > "$changes"
  printf '\n%s══════════ RESULTADO DE LA EMULACIÓN ══════════%s\n' "$(emu_color '1;32')" "$(emu_color 0)"
  emu_report_actions "$root/actions.log"
  emu_report_links "$root/after.lst" "$real_home" "$sbx_home"
  emu_report_files "$changes" "$real_home"
  emu_report_repo "$src" "$sbx_home/dotfiles"
  printf '\n'
  if [ "$rc" -eq 0 ]; then
    printf '%s✓ Emulación completa. No se cambió nada en tu equipo.%s\n' "$(emu_color '1;32')" "$(emu_color 0)"
  else
    printf '%s✗ La emulación se detuvo con el código %s: la instalación real fallaría en el mismo punto.%s\n' "$(emu_color '1;31')" "$rc" "$(emu_color 0)"
    printf '  Nada se cambió en tu equipo.\n'
  fi
}

# ── Bloque: punto de entrada ──

emu_cleanup() {
  local root="$1"
  case "$root" in
    */oozedots-emu.*) [ -d "$root" ] && rm -rf "$root" ;;
  esac
  return 0
}

emulate_run() {
  set +e
  local script="$1" src real_home real_path root sbx_home rc=0 a
  shift
  local args=()
  for a in "$@"; do
    if [ "$a" != "--emulate" ]; then args+=("$a"); fi
  done
  src="$(cd "$(dirname "$script")" && pwd -P)"
  real_home="$HOME"
  real_path="$PATH"
  root="$(mktemp -d "${TMPDIR:-/tmp}/oozedots-emu.XXXXXX")"
  sbx_home="$root/home"
  mkdir -p "$sbx_home" "$root/shims"
  : > "$root/actions.log"
  if [ -z "${OOZE_EMU_KEEP:-}" ]; then trap 'emu_cleanup "$root"' EXIT; fi

  printf '%sMODO EMULACIÓN%s: el instalador corre completo dentro de una copia aislada;\n' "$(emu_color '1;33')" "$(emu_color 0)"
  printf 'los comandos peligrosos (sudo, pacman, systemctl, git clone…) se interceptan.\n'
  printf 'Tu carpeta personal y tu sistema no se tocan.\n\n'

  export OOZE_EMU_REALPATH="$real_path"
  emu_seed_repo "$src" "$sbx_home/dotfiles"
  emu_seed_home "$src" "$real_home" "$sbx_home"
  emu_write_shims "$root/shims"
  emu_snapshot "$sbx_home" > "$root/before.lst"

  env -u XDG_CONFIG_HOME -u XDG_DATA_HOME -u XDG_STATE_HOME -u XDG_CACHE_HOME \
    HOME="$sbx_home" PATH="$root/shims:$real_path" \
    OOZE_EMULATING=1 OOZE_EMU_ROOT="$root" OOZE_EMU_LOG="$root/actions.log" \
    OOZE_EMU_REALPATH="$real_path" OOZE_REAL_HOME="$real_home" \
    bash "$sbx_home/dotfiles/install-oozedots.sh" ${args[@]+"${args[@]}"}
  rc=$?

  emu_snapshot "$sbx_home" > "$root/after.lst"
  emu_report "$src" "$real_home" "$sbx_home" "$root" "$rc"
  if [ -n "${OOZE_EMU_KEEP:-}" ]; then printf '  Entorno conservado en: %s\n' "$root"; fi
  exit "$rc"
}

# ── Bloque: ajustes dentro del entorno aislado ──

emu_note() {
  ui_more "[SIMULADO] $*"
}

emu_hooks() {
  sudo_keepalive_start() { :; }

  install_oozeaudio() {
    $OPT_OOZEAUDIO || return 0
    ui_task "Instalando OozeAudio desde $OOZEAUDIO_REPO"
    emu_note "se instalaría el daemon de audio (NixOS: desde su flake, con la app gráfica; otros sistemas: se compila con make)"
    OOZEAUDIO_OK=true
  }

  install_oozewalls() {
    $OPT_OOZEWALLS || return 0
    ui_task "Compilando el motor OozeWalls"
    emu_note "se descargaría desde $OOZEWALLS_REPO y se compilaría con cargo"
    OOZEWALLS_OK=true
  }

  install_oozelogin() {
    $OPT_OOZELOGIN || return 0
    ui_task "Instalando OozeLogin"
    emu_note "se descargaría, se instalaría y se activaría greetd"
    OOZELOGIN_OK=true
  }

  build_native() {
    local script
    script="$(oozeshell_tools)/build-native.sh"
    if [ ! -f "$script" ]; then
      ui_info "Esta versión de OozeShell no trae módulo nativo; se omite."
      return 0
    fi
    emu_note "se compilaría el núcleo nativo con cmake"
    NATIVE_OK=true
  }
}

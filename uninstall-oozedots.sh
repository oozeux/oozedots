#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd -P)"
DOTFILES="${DOTFILES:-$HOME/dotfiles}"
DRY_RUN=false
ASSUME_YES=false
RESTORE=false
OOZEWALLS=false
KEEP_OOZEAUDIO=false
REMOVED=0
SKIPPED=0
RESTORED=0

usage() {
  cat <<'EOF'
Uso: ./uninstall-oozedots.sh [opciones]

  -y, --yes       no pregunta antes de empezar
  --dry-run       muestra lo que haría sin cambiar nada
  --restore       recupera el respaldo *.bak-<fecha> más reciente de cada enlace
  --oozewalls     elimina también OozeWalls
  --keep-oozeaudio  conserva el daemon OozeAudio (por defecto se elimina)
  -h, --help      muestra esta ayuda

Solo se quitan enlaces que apunten a ~/dotfiles. El repositorio, los respaldos
y los datos de ~/.local/share/oozeshell no se tocan. Del daemon OozeAudio se
quitan el binario, su lanzador y el paquete de nix; se conservan audio.toml y
los ajustes del ecualizador.

Variables: OOZE_UI=rich|vt|ascii|plain fuerza el aspecto; NO_COLOR quita los colores.
EOF
}

while [ "$#" -gt 0 ]; do
  case "$1" in
    -y|--yes) ASSUME_YES=true ;;
    --dry-run) DRY_RUN=true ;;
    --restore) RESTORE=true ;;
    --oozewalls) OOZEWALLS=true ;;
    --keep-oozeaudio) KEEP_OOZEAUDIO=true ;;
    -h|--help) usage; exit 0 ;;
    *) printf 'Opción desconocida: %s\n\n' "$1" >&2; usage >&2; exit 1 ;;
  esac
  shift
done

if [ "$(id -u)" -eq 0 ]; then
  printf 'Ejecútalo como usuario normal, sin sudo.\n' >&2
  exit 1
fi

if [ ! -d "$DOTFILES" ]; then
  printf 'No existe %s. Usa DOTFILES=/ruta ./uninstall-oozedots.sh\n' "$DOTFILES" >&2
  exit 1
fi

# ── Interfaz ──
UI_LIB=""
for candidate in "$SCRIPT_DIR/lib/ui.sh" "$DOTFILES/lib/ui.sh"; do
  if [ -r "$candidate" ]; then UI_LIB="$candidate"; break; fi
done
if [ -z "$UI_LIB" ]; then
  printf 'Falta lib/ui.sh. Actualiza los dotfiles (git pull) y vuelve a ejecutarlo.\n' >&2
  exit 1
fi
source "$UI_LIB"
trap 'ui_restore' EXIT
trap 'exit 130' INT

# ── Lista de enlaces ──
config_items=(
  alacritty cava dolphin fastfetch foot ghostty hypr kitty matugen nvim
  quickshell rofi wezterm yazi waybar starship.toml
  swaync swayosd niri mango umbriel
)

targets=()
for item in "${config_items[@]}"; do
  targets+=("$HOME/.config/$item")
done
targets+=(
  "$HOME/.config/vesktop/themes"
  "$HOME/.zshrc"
  "$HOME/.local/bin/random-fastfetch"
  "$HOME/.local/bin/nix-rofi"
  "$HOME/.local/bin/oozeshell"
  "$HOME/.local/bin/cachyeac"
  "$HOME/.config/zsh/cachyos-eac.zsh"
)

if $DRY_RUN; then
  L_DEL="quitaría"
  L_RES="restauraría"
else
  L_DEL="quitado"
  L_RES="restaurado"
fi

run() {
  if ! $DRY_RUN; then
    "$@"
  fi
}

points_to_dotfiles() {
  local link="$1" dest
  dest="$(readlink "$link")"
  case "$dest" in
    "$DOTFILES"/*) return 0 ;;
  esac
  dest="$(readlink -f "$link" 2>/dev/null || true)"
  case "$dest" in
    "$DOTFILES"/*) return 0 ;;
  esac
  return 1
}

latest_backup() {
  local target="$1" b
  for b in "$target".bak-*; do
    if [ -e "$b" ] || [ -L "$b" ]; then
      printf '%s\n' "$b"
    fi
  done | sort | tail -n 1
}

remove_link() {
  local target="$1" backup

  if [ ! -L "$target" ]; then
    if [ -e "$target" ]; then
      ui_warn "omitido (no es un enlace): $target"
      SKIPPED=$((SKIPPED + 1))
    fi
    return 0
  fi

  if ! points_to_dotfiles "$target"; then
    ui_warn "omitido (apunta a otro sitio): $target"
    SKIPPED=$((SKIPPED + 1))
    return 0
  fi

  run rm "$target"
  ui_ok "$L_DEL: $target"
  REMOVED=$((REMOVED + 1))

  if $RESTORE; then
    backup="$(latest_backup "$target")"
    if [ -n "$backup" ]; then
      run mv "$backup" "$target"
      ui_ok "$L_RES: $backup"
      RESTORED=$((RESTORED + 1))
    fi
  fi
}

remove_oozewalls() {
  local name path dir
  for name in oozewalls oozewalls-gui oozewalls-live; do
    path="$HOME/.local/bin/$name"
    if [ -e "$path" ] || [ -L "$path" ]; then
      run rm -f "$path"
      ui_ok "$L_DEL: $path"
    fi
  done
  dir="${XDG_DATA_HOME:-$HOME/.local/share}/oozewalls"
  if [ -d "$dir" ]; then
    run rm -rf "$dir"
    ui_ok "$L_DEL: $dir"
  fi
}

oozeaudio_script() {
  local candidate
  for candidate in \
    "$DOTFILES/.config/quickshell/OozeShell/Tools/oozeaudio-install.sh" \
    "$HOME/.config/quickshell/OozeShell/Tools/oozeaudio-install.sh" \
    "$HOME/.config/quickshell/oozeshell/Tools/oozeaudio-install.sh"; do
    if [ -f "$candidate" ]; then
      printf '%s\n' "$candidate"
      return 0
    fi
  done
  return 1
}

remove_oozeaudio() {
  local script line args=(remove)
  if ! script="$(oozeaudio_script)"; then
    ui_warn "omitido: no encuentro oozeaudio-install.sh"
    return 0
  fi
  if $DRY_RUN; then args+=(--dry-run); fi
  while IFS= read -r line; do
    case "$line" in
      quit*) ui_ok "$line" ;;
      aviso*) ui_warn "${line#aviso: }" ;;
      *) ui_info "$line" ;;
    esac
  done < <(bash "$script" "${args[@]}" 2>&1 || true)
}

# ── Confirmación ──
ui_hero "OOZEDOTS" "Desinstalador $G_SEP Hyprland + OozeShell" red
if $DRY_RUN; then MODE_LABEL="Simulación (no cambia nada)"; else MODE_LABEL="Real"; fi
ui_box "$C_CYAN" "Qué va a pasar" \
  "Se quitan solo los enlaces que apuntan a ${DOTFILES/#$HOME/\~}." \
  "El repositorio, los respaldos y OozeShell no se tocan." \
  "El daemon OozeAudio se elimina; audio.toml y el ecualizador se conservan."
printf '\n'
ui_row "Modo" "$MODE_LABEL"
ui_row "Restaurar respaldos" "$(ui_yn "$RESTORE")"
ui_row "Quitar OozeWalls" "$(ui_yn "$OOZEWALLS")"
if $KEEP_OOZEAUDIO; then OOZEAUDIO_LABEL=false; else OOZEAUDIO_LABEL=true; fi
ui_row "Quitar OozeAudio (daemon)" "$(ui_yn "$OOZEAUDIO_LABEL")"

if ! $ASSUME_YES && ! $DRY_RUN; then
  if [ ! -t 0 ]; then
    printf 'Sin terminal interactiva: usa -y para continuar.\n' >&2
    exit 1
  fi
  if ! ask_yes_no "¿Quitar los enlaces ahora?" n "Cada enlace se comprueba antes de quitarlo."; then
    ui_info "Cancelado. No se cambió nada."
    exit 0
  fi
fi

# ── OozeAudio ──
if ! $KEEP_OOZEAUDIO; then
  ui_title "OozeAudio"
  remove_oozeaudio
fi

# ── Enlaces ──
ui_title "Enlaces"
for target in "${targets[@]}"; do
  remove_link "$target"
done

if $OOZEWALLS; then
  ui_title "OozeWalls"
  remove_oozewalls
fi

# ── Resumen ──
ui_rule
printf '\n'
ui_row "Enlaces quitados" "$REMOVED"
ui_row "Omitidos" "$SKIPPED"
if $RESTORE; then
  ui_row "Respaldos restaurados" "$RESTORED"
fi
printf '\n'
if $DRY_RUN; then
  ui_warn "Fue una simulación: no se cambió nada."
elif [ "$SKIPPED" -gt 0 ]; then
  ui_ok "Listo. Los omitidos no eran enlaces tuyos de los dotfiles."
else
  ui_ok "Listo."
fi
printf '\n'

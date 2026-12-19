#!/usr/bin/env bash

set -Eeuo pipefail

# ── Entrada principal: TUI ──
if [ "$#" -eq 0 ] && [ -t 0 ] && [ -t 1 ] && [ -z "${OOZE_NO_TUI:-}" ] && [ -x "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/oozedots" ]; then
  exec "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/oozedots" instalar
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"

# ── Emulación ──
if [ -z "${OOZE_EMULATING:-}" ]; then
  for _arg in "$@"; do
    if [ "$_arg" = "--emulate" ]; then
      . "$SCRIPT_DIR/lib/emulate.sh"
      emulate_run "${BASH_SOURCE[0]}" "$@"
    fi
  done
fi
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
OOZEAUDIO_OK=false
NATIVE_PREFIX="$HOME/.local/share/oozeshell/qml"
AUR_HELPER=""
FAILED=()

ASSUME_YES=false
DRY_RUN=false
QUICK=false
SYSTEM_KIND="other"
SYSTEM_LABEL=""
MIN_FREE_KB=6291456
ZIP_FILE="$DOTFILES/OozeShell.zip"
OOZEWALLS_REPO="https://github.com/oozeux/oozewalls"
OOZEAUDIO_REPO="https://github.com/oozeux/oozeaudio"
OOZEWALLS_SRC="${XDG_DATA_HOME:-$HOME/.local/share}/oozewalls/src"
STATE_FILE="${XDG_DATA_HOME:-$HOME/.local/share}/oozeshell/update-state"
TERMS_SELECTED=()
SEL_DEV=()
SEL_GAMING=()
SEL_UTIL=()
CONFLICT_CHOICE=""
CONFLICT_POLICY="ask"
OPT_PARU=false
OPT_UPDATE=false
OPT_SERVICES=false
OPT_WAYBAR=false
OPT_SUWAYOMI=false
OPT_SUWAYOMI_START=false
OPT_NATIVE=false
OPT_OOZEWALLS=false
OPT_OOZEAUDIO=true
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
UI_LIB="$SCRIPT_DIR/lib/ui.sh"
if [ ! -r "$UI_LIB" ]; then
  printf 'Falta %s. Descarga de nuevo los dotfiles completos (git pull) y vuelve a ejecutarlo.\n' "$UI_LIB" >&2
  exit 1
fi
source "$UI_LIB"

# ── Catálogo de programas ──
CATALOG_LIB="$SCRIPT_DIR/lib/catalog.sh"
if [ ! -r "$CATALOG_LIB" ]; then
  printf 'Falta %s. Descarga de nuevo los dotfiles completos (git pull) y vuelve a ejecutarlo.\n' "$CATALOG_LIB" >&2
  exit 1
fi
source "$CATALOG_LIB"

# ── Cuestionario ──
show_about() {
  ui_phase "Qué incluye" "INCLUYE"
  ui_intro \
    "• Instala tu escritorio: Hyprland (ventanas) y OozeShell (barra, lanzador, notificaciones...)." \
    "• Enlaza tus configuraciones desde ~/dotfiles: no copia ni borra tus archivos." \
    "• OozeShell: se descomprime OozeShell.zip en ~/dotfiles/.config/quickshell." \
    "• Opcional: terminales, herramientas de desarrollo, juegos y utilidades (tú eliges)." \
    "• Opcional: núcleo nativo (C++) y motor de fondos OozeWalls (Rust)." \
    "• En Arch y CachyOS instala los programas solo. En NixOS solo enlaza y deja la lista" \
    "  de dependencias en NixOSInstallation.md." \
    "• Nada se borra: lo que ya exista se respalda como nombre.bak-<fecha>."
}

on_exit() {
  if [ -n "$SUDO_PID" ]; then kill "$SUDO_PID" 2>/dev/null || true; fi
  ui_restore
}
on_error() {
  local code="$1" line="$2"
  [ "$BASHPID" = "$$" ] || return 0
  ui_restore
  echo
  ui_err "El instalador se detuvo por un error (código $code, línea $line)."
  ui_more "No se borró nada tuyo. Puedes volver a ejecutarlo: omite lo que ya está instalado."
  ui_more "Si el problema se repite, mira DotDocs/Problemas.md."
}
trap on_exit EXIT
trap 'on_error $? $LINENO' ERR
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
  if ! sudo -n true 2>/dev/null; then
    ui_info "Ahora te pedirá tu contraseña de usuario (la misma con la que inicias sesión)."
    ui_more "Al escribirla no se ve nada en pantalla, ni asteriscos: es normal. Escríbela y pulsa Enter."
  fi
  if ! sudo -v; then
    ui_err "No se obtuvieron permisos de administrador."
    ui_more "Revisa que la contraseña sea correcta y que tu usuario pueda usar sudo (grupo wheel)."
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

sync_oozewalls() {
  local tmp
  command -v git >/dev/null 2>&1 || return 1
  tmp="$(mktemp -d)" || return 1
  if ! GIT_TERMINAL_PROMPT=0 git clone --quiet --depth 1 "$OOZEWALLS_REPO" "$tmp/src"; then
    rm -rf "$tmp"
    return 1
  fi
  mkdir -p "$OOZEWALLS_SRC"
  find "$OOZEWALLS_SRC" -mindepth 1 -maxdepth 1 ! -name target -exec rm -rf {} +
  cp -a "$tmp/src/." "$OOZEWALLS_SRC/"
  rm -rf "$tmp"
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

# ── OozeAudio ──
install_oozeaudio() {
  local script
  script="$(oozeshell_tools)/oozeaudio-install.sh"
  if ! $OPT_OOZEAUDIO; then
    return 0
  fi
  ui_task "Instalando OozeAudio desde $OOZEAUDIO_REPO"
  if [ ! -f "$script" ]; then
    ui_warn "Esta versión de OozeShell no trae oozeaudio-install.sh."
    FAILED+=("oozeaudio (sin instalador)")
    return 0
  fi
  if $IS_ARCH; then install_pkgs base-devel pkgconf pipewire git; fi
  if OOZEAUDIO_REPO="$OOZEAUDIO_REPO" bash "$script" install; then
    OOZEAUDIO_OK=true
    ui_ok "OozeAudio instalado: $(bash "$script" detect)"
  else
    ui_warn "OozeAudio no se instaló: Ajustes -> OozeAudio y el ecualizador mostrarán un error."
    ui_more "Reintenta con:  bash $script install   (o con el botón «Instalar OozeAudio» en Ajustes -> OozeAudio)"
    FAILED+=("oozeaudio")
  fi
  return 0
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
  ui_task "Compilando el motor OozeWalls"

  if $IS_ARCH; then
    install_pkgs git base-devel pkgconf mpv wayland libxkbcommon libxkbcommon-x11 libxcb mesa libglvnd \
      fontconfig freetype2 libx11 libxcursor libxrandr libxi desktop-file-utils \
      xdg-desktop-portal xdg-desktop-portal-gtk
    if ! ensure_rust; then
      ui_warn "No se pudo dejar Rust listo (pacman y rustup fallaron)."
      ui_more "Prueba a mano:  sudo pacman -Syu rust   (o: rustup default stable)"
      FAILED+=("oozewalls (rust)")
      return 0
    fi
  fi

  ui_task "Descargando OozeWalls desde $OOZEWALLS_REPO"
  if ! sync_oozewalls; then
    ui_warn "No se pudo descargar OozeWalls (¿hay conexión y está instalado 'git'?)."
    FAILED+=("oozewalls (descarga)")
    return 0
  fi
  dir="$(oozewalls_root)"
  if [ ! -f "$dir/install.sh" ]; then
    ui_warn "El repositorio de OozeWalls no trae install.sh."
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
    state_set oozewalls_commit "$(git -C "$OOZEWALLS_SRC" rev-parse HEAD)"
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

enable_greetd() {
  local alias_target
  if ! grep -qs 'oozelogin' /etc/greetd/config.toml 2>/dev/null; then
    ui_warn "/etc/greetd/config.toml no apunta a OozeLogin."
    return 1
  fi
  sudo systemctl enable --force greetd.service || return 1
  if ! systemctl is-enabled greetd.service >/dev/null 2>&1; then
    ui_warn "greetd.service no quedó activado."
    return 1
  fi
  alias_target="$(readlink -f /etc/systemd/system/display-manager.service 2>/dev/null || true)"
  case "$alias_target" in
    */greetd.service) ui_ok "display-manager.service apunta a greetd" ;;
    *) ui_warn "display-manager.service apunta a: ${alias_target:-nada}. Revisa con: systemctl status display-manager" ;;
  esac
  return 0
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

  ui_task "Instalando dependencias de OozeLogin"
  install_pkgs greetd greetd-tuigreet polkit python curl procps-ng qt6-wayland make hyprland
  install_first quickshell quickshell-git

  ui_task "Instalando OozeLogin (teclado: $OOZELOGIN_LAYOUTS)"
  if sudo bash "$OOZELOGIN_SRC/install.sh" --compositor hyprland --layouts "$OOZELOGIN_LAYOUTS" --sync; then
    ok=true
  fi

  if $ok; then
    enable_greetd || ok=false
  fi

  if $ok; then
    OOZELOGIN_OK=true
    ui_ok "OozeLogin instalado; greetd quedó activado para el próximo arranque"
  else
    ui_warn "OozeLogin no quedó completo. Reintenta con:  sudo bash $OOZELOGIN_SRC/install.sh --compositor hyprland --layouts $OOZELOGIN_LAYOUTS --sync --enable"
    ui_more "y luego:  sudo systemctl enable --force greetd.service"
    FAILED+=("oozelogin (instalación)")
  fi
  return 0
}

# ── CachyOS ──
distro_field() {
  [ -r /etc/os-release ] || return 0
  ( . /etc/os-release; eval "printf '%s' \"\${$1:-}\"" )
}

is_cachyos() {
  local id like host
  id="$(distro_field ID)"
  like="$(distro_field ID_LIKE)"
  case " $id $like " in *" cachyos "*) return 0 ;; esac
  [ -e /etc/cachyos-release ] && return 0
  if command -v pacman >/dev/null 2>&1 && pacman -Qq cachyos-settings >/dev/null 2>&1; then return 0; fi
  host="$(hostname 2>/dev/null || cat /etc/hostname 2>/dev/null || true)"
  [ "$host" = "cachyos" ]
}

is_arch_family() {
  local id like
  command -v pacman >/dev/null 2>&1 || return 1
  [ -f /etc/arch-release ] && return 0
  id="$(distro_field ID)"
  like="$(distro_field ID_LIKE)"
  case " $id $like " in *" arch "*|*" cachyos "*|*" endeavouros "*|*" manjaro "*) return 0 ;; esac
  is_cachyos
}

cachyos_host_tip() {
  local host
  is_cachyos || return 0
  host="$(hostname 2>/dev/null || true)"
  if [ "$host" != "cachyos" ]; then
    ui_info "Recomendación: en instalaciones nuevas de CachyOS deja el nombre del equipo (host) como 'cachyos'."
    ui_more "Así el instalador reconoce la distro sin dudas. Tu host actual: ${host:-desconocido}."
    ui_more "Para cambiarlo:  sudo hostnamectl set-hostname cachyos"
  else
    ui_ok "Host 'cachyos': la distro se detecta sin ambigüedad"
  fi
}

setup_icon_theme() {
  local theme="" t f d
  for t in Papirus-Dark Papirus Adwaita; do
    if [ -d "/usr/share/icons/$t" ]; then theme="$t"; break; fi
  done
  if [ -z "$theme" ]; then
    ui_warn "No hay ningún tema de iconos instalado (Papirus o Adwaita); las apps pueden verse sin icono."
    return 0
  fi
  for d in gtk-3.0 gtk-4.0; do
    f="$HOME/.config/$d/settings.ini"
    mkdir -p "$(dirname "$f")"
    if [ ! -f "$f" ]; then
      printf '[Settings]\ngtk-icon-theme-name=%s\n' "$theme" > "$f"
    elif ! grep -q '^gtk-icon-theme-name=' "$f"; then
      if grep -q '^\[Settings\]' "$f"; then
        sed -i "/^\[Settings\]/a gtk-icon-theme-name=$theme" "$f"
      else
        printf '\n[Settings]\ngtk-icon-theme-name=%s\n' "$theme" >> "$f"
      fi
    fi
  done
  f="$HOME/.config/qt6ct/qt6ct.conf"
  mkdir -p "$(dirname "$f")"
  if [ ! -f "$f" ]; then
    printf '[Appearance]\nicon_theme=%s\n' "$theme" > "$f"
  elif ! grep -q '^icon_theme=' "$f"; then
    if grep -q '^\[Appearance\]' "$f"; then
      sed -i "/^\[Appearance\]/a icon_theme=$theme" "$f"
    else
      printf '\n[Appearance]\nicon_theme=%s\n' "$theme" >> "$f"
    fi
  fi
  ui_ok "Tema de iconos configurado: $theme"
}

# ── Sistema y comprobaciones previas ──
is_nixos() {
  [ -e /etc/NIXOS ] && return 0
  [ "$(distro_field ID)" = "nixos" ]
}

detect_system() {
  if is_arch_family; then
    SYSTEM_KIND="arch"
    IS_ARCH=true
    if is_cachyos; then SYSTEM_LABEL="CachyOS (base Arch)"; else SYSTEM_LABEL="Arch Linux"; fi
    ui_ok "Sistema detectado: $SYSTEM_LABEL"
    cachyos_host_tip
  elif is_nixos; then
    SYSTEM_KIND="nixos"
    SYSTEM_LABEL="NixOS"
    ui_ok "Sistema detectado: NixOS"
    ui_info "En NixOS no se instalan paquetes: se enlazan las configuraciones y la lista"
    ui_more "de dependencias queda en $NIXOS_MD."
  else
    SYSTEM_KIND="other"
    SYSTEM_LABEL="$(distro_field PRETTY_NAME)"
    ui_warn "Tu sistema (${SYSTEM_LABEL:-desconocido}) no está soportado por el instalador automático."
    ui_more "Solo Arch, CachyOS y NixOS están probados."
    ui_more "Puedo enlazar tus configuraciones sin instalar ningún programa; las dependencias"
    ui_more "tendrás que instalarlas a mano siguiendo la lista de $NIXOS_MD."
    if ! ask_yes_no "¿Continuar solo con los enlaces de configuración?" n \
      "No se instalará ningún programa y el escritorio puede no arrancar sin sus dependencias."; then
      ui_info "Cancelado. No se cambió nada."
      exit 0
    fi
    SYSTEM_LABEL="${SYSTEM_LABEL:-Otra distro} (solo enlaces)"
  fi
}

ensure_dotfiles() {
  if [ -d "$DOTFILES" ]; then
    ui_ok "Carpeta de dotfiles encontrada: $DOTFILES"
    return 0
  fi
  if [ -f "$SCRIPT_DIR/OozeShell.zip" ] && [ -f "$SCRIPT_DIR/install-oozedots.sh" ]; then
    ui_warn "Esta carpeta está en $SCRIPT_DIR, pero el instalador espera encontrarla en $DOTFILES."
    if $DRY_RUN; then
      ui_info "Modo prueba: no se crea el acceso directo. Ejecuta sin --dry-run para continuar."
      exit 0
    fi
    if ask_yes_no "¿Creo un acceso directo en $DOTFILES que apunte a esta carpeta?" y \
      "No mueve ni copia nada: solo crea un enlace, así no tienes que escribir comandos."; then
      ln -s "$SCRIPT_DIR" "$DOTFILES"
      ui_ok "Listo: $DOTFILES -> $SCRIPT_DIR"
      return 0
    fi
  fi
  ui_err "No se encontró la carpeta de los dotfiles: $DOTFILES"
  ui_more "El instalador necesita que los dotfiles estén en esa ruta. Descárgalos con:"
  ui_more "  git clone https://github.com/oozeux/oozedots.git ~/dotfiles"
  ui_more "y vuelve a ejecutar:  bash ~/dotfiles/install-oozedots.sh"
  exit 1
}

check_internet() {
  if command -v curl >/dev/null 2>&1; then
    curl -fsS --max-time 8 -o /dev/null https://archlinux.org 2>/dev/null
  elif command -v ping >/dev/null 2>&1; then
    ping -c1 -W3 1.1.1.1 >/dev/null 2>&1
  else
    return 0
  fi
}

preflight_checks() {
  local avail_kb
  if $IS_ARCH; then
    if ! command -v sudo >/dev/null 2>&1; then
      ui_err "Falta 'sudo', que el instalador usa para instalar programas."
      ui_more "Entra como administrador (root) e instálalo con:  pacman -S sudo"
      ui_more "Después añade tu usuario al grupo wheel y vuelve a ejecutar el instalador."
      exit 1
    fi
    if check_internet; then
      ui_ok "Conexión a internet disponible"
    else
      ui_warn "No hay conexión a internet."
      ui_more "Conéctate a una red (Wi-Fi o cable) y vuelve a ejecutar el instalador."
      if $DRY_RUN || [ -n "${OOZE_EMULATING:-}" ]; then
        ui_more "Modo prueba o emulación: no se descarga nada, se continúa."
      elif ! ask_yes_no "¿Continuar de todos modos?" n \
        "Sin internet la instalación fallará al descargar los programas."; then
        ui_info "Cancelado. No se cambió nada."
        exit 1
      fi
    fi
  fi
  avail_kb="$(df -Pk "$HOME" 2>/dev/null | awk 'NR==2 {print $4}')"
  if [[ "$avail_kb" =~ ^[0-9]+$ ]]; then
    if [ "$avail_kb" -lt "$MIN_FREE_KB" ]; then
      ui_warn "Poco espacio libre: $((avail_kb / 1048576)) GB (se recomiendan al menos $((MIN_FREE_KB / 1048576)) GB)."
      if ! $DRY_RUN && ! ask_yes_no "¿Continuar de todos modos?" n \
        "Si el disco se llena a mitad de la instalación, quedará incompleta."; then
        ui_info "Cancelado. No se cambió nada."
        exit 1
      fi
    else
      ui_ok "Espacio libre suficiente: $((avail_kb / 1048576)) GB"
    fi
  fi
}

# ── Conflictos y modo prueba ──
list_config_items() {
  sed -n '/^config_items=(/,/^)/p' "${BASH_SOURCE[0]}" | grep -o '"[^"]*"' | tr -d '"'
}

show_conflicts() {
  local item target src found=false
  ui_task "Configuraciones que ya existen en tu equipo y NO son enlaces a los dotfiles:"
  while IFS= read -r item; do
    target="$HOME/.config/$item"
    src="$DOTFILES/.config/$item"
    if [ -e "$target" ] || [ -L "$target" ]; then
      if [ -L "$target" ] && [ "$(readlink "$target")" = "$src" ]; then continue; fi
      found=true
      ui_more "$target  ->  política elegida: $CONFLICT_CHOICE"
    fi
  done < <(list_config_items)
  target="$HOME/.zshrc"
  if [ -e "$target" ] || [ -L "$target" ]; then
    if ! { [ -L "$target" ] && [ "$(readlink "$target")" = "$DOTFILES/.zshrc" ]; }; then
      found=true
      ui_more "$target  ->  política elegida: $CONFLICT_CHOICE"
    fi
  fi
  if ! $found; then ui_more "Ninguna: no habría conflictos."; fi
}

show_plan() {
  ui_phase "Plan" "PLAN"
  ui_intro "Esto es lo que haría el instalador. No se aplicó nada."
  echo
  if $IS_ARCH; then
    if [ -z "$AUR_HELPER" ] && $OPT_PARU; then ui_task "Instalar el ayudante del AUR: paru"; fi
    if $OPT_UPDATE; then ui_task "Actualizar el sistema (sudo pacman -Syu)"; fi
    ui_task "Instalar los paquetes base (solo los que falten)"
    if [ "${#TERMS_SELECTED[@]}" -gt 0 ]; then ui_task "Instalar terminales: $(ui_labels "${TERMS_SELECTED[@]}")"; fi
    if $OPT_SERVICES; then ui_task "Activar NetworkManager, Bluetooth y power-profiles-daemon"; fi
    if $OPT_WAYBAR; then ui_task "Instalar Waybar"; fi
    if $INSTALL_LEGACY; then ui_task "Instalar swaync, swayosd y wlogout"; fi
    if [ "${#SEL_DEV[@]}" -gt 0 ]; then ui_task "Instalar herramientas de desarrollo: $(ui_labels "${SEL_DEV[@]}")"; fi
    if [ "${#SEL_GAMING[@]}" -gt 0 ]; then ui_task "Instalar programas para juegos: $(ui_labels "${SEL_GAMING[@]}")"; fi
    if [ "${#SEL_UTIL[@]}" -gt 0 ]; then ui_task "Instalar utilidades: $(ui_labels "${SEL_UTIL[@]}")"; fi
    if $OPT_SUWAYOMI; then ui_task "Instalar Suwayomi y crear su servicio de usuario"; fi
    if $HAS_NVIDIA; then ui_task "Activar las variables de Nvidia en env.lua (con respaldo)"; fi
  else
    ui_task "No se instalan paquetes; la lista de dependencias queda en $NIXOS_MD"
  fi
  ui_task "Descomprimir OozeShell.zip en $QS_DIR (el actual se respalda en $BACKUP_DIR)"
  if $OPT_OOZEAUDIO; then ui_task "Instalar OozeAudio (backend de audio y ecualizador) desde $OOZEAUDIO_REPO"; fi
  if $OPT_NATIVE; then ui_task "Compilar el núcleo nativo de animaciones"; fi
  ui_task "Enlazar las configuraciones de $DOTFILES/.config en ~/.config"
  if $OPT_OOZEWALLS; then ui_task "Descargar y compilar OozeWalls en $OOZEWALLS_SRC"; fi
  if $OPT_OOZELOGIN; then ui_task "Descargar OozeLogin en $OOZELOGIN_SRC, instalarlo y activar greetd"; fi
  if $OPT_CACHYEAC; then ui_task "Enlazar el asistente cachyeac y el comando play-fortnite (zsh)"; fi
  echo
  show_conflicts
  echo
  ui_info "Para instalar de verdad, ejecuta el instalador sin --dry-run."
}

reset_choices() {
  OPT_PARU=false
  OPT_UPDATE=false
  OPT_SERVICES=false
  OPT_WAYBAR=false
  OPT_SUWAYOMI=false
  OPT_SUWAYOMI_START=false
  OPT_NATIVE=false
  OPT_OOZEWALLS=false
  OPT_OOZEAUDIO=true
  OPT_OOZELOGIN=false
  OPT_CACHYEAC=false
  INSTALL_LEGACY=false
  HAS_NVIDIA=false
  TERMS_SELECTED=()
  SEL_DEV=()
  SEL_GAMING=()
  SEL_UTIL=()
  OOZELOGIN_LAYOUTS="us"
  CONFLICT_POLICY="ask"
  CONFLICT_CHOICE=""
}

# ── Argumentos ──
PRESET_FILE=""
while [ "$#" -gt 0 ]; do
  case "$1" in
    -y|--yes) ASSUME_YES=true ;;
    -n|--dry-run) DRY_RUN=true ;;
    --emulate) ;;
    --preset)
      if [ "$#" -lt 2 ] || [ ! -r "$2" ]; then
        printf 'Falta el archivo de respuestas para --preset\n' >&2
        exit 1
      fi
      PRESET_FILE="$2"
      ASSUME_YES=true
      shift
      ;;
    -h|--help)
      printf 'Uso: %s [-y|--yes] [-n|--dry-run] [--emulate] [--preset ARCHIVO]\n' "$0"
      printf '  -y, --yes          acepta la respuesta sugerida en todas las preguntas (sin preguntar)\n'
      printf '  -n, --dry-run      modo prueba: hace las preguntas y muestra el plan, sin cambiar nada\n'
      printf '  --emulate          emulación: corre TODO el instalador en una copia aislada y muestra\n'
      printf '                     qué paquetes, enlaces y archivos cambiaría (OOZE_EMU_KEEP=1 conserva la copia)\n'
      printf '  --preset ARCHIVO   usa las respuestas de un archivo CLAVE=valor (lo genera oozedots.sh)\n'
      printf '\nAspecto: OOZE_UI=rich|vt|ascii|plain lo fuerza (por defecto se detecta solo);\n'
      printf 'NO_COLOR quita los colores. En la consola de Linux (TTY) se elige vt.\n'
      exit 0
      ;;
    *)
      printf 'Opción desconocida: %s\n' "$1" >&2
      exit 1
      ;;
  esac
  shift
done

if [ -n "${OOZE_EMULATING:-}" ]; then
  . "$SCRIPT_DIR/lib/emulate.sh"
  emu_hooks
fi

# ── Bienvenida y comprobaciones ──
ui_hero "OOZEDOTS" "Instalador interactivo · Hyprland + OozeShell"
ui_intro \
  "Este asistente instala tu escritorio paso a paso. No necesitas saber de Linux." \
  "Tarda entre 15 y 30 minutos. No se cambia nada hasta que tú lo confirmes." \
  "Si algo falla puedes volver a ejecutarlo: omite lo que ya está instalado."
echo
if $DRY_RUN; then ui_warn "MODO PRUEBA: se harán las preguntas, pero no se cambiará nada."; fi
if [ -n "${OOZE_EMULATING:-}" ]; then ui_warn "EMULACIÓN: se ejecuta todo el instalador en una copia aislada; tu equipo no cambia."; fi

if [ "$(id -u)" -eq 0 ]; then
  ui_err "No ejecutes este instalador como administrador (root)."
  ui_more "Ábrelo con tu usuario normal y sin 'sudo': él pedirá permisos solo donde haga falta."
  ui_more "Usa:  bash ~/dotfiles/install-oozedots.sh"
  exit 1
fi

ensure_dotfiles

if [ ! -f "$ZIP_FILE" ]; then
  ui_err "No se encontró $(basename "$ZIP_FILE") dentro de $DOTFILES"
  ui_more "Parece que la descarga quedó incompleta. Descarga los dotfiles de nuevo con:"
  ui_more "  git clone https://github.com/oozeux/oozedots.git ~/dotfiles"
  exit 1
fi
ui_ok "Encontrado $(basename "$ZIP_FILE")"

if [ -L "$HOME/.config/hypr" ] && [ "$(readlink "$HOME/.config/hypr")" = "$DOTFILES/.config/hypr" ]; then
  IS_UPDATE=true
  ui_info "Ya hay una instalación: se ejecuta en modo actualización."
  ui_more "Para actualizar normalmente usa:  bash ~/dotfiles/update-oozedots.sh"
fi

detect_system
preflight_checks

# ── Respuestas desde archivo ──
preset_list() {
  local -n target="$1"
  local raw="$2" item items=()
  target=()
  IFS=',' read -r -a items <<< "$raw"
  for item in "${items[@]}"; do
    if [ -n "$item" ]; then target+=("$item"); fi
  done
}

preset_bool() {
  case "$1" in
    true|1|yes|si|sí) printf 'true' ;;
    *) printf 'false' ;;
  esac
}

apply_preset() {
  local key value h
  AUR_HELPER=""
  if $IS_ARCH; then
    for h in paru yay; do
      if command -v "$h" >/dev/null 2>&1; then AUR_HELPER="$h"; break; fi
    done
  fi
  while IFS='=' read -r key value; do
    case "$key" in
      OPT_PARU|OPT_UPDATE|OPT_SERVICES|OPT_WAYBAR|OPT_OOZELOGIN|OPT_SUWAYOMI|OPT_SUWAYOMI_START|OPT_NATIVE|OPT_OOZEWALLS|OPT_OOZEAUDIO|OPT_CACHYEAC|INSTALL_LEGACY|HAS_NVIDIA)
        printf -v "$key" '%s' "$(preset_bool "$value")"
        ;;
      TERMS) preset_list TERMS_SELECTED "$value" ;;
      DEV) preset_list SEL_DEV "$value" ;;
      GAMING) preset_list SEL_GAMING "$value" ;;
      UTIL) preset_list SEL_UTIL "$value" ;;
      CONFLICT_POLICY)
        case "$value" in
          backup|skip) CONFLICT_POLICY="$value" ;;
          *) CONFLICT_POLICY="skip" ;;
        esac
        ;;
    esac
  done < "$PRESET_FILE"
  if ! $IS_ARCH; then
    OPT_PARU=false OPT_UPDATE=false OPT_SERVICES=false OPT_WAYBAR=false OPT_OOZELOGIN=false
    OPT_SUWAYOMI=false OPT_SUWAYOMI_START=false OPT_CACHYEAC=false HAS_NVIDIA=false
    TERMS_SELECTED=() SEL_DEV=() SEL_GAMING=() SEL_UTIL=()
  fi
  if $OPT_OOZELOGIN; then OOZELOGIN_LAYOUTS="$(detect_layouts)"; fi
  case "$CONFLICT_POLICY" in
    backup) CONFLICT_CHOICE="Respaldar y reemplazar todo" ;;
    *) CONFLICT_CHOICE="Conservar mis archivos" ;;
  esac
}

# ── Menú principal ──
if [ -z "$PRESET_FILE" ] && ! $ASSUME_YES && $UI_TTY; then
  while true; do
    ask_choice MENU_CHOICE "¿Qué quieres hacer?" 1 \
      "Muévete con las flechas ($G_UD) y pulsa Enter." \
      "Rápida: sin preguntas técnicas, con las opciones recomendadas." \
      "Personalizada: tú eliges terminales, programas extra y más." \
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
run_wizard() {
  WIZ_INDEX=0
  if $IS_ARCH; then WIZ_TOTAL=7; else WIZ_TOTAL=5; fi

  ui_phase "Cuestionario" "CUESTIONARIO"
  ui_intro \
    "No se cambia nada hasta que confirmes el resumen final." \
    "Pulsa Enter para aceptar la opción marcada."
  if $ASSUME_YES; then
    ui_info "Modo sin preguntas: cada pregunta recibe su respuesta sugerida."
  elif $QUICK; then
    ui_info "Modo rápido: se usan las respuestas sugeridas; las verás en el resumen."
  fi

  ui_wizard_section "Sistema"
  if $IS_ARCH; then
    for h in paru yay; do
      if command -v "$h" >/dev/null 2>&1; then AUR_HELPER="$h"; break; fi
    done
    if [ -n "$AUR_HELPER" ]; then
      ui_ok "Ayudante del AUR encontrado: $AUR_HELPER"
    elif ask_yes_no "¿Instalar el ayudante 'paru'?" y \
      "Algunos programas del escritorio (matugen, mpvpaper, awww...) solo están en el AUR," \
      "el repositorio de la comunidad de Arch. 'paru' los descarga e instala." \
      "Si dices que no, esos programas se omiten y se listan al final."; then
      OPT_PARU=true
    fi
    if ask_yes_no "¿Actualizar el sistema antes de instalar?" y \
      "Recomendado: evita errores por programas desactualizados (sudo pacman -Syu)." \
      "Puede tardar varios minutos. Omítelo solo si ya actualizaste hoy."; then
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
    ask_multi TERMS_SELECTED "¿Qué terminales quieres instalar?" \
      "La terminal es la ventana donde se escriben comandos. Con una basta." \
      "Marca varias si quieres probarlas, o ninguna si ya tienes la tuya." \
      -- "${CATALOG_TERMS[@]}"
    if ask_yes_no "¿Activar la red, el Bluetooth y los modos de energía?" y \
      "Activa NetworkManager, Bluetooth y power-profiles-daemon." \
      "Los paneles de red, Bluetooth y energía de OozeShell dependen de ellos." \
      "Di que no solo si usas iwd u otra herramienta de red."; then
      OPT_SERVICES=true
    fi
    if ask_yes_no "¿Instalar Waybar?" n \
      "Barra opcional que puedes elegir en OozeShell (Ajustes -> Barra)." \
      "Omitirla no cambia nada: la barra propia de OozeShell sigue funcionando."; then
      OPT_WAYBAR=true
    fi
    if ask_yes_no "¿Cambiar la pantalla de inicio de sesión por OozeLogin?" n \
      "Reemplaza a tu gestor de sesión actual (SDDM, GDM...) en el próximo arranque." \
      "Se descarga de $OOZELOGIN_REPO; tu configuración de greetd se respalda" \
      "y puedes probarlo antes con oozelogin-preview." \
      "Si no estás seguro, di que no: puedes instalarlo más tarde."; then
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
    ui_wizard_section "Programas extra"
    ask_multi SEL_DEV "¿Qué herramientas de desarrollo quieres?" \
      "Marca con Espacio las que quieras. Si no programas, pulsa Enter sin marcar nada." \
      -- "${CATALOG_DEV[@]}"
    ask_multi SEL_GAMING "¿Qué programas para juegos quieres?" \
      "Es una descarga grande. Pulsa Enter sin marcar nada para omitirlo." \
      -- "${CATALOG_GAMING[@]}"
    ask_multi SEL_UTIL "¿Qué utilidades quieres?" \
      "Archivos, imágenes y herramientas de uso diario. Enter sin marcar nada lo omite." \
      -- "${CATALOG_UTIL[@]}"

    ui_wizard_section "Hardware e integraciones"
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

  ui_wizard_section "OozeAudio (importante)"
  if ask_yes_no "¿Instalar OozeAudio?" y \
    "Es el backend de audio de OozeShell: salidas y entradas virtuales, enrutado por aplicación y ecualizador." \
    "Es importante: si no lo instalas, Ajustes -> OozeAudio y el ecualizador mostrarán un error." \
    "Podrás instalarlo después con el botón «Instalar OozeAudio» de esa página." \
    "Se descarga de $OOZEAUDIO_REPO (en NixOS con su flake; en el resto se compila)."; then
    OPT_OOZEAUDIO=true
  else
    OPT_OOZEAUDIO=false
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
  if ask_yes_no "¿Compilar el motor de fondos OozeWalls?" n \
    "Escrito en Rust; tarda unos minutos. Luego lo eliges en Ajustes -> Wallpapers." \
    "Se descarga de $OOZEWALLS_REPO." \
    "En Arch se instalan Rust y las librerías necesarias (sin Nix)." \
    "En NixOS se usa un nix-shell temporal."; then
    OPT_OOZEWALLS=true
  fi

  ui_wizard_section "Archivos existentes"
  ask_choice CONFLICT_CHOICE "Si ya tienes configuraciones en ~/.config, ¿qué hago?" 2 \
    "Tus archivos nunca se borran: lo reemplazado se guarda como nombre.bak-<fecha>." \
    "Solo aplica a archivos o carpetas reales, no a enlaces simbólicos." \
    -- "Preguntarme cada vez" "Respaldar y reemplazar todo (recomendado)" "Conservar mis archivos y omitir esos enlaces"
  case "$CONFLICT_CHOICE" in
    "Respaldar"*) CONFLICT_POLICY="backup" ;;
    "Conservar"*) CONFLICT_POLICY="skip" ;;
    *) CONFLICT_POLICY="ask" ;;
  esac
  QUICK=false
}

# ── Resumen ──
show_summary() {
  ui_phase "Resumen" "RESUMEN"
  ui_row "Sistema" "$SYSTEM_LABEL"
  if $IS_ARCH; then
    if [ -z "$AUR_HELPER" ]; then ui_row "Instalar paru" "$(ui_yn "$OPT_PARU")"; fi
    ui_row "Actualizar todo el sistema" "$(ui_yn "$OPT_UPDATE")"
    ui_row "Terminales" "$(ui_labels "${TERMS_SELECTED[@]}")"
    ui_row "Activar servicios del sistema" "$(ui_yn "$OPT_SERVICES")"
    ui_row "Waybar" "$(ui_yn "$OPT_WAYBAR")"
    ui_row "OozeLogin (pantalla de inicio)" "$(ui_yn "$OPT_OOZELOGIN")"
    if is_cachyos; then ui_row "Easy Anti-Cheat (play-fortnite)" "$(ui_yn "$OPT_CACHYEAC")"; fi
    ui_row "swaync, swayosd, wlogout" "$(ui_yn "$INSTALL_LEGACY")"
    ui_row "Desarrollo" "$(ui_labels "${SEL_DEV[@]}")"
    ui_row "Juegos" "$(ui_labels "${SEL_GAMING[@]}")"
    ui_row "Utilidades" "$(ui_labels "${SEL_UTIL[@]}")"
    ui_row "Servidor Suwayomi" "$(ui_yn "$OPT_SUWAYOMI")"
    ui_row "Variables de Nvidia" "$(ui_yn "$HAS_NVIDIA")"
  else
    ui_row "Configs de swaync y swayosd" "$(ui_yn "$INSTALL_LEGACY")"
  fi
  ui_row "OozeAudio (audio y ecualizador)" "$(ui_yn "$OPT_OOZEAUDIO")"
  ui_row "Núcleo nativo de animaciones" "$(ui_yn "$OPT_NATIVE")"
  ui_row "Motor de fondos OozeWalls" "$(ui_yn "$OPT_OOZEWALLS")"
  ui_row "Archivos existentes" "$CONFLICT_CHOICE"
  echo
  show_conflicts
}

while true; do
  reset_choices
  if [ -n "$PRESET_FILE" ]; then
    apply_preset
  else
    run_wizard
  fi
  show_summary
  if $DRY_RUN; then
    show_plan
    exit 0
  fi
  if [ -n "$PRESET_FILE" ]; then break; fi
  ask_choice CONFIRM_CHOICE "¿Todo listo?" 1 \
    "Hasta ahora no se ha cambiado nada en tu equipo." \
    -- "Sí, empezar la instalación" "Cambiar mis respuestas" "Cancelar sin instalar"
  case "$CONFIRM_CHOICE" in
    "Sí"*) break ;;
    "Cambiar"*) continue ;;
    *) ui_info "Cancelado. No se cambió nada."; exit 0 ;;
  esac
done

if $IS_ARCH; then UI_TOTAL=7; else UI_TOTAL=4; fi
if $OPT_OOZEWALLS; then UI_TOTAL=$((UI_TOTAL + 1)); fi
if $OPT_OOZEAUDIO; then UI_TOTAL=$((UI_TOTAL + 1)); fi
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
    ver="$(pacman -Q hyprland 2>/dev/null | awk '{print $2}' || true)"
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
    libsecret gnome-keyring fd aria2 starship iw
    qt6-wayland polkit desktop-file-utils python-matplotlib
    libcanberra sound-theme-freedesktop
    papirus-icon-theme adwaita-icon-theme hicolor-icon-theme
  )

  ui_task "Instalando dependencias base"
  install_pkgs "${BASE[@]}"
  if command -v xdg-user-dirs-update >/dev/null 2>&1; then
    xdg-user-dirs-update >/dev/null 2>&1 || true
  fi
  fc-cache -f >/dev/null 2>&1 || true
  setup_icon_theme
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
  if [ "${#TERMS_SELECTED[@]}" -gt 0 ]; then
    install_pkgs "${TERMS_SELECTED[@]}"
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
  mapfile -t EXTRA_LIST < <(extra_packages)
  if [ "${#EXTRA_LIST[@]}" -gt 0 ]; then
    install_pkgs "${EXTRA_LIST[@]}"
    case " ${EXTRA_LIST[*]} " in
      *" greetd "*|*" rtkit "*)
        if $OPT_OOZELOGIN; then
          ui_info "rtkit se instaló pero NO se configuró; greetd lo configura OozeLogin."
        else
          ui_info "greetd y rtkit se instalaron pero NO se configuraron ni activaron; hazlo a mano si los quieres."
        fi
        ;;
    esac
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
      install_pkgs base-devel cmake ninja pkgconf qt6-base qt6-declarative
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
  ui_info "En este sistema no se instalan paquetes: revisa la lista de dependencias en $NIXOS_MD."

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

OozeWalls vive en https://github.com/oozeux/oozewalls. El instalador lo
descarga en `~/.local/share/oozewalls/src`, lo compila ahí y copia `oozewalls`,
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

# ── OozeAudio ──
if $OPT_OOZEAUDIO; then
  ui_step "OozeAudio"
  install_oozeaudio
  echo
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
if [ -n "${OOZE_EMULATING:-}" ]; then
  ui_rule
  ui_big "SIMULADO" 2 green
  ui_center "La emulación terminó: no se cambió nada en tu equipo" "$C_BOLD"
  if [ "${#FAILED[@]}" -gt 0 ]; then
    FAILED_LINES=()
    for f in "${FAILED[@]}"; do FAILED_LINES+=("- $f"); done
    ui_box "$C_YELLOW" "Avisos: esto NO se completaría" "${FAILED_LINES[@]}"
  fi
  exit 0
fi
write_report() {
  REPORT_FILE="${XDG_DATA_HOME:-$HOME/.local/share}/oozeshell/install-report-$STAMP.txt"
  mkdir -p "$(dirname "$REPORT_FILE")"
  {
    printf 'Informe de instalación de OozeDots (%s)\n' "$STAMP"
    printf 'Sistema: %s\n' "${SYSTEM_LABEL:-desconocido}"
    printf 'Kernel: %s\n' "$(uname -r)"
    printf 'Componentes que no se completaron:\n'
    printf ' - %s\n' "${FAILED[@]}"
  } > "$REPORT_FILE"
}

if [ "${#FAILED[@]}" -gt 0 ]; then
  ui_rule
  ui_big "CASI LISTO" 2 yellow
  ui_center "La instalación terminó, pero faltó algo" "$C_BOLD"
  echo
  FAILED_LINES=()
  for f in "${FAILED[@]}"; do FAILED_LINES+=("- $f"); done
  ui_box "$C_YELLOW" "Estos componentes NO se completaron" "${FAILED_LINES[@]}"
  ui_more "Revisa los nombres con: pacman -Ss <nombre>  /  ${AUR_HELPER:-paru} -Ss <nombre>"
  write_report
  ui_more "Informe guardado en: $REPORT_FILE"
  ui_more "Puedes volver a ejecutar el instalador: omite lo que ya está instalado."
else
  ui_rule
  ui_big "LISTO" 2 green
  ui_center "OozeDots se instaló correctamente" "$C_BOLD"
fi
echo
ui_box "$C_CYAN" "Qué hacer ahora" \
  "1. Guarda lo que tengas abierto." \
  "2. Cierra sesión o reinicia el equipo." \
  "3. En la pantalla de inicio, elige «Hyprland» y entra con tu contraseña." \
  "4. Pulsa SUPER (la tecla con el logo de Windows) + I para ver los atajos."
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
if $OOZEAUDIO_OK; then
  printf '  %sOozeAudio:%s      busca "OozeAudio" en el launcher  ·  Ajustes -> OozeAudio  ·  oozeaudio hello\n' "$C_BOLD" "$C_RESET"
elif ! $OPT_OOZEAUDIO; then
  printf '  %sOozeAudio:%s      no instalado; Ajustes -> OozeAudio mostrará un error hasta que pulses "Instalar OozeAudio"\n' "$C_BOLD" "$C_RESET"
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
if $UI_TTY && ! ui_auto; then
  if ask_yes_no "¿Reiniciar el equipo ahora?" n \
    "Es la forma más simple de aplicar todo. Guarda antes lo que tengas abierto."; then
    systemctl reboot || ui_warn "No se pudo reiniciar; hazlo desde el menú de apagado."
  fi
fi

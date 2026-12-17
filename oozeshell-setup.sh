#!/usr/bin/env bash
# oozeshell-setup.sh
set -euo pipefail

HOME_DIR="${OOZE_HOME:-$HOME/OozeShell}"
CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}"
DOTFILES="$HOME/dotfiles"
STAMP="$(date +%Y%m%d-%H%M%S)"
START=false
REPLACE=false
UPDATE=false
UPDATE_CONFIG=false

# Opciones
if [ "${1:-}" = --start ]; then
  START=true
  shift
else
  for arg in "$@"; do
    case "$arg" in
      --replace) REPLACE=true ;;
      --update) UPDATE=true ;;
      --update-config) UPDATE_CONFIG=true ;;
      *) echo "uso: oozeshell-setup [--replace] [--update] [--update-config]"; exit 2 ;;
    esac
  done
fi

# Copia editable
copy_once() {
  [ -e "$2" ] && return 0
  mkdir -p "$(dirname "$2")"
  cp -r "$1" "$2"
  chmod -R u+w "$2"
  echo "copiado: $2"
}

if $UPDATE && [ -e "$HOME_DIR" ]; then
  mv "$HOME_DIR" "$HOME_DIR.bak-$STAMP"
  echo "respaldo: $HOME_DIR.bak-$STAMP"
fi

if $UPDATE_CONFIG; then
  for part in config home bin; do
    if [ -e "$HOME_DIR/$part" ]; then
      mv "$HOME_DIR/$part" "$HOME_DIR/$part.bak-$STAMP"
      echo "respaldo: $HOME_DIR/$part.bak-$STAMP"
    fi
  done
fi

copy_once "$OOZE_SRC_SHELL" "$HOME_DIR/shell"

if $START; then
  target="$CONFIG/quickshell/OozeShell"
  [ -f "$target/shell.qml" ] || target="$HOME_DIR/shell"
  exec bash "$target/Tools/ooze-launch.sh" "$@"
fi

for part in config home bin; do
  copy_once "$OOZE_SRC_DEFAULTS/$part" "$HOME_DIR/$part"
done

# Enlaces
from_dotfiles() {
  [ -L "$1" ] && [[ "$(readlink "$1")" == "$DOTFILES"/* ]]
}

link() {
  local src="$1" dst="$2"
  [ -e "$src" ] || return 0
  [ -L "$dst" ] && [ "$(readlink "$dst")" = "$src" ] && return 0
  if ! $REPLACE && from_dotfiles "$dst"; then
    echo "se conserva (instalación normal): $dst"
    return 0
  fi
  mkdir -p "$(dirname "$dst")"
  if [ -e "$dst" ] || [ -L "$dst" ]; then
    mv "$dst" "$dst.bak-$STAMP"
    echo "respaldo: $dst.bak-$STAMP"
  fi
  ln -s "$src" "$dst"
  echo "enlazado: $dst -> $src"
}

for item in "$HOME_DIR"/config/*; do
  name="$(basename "$item")"
  case "$name" in
    quickshell) ;;
    VK-Th) link "$item/themes" "$CONFIG/vesktop/themes" ;;
    *) link "$item" "$CONFIG/$name" ;;
  esac
done

if from_dotfiles "$CONFIG/quickshell"; then
  if $REPLACE; then
    mv "$CONFIG/quickshell" "$CONFIG/quickshell.bak-$STAMP"
    link "$HOME_DIR/shell" "$CONFIG/quickshell/OozeShell"
  else
    echo "se conserva (instalación normal): $CONFIG/quickshell"
  fi
else
  link "$HOME_DIR/shell" "$CONFIG/quickshell/OozeShell"
fi

link "$HOME_DIR/home/.zshrc" "$HOME/.zshrc"
for tool in "$HOME_DIR"/bin/*; do
  link "$tool" "$HOME/.local/bin/$(basename "$tool")"
done

# OozeWalls
if ! command -v oozewalls >/dev/null 2>&1 && [ ! -x "$HOME/.local/bin/oozewalls" ] && [ -t 0 ]; then
  read -r -p "No se encontró OozeWalls. ¿Instalarlo con su flake? [s/N] " answer || answer=""
  case "$answer" in
    s|S|y|Y)
      nix --extra-experimental-features "nix-command flakes" profile install github:oozeux/oozewalls \
        || echo "No se pudo instalar OozeWalls; el resto quedó listo."
      ;;
  esac
fi

# Dependencias

En Arch las instala el instalador. En NixOS usa [nix-home](https://github.com/shizukutakahashi55-del/nix-home) o `NixOSInstallation.md`.

| Grupo | Paquetes |
| --- | --- |
| Compositor | `hyprland` (≥ 0.55), `hyprpaper`, `hypridle`, `hyprlock`, `hyprpolkitagent`, `hyprshot`, `hyprsunset`, `hyprshutdown`, `hyprsysteminfo`, `xdg-desktop-portal` (+ `-hyprland`, `-gtk`) |
| Shell | `quickshell`, `qt6-base`, `qt6-declarative`, `qt6-svg`, `qt6-shadertools`, `qt6ct` |
| Audio | `pipewire`, `pipewire-pulse`, `wireplumber`, `libpulse`, `pavucontrol`, `qpwgraph` |
| Hardware | `brightnessctl`, `power-profiles-daemon`, `upower` |
| Red y Bluetooth | `networkmanager` + applet, `bluez`, `bluez-utils`, `blueman` |
| Medios | `playerctl`, `mpv`, `mpvpaper`, `ffmpeg`, `cava` |
| Capturas y grabación | `grim`, `slurp`, `wf-recorder` |
| Fondos y temas | `awww`, `imagemagick`, `matugen` |
| Utilidades | `libsecret`, `gnome-keyring`, `fd`, `aria2`, `starship`, `iw`, `python-matplotlib`, `libcanberra`, `sound-theme-freedesktop`, `socat`, `jq`, `wl-clipboard`, `cliphist`, `xdg-utils`, `xdg-user-dirs`, `libnotify`, `wtype`, `wev`, `fastfetch`, `tmux`, `curl`, `python` (≥ 3.11), `zsh`, `rofi` |
| Fuentes | JetBrainsMono Nerd Font, Symbols Nerd Font Mono, Noto Color Emoji |
| Iconos | `papirus-icon-theme`, `adwaita-icon-theme`, `hicolor-icon-theme` |
| OozeLogin (opcional) | `greetd`, `greetd-tuigreet`, `polkit`, `qt6-wayland`, `make` |
| Terminal | foot, kitty, alacritty, wezterm o ghostty |

## OozeAudio (importante)

El backend de audio vive en https://github.com/oozeux/oozeaudio. El instalador lo ofrece activado por defecto; sin él, Ajustes → OozeAudio y el ecualizador muestran un error (se puede instalar después con el botón «Instalar OozeAudio»).

* **NixOS:** `programs.oozeshell.oozeaudio.enable = true;` o `nix profile install github:oozeux/oozeaudio` (daemon y app gráfica).
* **Arch y otras:** se clona en `~/.local/share/oozeaudio/src` y se compila; el binario queda en `~/.local/share/oozeshell/bin/oozeaudio`. Necesita `git`, `base-devel`, `pkgconf` y `pipewire` (con sus headers).

## Para compilar partes opcionales (Arch)

| Parte | Paquetes |
| --- | --- |
| Núcleo nativo (C++) | `base-devel` (gcc, make), `cmake` (≥ 3.21), `ninja`, `pkgconf`, `qt6-base`, `qt6-declarative` |
| OozeWalls (Rust) | `rust`, `pkgconf`, `mpv`, `wayland`, `libxkbcommon`, `libxkbcommon-x11`, `libxcb`, `desktop-file-utils`, `mesa`, `libglvnd`, `fontconfig`, `freetype2`, `libx11`, `libxcursor`, `libxrandr`, `libxi`, `xdg-desktop-portal`, `xdg-desktop-portal-gtk` |

## Opcionales

* `waybar`, `swaync`, `swayosd`, `wlogout`.
* `nix-search` (búsqueda de paquetes en NixOS).
* `aria2`: descargas de fondos más rápidas (si no, `curl`).
* `libsecret` + llavero (`gnome-keyring`): claves de API de agentes de IA; sin ellos se usa un archivo cifrado.
* `nvidia-smi`: estadísticas de GPU.
* Fuentes pixel del tema CoOzey: Pixelify Sans, Jersey 10, Silkscreen, VT323, DotGothic16. Ejemplo para NixOS en `OozeShell/Tools/fonts/fonts.nix.example`. En Arch solo se instalan Silkscreen, VT323 y DotGothic16.
* Paquete de extras en Arch (yazi, neovim, starship, herramientas de juegos).
* Niri o MangoWM: OozeShell los detecta. Niri funciona bien; MangoWM sigue en desarrollo y está poco probado (v0.17.4 en NixOS).

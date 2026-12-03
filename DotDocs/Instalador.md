# Instalador

Para el resumen de instalación ver el [README](../README.md). Explicación bloque por bloque en [INSTALLER.md](../INSTALLER.md).

## Qué hace

En cualquier sistema:

1. Extrae `OozeShell.zip` en `.config/quickshell/OozeShell` (la copia anterior va a `~/.local/share/oozeshell/backups/`).
2. Crea los enlaces simbólicos y da permisos de ejecución a los scripts.

Solo en Arch:

1. Configura un ayudante de AUR (ofrece `paru`) y opcionalmente actualiza el sistema.
2. Instala dependencias base, `quickshell` y `awww`.
3. Instala la terminal elegida y, si lo pides, servicios, Waybar, herramientas heredadas, extras y Suwayomi.
4. Opcionalmente compila el núcleo nativo y OozeWalls.
5. Activa las variables de NVIDIA y Electron en `env.lua`.

En otras distros solo escribe `NixOSInstallation.md` y enlaza `nix-rofi`.

## Opciones

| Opción | Efecto |
| --- | --- |
| `-y`, `--yes` | Acepta la respuesta sugerida a todo, sin menú. |
| `-n`, `--dry-run` | Modo prueba: pregunta, muestra el plan y termina sin cambiar nada. |
| `-h`, `--help` | Muestra la ayuda. |

## Preguntas y qué responder

Al abrir el instalador elige **Instalación rápida** (usa todas las sugeridas) o **Personalizada**. En las preguntas, muévete con ←/→ o ↑/↓ y pulsa `Enter`; también sirven `S`/`N` o el número de la opción.

| Pregunta | Si dudas | Notas |
| --- | --- | --- |
| `¿Estás instalando en Arch Linux?` | Sí en Arch | No instala paquetes. |
| `¿Instalar el ayudante del AUR 'paru'?` | Sí | `matugen`, `mpvpaper`, `awww` y algunas fuentes pueden requerirlo. |
| `¿Actualizar todo el sistema primero?` | Sí | Evita problemas de versiones. |
| `¿Qué terminal instalo?` | Cualquiera | `foot` es ligera, `kitty` amigable. |
| `¿Activar NetworkManager, Bluetooth y power-profiles-daemon?` | Sí | No solo si usas `iwd` u otra herramienta. |
| `¿Instalar Waybar?` | No | Barra opcional. |
| `¿Instalar también swaync, swayosd y wlogout?` | No | OozeShell ya los reemplaza. |
| `¿Instalar el paquete de extras?` | No | Descarga grande. |
| `¿Instalar el servidor de manga Suwayomi?` | No | Pasos en `SuwayomiSetup.md`. |
| `¿Iniciar Tachidesk justo después de instalarlo?` | No | Nunca arranca con el sistema. |
| `¿Activar las variables de Nvidia en el env.lua de Hyprland?` | Según GPU | Comprueba con `lspci \| grep -i nvidia`. |
| `¿Enlazar el asistente de Easy Anti-Cheat y el comando play-fortnite?` | No | Solo aparece en CachyOS. |
| `¿Compilar el núcleo nativo de animaciones?` | Sí | Opcional, cerca de un minuto. |
| `¿Compilar el motor de fondos OozeWalls?` | No | Solo aparece si existe `OozeWalls.zip`. |
| `¿Qué hago si ya existe una configuración en ~/.config?` | «Preguntarme cada vez» | Otras: reemplazar todo o conservar los tuyos. |
| `¿Reemplazarlo por la versión de los dotfiles?` | Sí | Tu archivo pasa a `.bak-<fecha>`. |
| `¿Empezar la instalación?` | Sí | Antes de esto no se ha cambiado nada. |

## Qué se enlaza

Todo apunta a `~/dotfiles/.config`.

| Siempre | Con «herramientas heredadas» | Fuera de Arch |
| --- | --- | --- |
| `alacritty` `cava` `dolphin` `fastfetch` `foot` `ghostty` `hypr` `kitty` `matugen` `nvim` `quickshell` `rofi` `wezterm` `yazi` `waybar` `starship.toml` `.zshrc` | `swaync` `swayosd` | `~/.local/bin/nix-rofi` |

También `niri`, `mango`, `umbriel` (si existen) y `VK-Th/themes` → `~/.config/vesktop/themes`.

Solo en CachyOS y si aceptas la pregunta de Easy Anti-Cheat: `cachyeac.sh` → `~/.local/bin/cachyeac` y `cachyos-eac.zsh` → `~/.config/zsh/cachyos-eac.zsh`. Ver [EAC-CACHYOS.md](../EAC-CACHYOS.md).

| Situación en el destino | Resultado |
| --- | --- |
| Nada | Se crea el enlace. |
| Enlace correcto | Se deja igual. |
| Enlace a otro lugar | Se reemplaza. |
| Archivo o carpeta real | Pregunta si moverlo a `<destino>.bak-<fecha>`. |

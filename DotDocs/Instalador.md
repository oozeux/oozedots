# Instalador

El instalador se usa desde el [centro de control](TUI.md) (`./oozedots`); este documento describe lo que hace el script por debajo. Resumen en el [README](../README.md). Explicación bloque por bloque en [INSTALLER.md](../INSTALLER.md).

## Qué hace

En cualquier sistema:

1. Extrae `OozeShell.zip` en `.config/quickshell/OozeShell` (la copia anterior va a `~/.local/share/oozeshell/backups/`).
2. Crea los enlaces simbólicos y da permisos de ejecución a los scripts.

Solo en Arch:

1. Configura un ayudante de AUR (ofrece `paru`) y opcionalmente actualiza el sistema.
2. Instala dependencias base, `quickshell` y `awww`.
3. Instala las terminales que marques y, si lo pides, servicios, Waybar, herramientas heredadas, los programas extra que elijas y Suwayomi.
4. Opcionalmente compila el núcleo nativo y OozeWalls.
5. Activa las variables de NVIDIA y Electron en `env.lua`.

En NixOS (y en una distro no soportada, si lo confirmas) solo escribe `NixOSInstallation.md` y enlaza `nix-rofi`.

Antes de preguntar nada, revisa el sistema, la conexión a internet, el espacio libre y que exista `sudo` (en Arch). Si algo falla te lo explica y te pregunta si sigues.

## Opciones

| Opción | Efecto |
| --- | --- |
| `-y`, `--yes` | Acepta la respuesta sugerida a todo, sin menú. |
| `-n`, `--dry-run` | Modo prueba: pregunta, muestra el plan y termina sin cambiar nada. |
| `--emulate` | Emulación completa en una copia aislada; informa qué cambiaría ([detalles](Emulacion.md)). |
| `--preset ARCHIVO` | Usa las respuestas de un archivo `CLAVE=valor` (lo genera `oozedots.sh`) y no pregunta nada. |
| `-h`, `--help` | Muestra la ayuda. |

## Preguntas y qué responder

Al abrir el instalador elige **Instalación rápida** (usa todas las sugeridas) o **Personalizada**. En las preguntas, muévete con ←/→ o ↑/↓ y pulsa `Enter`; también sirven `S`/`N` o el número de la opción.

En las listas con casillas (terminales, desarrollo, juegos, utilidades) usa ↑/↓ para moverte, `Espacio` para marcar, `A` para marcar todo, `N` para limpiar y `Enter` para seguir. Si no marcas nada, se omite esa lista.

| Pregunta | Si dudas | Notas |
| --- | --- | --- |
| *(automático)* Sistema detectado | Nada que responder | Arch y CachyOS instalan paquetes; NixOS solo enlaza. Una distro no soportada pregunta si sigues solo con los enlaces. |
| `¿Instalar el ayudante 'paru'?` | Sí | `matugen`, `mpvpaper`, `awww` y algunas fuentes pueden requerirlo. |
| `¿Actualizar el sistema antes de instalar?` | Sí | Evita problemas de versiones. |
| `¿Qué terminales quieres instalar?` | `foot` | Puedes marcar varias o ninguna. `foot` es ligera, `kitty` amigable. |
| `¿Activar la red, el Bluetooth y los modos de energía?` | Sí | No solo si usas `iwd` u otra herramienta. |
| `¿Instalar Waybar?` | No | Barra opcional. |
| `¿Cambiar la pantalla de inicio de sesión por OozeLogin?` | No | Reemplaza tu gestor de sesión; puedes instalarlo más tarde. |
| `¿Instalar también swaync, swayosd y wlogout?` | No | OozeShell ya los reemplaza. |
| `¿Qué herramientas de desarrollo quieres?` | Nada, si no programas | Lista con casillas. |
| `¿Qué programas para juegos quieres?` | Nada, si no juegas | Lista con casillas; descarga grande. |
| `¿Qué utilidades quieres?` | Lo que uses | Lista con casillas. |
| `¿Instalar el servidor de manga Suwayomi?` | No | Pasos en `SuwayomiSetup.md`. |
| `¿Iniciar Tachidesk justo después de instalarlo?` | No | Nunca arranca con el sistema. |
| `¿Activar las variables de Nvidia en el env.lua de Hyprland?` | Según GPU | Comprueba con `lspci \| grep -i nvidia`. |
| `¿Enlazar el asistente de Easy Anti-Cheat y el comando play-fortnite?` | No | Solo aparece en CachyOS. |
| `¿Compilar el núcleo nativo de animaciones?` | No | Opcional, cerca de un minuto. |
| `¿Compilar el motor de fondos OozeWalls?` | No | Se descarga de https://github.com/oozeux/oozewalls. |
| `Si ya tienes configuraciones en ~/.config, ¿qué hago?` | «Respaldar y reemplazar todo» | Nada se borra: lo tuyo pasa a `.bak-<fecha>`. Otras: preguntarme cada vez o conservar los tuyos. |
| `¿Reemplazarlo por la versión de los dotfiles?` | Sí | Tu archivo pasa a `.bak-<fecha>`. |
| `¿Todo listo?` | «Sí, empezar la instalación» | Antes de esto no se ha cambiado nada. «Cambiar mis respuestas» repite el cuestionario. |
| `¿Reiniciar el equipo ahora?` | Sí, si ya guardaste todo | Aparece al terminar; por defecto no. |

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

# Cómo funciona `install-oozedots.sh`

Esta página explica el instalador bloque por bloque, para que puedas leer el
script sin adivinar para qué sirve cada parte. El script solo conserva títulos
cortos de bloque (`# ── Nombre ──`); todo lo demás se explica aquí.

Si solo quieres **usar** el instalador, te basta el [README](README.md#instalación).
Lee esta página si quieres saber qué le hará a tu sistema, arreglar algo o
añadir un paquete.

## Índice

1. [Visión general](#visión-general)
   - [Qué se instala según el sistema](#qué-se-instala-según-el-sistema)
2. [Reglas que se cumplen siempre](#reglas-que-se-cumplen-siempre)
3. [Opciones de línea de comandos](#opciones-de-línea-de-comandos)
4. [Etapa 1 — Preparación](#etapa-1--preparación)
5. [Etapa 2 — Comprobaciones previas](#etapa-2--comprobaciones-previas)
6. [Etapa 3 — Cuestionario y revisión](#etapa-3--cuestionario-y-revisión)
7. [Etapa 4A — Rama de Arch](#etapa-4a--rama-de-arch)
8. [Etapa 4B — Otras distribuciones](#etapa-4b--otras-distribuciones)
9. [Etapa 5 — Enlazado](#etapa-5--enlazado)
10. [Etapa 6 — Cierre y resumen](#etapa-6--cierre-y-resumen)
11. [Compilaciones opcionales](#compilaciones-opcionales)
12. [Paquetes que NO se instalan a propósito](#paquetes-que-no-se-instalan-a-propósito)
13. [Archivos que el instalador puede crear o cambiar](#archivos-que-el-instalador-puede-crear-o-cambiar)
14. [Qué vigilar o conviene cambiar](#qué-vigilar-o-conviene-cambiar)

---

## Visión general

El script se ejecuta de arriba abajo en seis etapas:

```text
1. Preparación     variables y funciones auxiliares
2. Comprobaciones  ¿no eres root? ¿existe ~/dotfiles? ¿está OozeShell.zip? ¿es una actualización?
3. Cuestionario    menú principal (rápida o personalizada), preguntas, revisión y confirmación (aún no se cambia nada)
4. Instalación     Arch  → instala paquetes y compila lo opcional
                   Otras → escribe la lista de dependencias (NixOSInstallation.md)
5. Enlazado        enlaces simbólicos, permisos de ejecución, migraciones de configuración
6. Cierre          env.lua, ajustes de git, OozeWalls y resumen final
```

---

## Reglas que se cumplen siempre

* Nunca se ejecuta como root. Llama a `sudo` solo en los pocos comandos que lo necesitan.
* Pregunta antes de hacer algo invasivo (actualizar el sistema, servicios, apps opcionales).
* **No cambia nada hasta que confirmas el resumen** de la Etapa 3.
* Revisa antes de preguntar que el sistema sea compatible, que haya internet y que quede espacio libre (Etapa 2).
* Si algo falla de forma inesperada, muestra un mensaje en lenguaje simple (`on_error`) en lugar de cerrarse en silencio.
* Nunca borra tus archivos. Lo que reemplaza se mueve antes a una copia `.bak-<fecha>`.
* Un paquete que falla no detiene la instalación: se anota en una lista y se muestra en el resumen final.
* **En Arch solo se instalan aplicaciones, terminales y lo necesario para compilar** (el núcleo nativo de OozeShell y OozeWalls). No se instala ninguna app de NixOS ni ningún paquete de Nix, y nunca se llama a `nix-shell`.
* `nix-shell` solo se usa en la rama de otras distribuciones (NixOS).

---

## Qué se instala según el sistema

Hay un solo `.zshrc` (con punto) para todos los sistemas; el instalador enlaza ese archivo, así que el cargador de EAC debe estar en él. Carga `~/.config/zsh/cachyos-eac.zsh` solo si ese archivo existe, y ese archivo solo existe si el instalador lo enlazó. Por eso no hace falta una variante de `.zshrc` para CachyOS.

| Elemento | NixOS / otra (solo enlaces) | Arch | CachyOS |
| --- | --- | --- | --- |
| Paquetes (pacman / AUR) | No | Sí | Sí |
| `NixOSInstallation.md` (lista de dependencias) | Sí | No | No |
| `nix-rofi` | Sí | No | No |
| `.zshrc` y enlaces de `~/.config` | Sí | Sí | Sí |
| `cachyeac` y `play-fortnite` | No | No | Solo si aceptas la pregunta de EAC |

La pregunta de EAC aparece solo si se cumplen las tres condiciones: `detect_system` reconoce Arch, `is_cachyos` es verdadera y existen `cachyeac.sh` y `cachyos-eac.zsh` en los dotfiles. Aunque no se enlace, `cachyos-eac.zsh` se auto-protege: si no es CachyOS, no define nada.

---

## CachyOS: nombre del equipo (host)

En instalaciones nuevas de CachyOS deja el host como `cachyos`. El instalador reconoce la distro por `/etc/os-release` (`ID`/`ID_LIKE`), `cachyos-settings` y, como último recurso, ese nombre. Si es otro, avisa y propone `sudo hostnamectl set-hostname cachyos`.

## OozeLogin

El instalador instala las dependencias, ejecuta el `install.sh` de OozeLogin, activa `greetd.service` con `systemctl enable --force` y comprueba `is-enabled` y el alias `display-manager.service`.

## Iconos

En Arch/CachyOS instala Papirus, Adwaita y hicolor, y escribe el tema en `gtk-3.0`, `gtk-4.0` y `qt6ct` solo si no había uno.

## Opciones de línea de comandos

| Opción | Efecto |
| --- | --- |
| `-y`, `--yes` | Acepta la respuesta sugerida a cada pregunta (modo desatendido, sin menú). |
| `-n`, `--dry-run` | Modo prueba: hace el menú y las preguntas, muestra el plan y los archivos tuyos que chocarían, y termina sin cambiar nada. |
| `--emulate` | Emulación: corre TODO el instalador en una copia aislada, con los comandos peligrosos interceptados, y al final informa qué paquetes, enlaces y archivos cambiaría. Ver [DotDocs/Emulacion.md](DotDocs/Emulacion.md). |
| `--preset ARCHIVO` | Usa las respuestas de un archivo `CLAVE=valor` (lo genera `oozedots.sh`, ver [DotDocs/Aplicacion.md](DotDocs/Aplicacion.md)); salta el menú, el cuestionario y la confirmación. Con `--dry-run` muestra el plan. |
| `-h`, `--help` | Muestra la ayuda. |

Sin opciones y en una terminal se abre un **menú con letras grandes** que se maneja con las flechas y Enter. Sin terminal (por ejemplo, con una tubería) las preguntas vuelven a ser de texto: `S/n` y números.

---

## Etapa 1 — Preparación

### Variables

| Variable | Significado |
| --- | --- |
| `DOTFILES` | La carpeta del repositorio. Siempre `~/dotfiles`. |
| `SCRIPT_DIR` | Carpeta real donde está el script. Si `~/dotfiles` no existe, el instalador ofrece crear un enlace de `~/dotfiles` a esta carpeta. |
| `QS_DIR` | Dónde viven las configuraciones de Quickshell dentro del repositorio (`.config/quickshell`). |
| `ZIP_FILE` | `~/dotfiles/OozeShell.zip`. Obligatorio. |
| `OOZEWALLS_REPO` | Repositorio de OozeWalls (https://github.com/oozeux/oozewalls). |
| `OOZEWALLS_SRC` | Dónde se descarga y compila OozeWalls (`~/.local/share/oozewalls/src`). |
| `STAMP` | Fecha y hora de esta ejecución. Nombra los respaldos para que nunca choquen. |
| `BACKUP_DIR` | Adonde se mueve una copia anterior de OozeShell (`~/.local/share/oozeshell/backups`). |
| `STATE_FILE` | `~/.local/share/oozeshell/update-state`. Guarda la huella (sha256) de los zips instalados; el actualizador la compara para saber si cambiaron. |
| `NATIVE_PREFIX` | Dónde se instala el núcleo nativo (`~/.local/share/oozeshell/qml`). |
| `SYSTEM_KIND`, `SYSTEM_LABEL` | Resultado de `detect_system`: `arch`, `nixos` u `other`, y el nombre que se muestra en el resumen. |
| `MIN_FREE_KB` | Espacio libre mínimo recomendado en el home (6 GB, estimación conservadora). Por debajo avisa y pregunta. |
| `IS_ARCH`, `IS_UPDATE`, `HAS_NVIDIA`, `INSTALL_LEGACY` | Respuestas sí/no que se reúnen durante la ejecución. |
| `TERMS_SELECTED`, `SEL_DEV`, `SEL_GAMING`, `SEL_UTIL` | Listas de identificadores elegidos en los selectores múltiples (terminales, desarrollo, juegos y utilidades). |
| `EXTRA_PKGS`, `CATALOG_*` | Catálogo de programas: qué paquetes de Arch corresponden a cada identificador y qué entradas muestra cada selector. |
| `OPT_*` | Una por cada pregunta opcional (`OPT_PARU`, `OPT_UPDATE`, `OPT_SERVICES`, `OPT_WAYBAR`, `OPT_SUWAYOMI`, `OPT_NATIVE`, `OPT_OOZEWALLS`…). |
| `NATIVE_OK`, `OOZEWALLS_OK`, `SUWAYOMI_OK` | Valen `true` solo si esa parte opcional se instaló de verdad. El resumen final las lee. |
| `CONFLICT_POLICY` | Qué hacer si ya hay un archivo real donde iría un enlace: `ask`, `backup` o `skip`. |
| `AUR_HELPER` | `paru` o `yay` si se encuentra; vacío si no. |
| `FAILED` | Lista de paquetes o pasos que no funcionaron. |

### Funciones auxiliares

El catálogo de programas vive en `lib/catalog.sh`. Las funciones `ui_*` y `ask_*` ya no están en el script: viven en `lib/ui.sh`, compartido con el actualizador y el desinstalador. Su detección de terminal, los niveles de símbolos (incluida la consola de Linux) y `OOZE_UI` se explican en [DotDocs/Interfaz.md](DotDocs/Interfaz.md).

| Función | Qué hace |
| --- | --- |
| `ask_yes_no` | Dibuja dos botones SÍ / NO (←/→, Enter, o la tecla S/N). Sin terminal pregunta por texto. Con `--yes` o en modo rápido usa la respuesta sugerida. |
| `ask_choice` | Dibuja un menú vertical (↑/↓, Enter o el número) y guarda la opción elegida en la variable que le pases. |
| `ui_big`, `ui_hero`, `ui_phase`, `ui_step` | Letras grandes de 5 filas con degradado, banner de bienvenida, títulos de fase y encabezados de paso con barra de progreso (`UI_TOTAL` es el número de pasos). |
| `ui_key` | Lee una tecla (flechas incluidas) y la deja en `UI_KEY`. |
| `ui_box`, `ui_row`, `ui_badge` | Caja con borde, fila con puntos y etiqueta de color. |
| `show_plan` | Imprime el plan del modo `--dry-run`. Vigilar: es una lista escrita a mano de lo que hace cada etapa; si añades una acción nueva al instalador, añádela aquí o el plan quedará incompleto. `--emulate` no tiene este problema porque ejecuta el código real. |
| `emulate_run`, `emu_hooks` (`lib/emulate.sh`) | `emulate_run` prepara la copia aislada y lanza el instalador dentro; `emu_hooks` sustituye solo las funciones que descargan o compilan (OozeAudio, OozeWalls, OozeLogin, núcleo nativo). |
| `show_about` | Pantalla «Ver qué incluye el instalador» del menú principal. |
| `on_exit` | Detiene el mantenimiento de `sudo` y restaura el terminal (`ui_restore`), también con Ctrl+C. |
| `resolve_conflict` | Aplica `CONFLICT_POLICY` cuando algo real bloquea un enlace. |
| `sudo_keepalive_start` | Pide la contraseña de `sudo` una vez y la mantiene viva mientras el script corre. |
| `create_symlink` | Enlaza un archivo del repositorio a tu carpeta personal. Lo omite si ya está bien, reemplaza un enlace equivocado y pregunta antes de apartar un archivo real. |
| `oozeshell_tools`, `oozeshell_services` | Encuentran las carpetas `Tools` y `Services` dentro de OozeShell. Los zips antiguos usaban otros nombres (`tools`, y `Services` en la raíz); estas funciones comprueban qué estructura hay, así que los zips viejos y los nuevos se instalan bien. Se llaman después de extraer el zip. |
| `file_hash`, `state_set` | Calculan la huella de un zip y la guardan en `STATE_FILE`. |
| `unzip_to` | Descomprime un zip con `unzip`. Solo si no estás en Arch y falta `unzip`, usa un `nix-shell` temporal. |
| `extract_oozeshell` | Mueve la carpeta `OozeShell` actual a los respaldos y descomprime la nueva. Comprueba que aparezca `OozeShell/shell.qml`; si no, o si `unzip` falla, restaura la anterior y el instalador se detiene. Después borra cualquier compilación nativa vieja y anota la huella del zip. |
| `build_native` | Compila el núcleo nativo en C++ y anota el éxito en `NATIVE_OK`. |
| `maybe_build_native_other` | Lo mismo, para sistemas que no son Arch. Usa `nix-shell` si existe. |
| `sync_oozewalls` | Clona `OOZEWALLS_REPO` y reemplaza el contenido de `OOZEWALLS_SRC` **sin tocar `target`**. Si la descarga falla, no borra nada. |
| `oozewalls_root` | Devuelve la carpeta que contiene `Cargo.toml` (en la raíz del zip o en una única subcarpeta). |
| `install_oozewalls` | Ofrece compilar el motor de fondos OozeWalls (Rust). |
| `migrate_ipc_binds` | Arregla llamadas IPC antiguas en tus atajos (ver Etapa 5). |

Solo en Arch: `pkg_installed`, `install_pkgs`, `install_first`, `check_hyprland` y las funciones de Suwayomi (ver Etapa 4A).

---

## Etapa 2 — Comprobaciones previas

1. **Comprobación de root.** Se detiene si eres root. Los enlaces acabarían en `/root` y `makepkg` se niega a correr como root de todos modos.
2. **Carpeta de dotfiles (`ensure_dotfiles`).** Si `~/dotfiles` no existe pero el script está junto a `OozeShell.zip` en otra carpeta (por ejemplo, un zip descargado de GitHub), ofrece crear un enlace `~/dotfiles` que apunte a esa carpeta. No mueve ni copia nada. En modo prueba no crea el enlace. Si tampoco es el caso, muestra el comando `git clone` y se detiene.
3. **`OozeShell.zip`.** Se detiene si falta `~/dotfiles/OozeShell.zip` e indica que la descarga parece incompleta.
4. **OozeWalls.** No requiere archivos locales; se descarga solo si respondes que sí.
5. **Detección de actualización.** Si `~/.config/hypr` ya es un enlace al repositorio, el script pasa a *modo actualización* (ver Etapa 6).
6. **Detección del sistema (`detect_system`).** Ya no se pregunta «¿Estás instalando en Arch?»; se decide con `/etc/os-release` y `pacman` (`SYSTEM_KIND`):
   * `arch`: Arch y derivadas reconocidas, incluido CachyOS. Instala paquetes.
   * `nixos`: `ID=nixos` o `/etc/NIXOS`. Solo enlaza y deja la lista de dependencias.
   * `other`: cualquier otra distribución. Avisa de que no está soportada y pregunta si se continúa solo con los enlaces. Con `--yes` la respuesta sugerida es no, así que se detiene sin cambiar nada.
7. **Comprobaciones previas (`preflight_checks`).** En Arch exige que exista `sudo` y comprueba la conexión a internet (`check_internet`, con `curl` o `ping`). En todos los sistemas compara el espacio libre del home con `MIN_FREE_KB`. Cada fallo avisa y pregunta si se continúa (por defecto no); en modo prueba solo avisa.

---

## Etapa 3 — Cuestionario y revisión

Antes del cuestionario, el **menú principal** ofrece *Instalación rápida* (todas las preguntas reciben su respuesta sugerida, que verás en el resumen; variable `QUICK`), *Instalación personalizada*, *Ver qué incluye* y *Salir*.

El cuestionario (`run_wizard`) reúne todas las respuestas **antes** de tocar nada. Está dividido
en secciones numeradas (6 en Arch, 4 en otras distribuciones). Los textos evitan jerga: cuando hace falta un término técnico se explica en la propia pregunta.

| Sección | Qué pregunta | Variable |
| --- | --- | --- |
| **1. Sistema** | Arch: instalar `paru` (solo si no hay ayudante de AUR) y actualizar todo el sistema. Otras: ofrece un `nix-shell` temporal si falta `unzip`. | `OPT_PARU`, `OPT_UPDATE` |
| **2. Escritorio** | Arch: qué terminales (selección múltiple), activar servicios, Waybar y OozeLogin (descarga e instala `github.com/oozeux/oozelogin` y activa `greetd`; reemplaza tu gestor de sesión). Todas: herramientas heredadas (`swaync`, `swayosd`, `wlogout`; fuera de Arch solo se enlazan sus configuraciones). | `TERMS_SELECTED`, `OPT_SERVICES`, `OPT_WAYBAR`, `OPT_OOZELOGIN`, `INSTALL_LEGACY` |
| **3. Programas extra** *(solo Arch)* | Tres selectores múltiples: desarrollo, juegos y utilidades (ver [Catálogo de programas extra](#catálogo-de-programas-extra)). Dejarlos sin marcar los omite. | `SEL_DEV`, `SEL_GAMING`, `SEL_UTIL` |
| **4. Hardware e integraciones** *(solo Arch)* | Suwayomi (y si se arranca al terminar), variables de NVIDIA y, **solo en CachyOS**, enlazar `cachyeac` y `play-fortnite` (ver [EAC-CACHYOS.md](EAC-CACHYOS.md)). | `OPT_SUWAYOMI`, `OPT_SUWAYOMI_START`, `HAS_NVIDIA`, `OPT_CACHYEAC` |
| **5. Compilaciones opcionales** | Núcleo nativo de animación y motor OozeWalls. | `OPT_NATIVE`, `OPT_OOZEWALLS` |
| **6. Archivos existentes** | Qué hacer si ya existe una configuración real en `~/.config`: preguntar cada vez, respaldar y reemplazar todo (opción sugerida) o conservar la tuya. | `CONFLICT_POLICY` |

### El selector múltiple (`ask_multi`)

Controles: `↑`/`↓` mueven, `Espacio` marca o desmarca, `A` marca todo, `N` limpia, `Enter` confirma. Debajo se muestra la descripción del elemento enfocado y cuántos hay marcados. Los programas que ya están instalados se señalan con «(ya instalado)» (comprobado con `pacman -Qq`).

Cada entrada del catálogo tiene la forma `id|Nombre|Descripción`; un `+` al inicio la deja marcada por defecto. El resultado se guarda en el arreglo que se pasa como primer argumento.

Cuando no hay terminal interactiva, la terminal tiene muy pocas filas o se usa `--yes`/instalación rápida, no se dibuja el selector: se usa una lista numerada (se escriben los números separados por coma; `a` = todo, `0` = ninguno, Enter = sugerido) o directamente la selección sugerida.

### Revisión y confirmación

Después viene la **revisión** (`show_summary`): una tabla con todas tus respuestas y, debajo, la lista de configuraciones de `~/.config` (y `.zshrc`) que ya existen y se verían afectadas según la política elegida. Con `--dry-run` se muestra el plan (`show_plan`) y el script termina.

La confirmación final ofrece tres opciones: *Sí, empezar la instalación*, *Cambiar mis respuestas* (vuelve a hacer el cuestionario completo, sin perder nada porque aún no se cambió nada) y *Cancelar sin instalar*. Cancelar termina el script sin haber cambiado nada.

---

## Etapa 4A — Rama de Arch

Se ejecuta en este orden. Cada fila es un bloque del script.

| Bloque | Qué ocurre | ¿Depende de una pregunta? |
| --- | --- | --- |
| **Preparación del sistema** | Si no hay ayudante de AUR y lo aceptaste, instala `paru-bin` con `makepkg`. Si lo aceptaste, ejecuta `sudo pacman -Syu`. | Sí |
| **Ayudantes de paquetes** | Define las funciones de instalación (ver abajo). | No |
| **Ayudantes de Suwayomi** | Define las funciones que configuran el servidor de manga opcional. | No |
| **Paquetes base** | Instala la lista `BASE`; luego `quickshell` y `awww` (versión estable o `-git`, la que exista). | No |
| **Herramientas de portapapeles** | Se asegura de que existan `wl-copy`, `wl-paste` y `cliphist`. | No |
| **Terminal** | Instala las terminales que marcaste (`foot`, `kitty`, `alacritty`, `wezterm` o `ghostty`), una, varias o ninguna. | Sí |
| **Servicios** | Activa `NetworkManager`, `bluetooth` y `power-profiles-daemon`. | Sí |
| **Paquetes opcionales** | Waybar y las herramientas heredadas `swaync`, `swayosd`, `wlogout`. | Sí |
| **Extras** | Los programas marcados en desarrollo, juegos y utilidades, sin paquetes duplicados (`extra_packages`). | Sí |
| **Suwayomi** | Instala el servidor y el comando `tachidesk`; si no, escribe `SuwayomiSetup.md`. | Sí |
| **Descompresión de OozeShell** | Llama a `extract_oozeshell`. | No |
| **Fuentes** | Copia el respaldo de fontconfig para que los iconos nunca salgan como cuadrados vacíos. | No |
| **Núcleo nativo** | Instala `cmake` y `pkgconf` y compila el módulo C++ (ver [Compilaciones opcionales](#compilaciones-opcionales)). | Sí |

### Las funciones de instalación

| Función | Comportamiento |
| --- | --- |
| `pkg_installed` | Verdadera si pacman ya tiene el paquete. |
| `install_pkgs` | Separa la lista en *repositorio oficial* y *AUR*, instala cada grupo en un lote y **reintenta uno por uno** si el lote falla, para que un nombre malo no bloquee al resto. |
| `install_first` | Recibe alternativas (por ejemplo `quickshell quickshell-git`) e instala la primera que funcione. |
| `check_hyprland` | Avisa si Hyprland es anterior a la 0.55, porque la configuración Lua necesita la 0.55 o superior. |

### Qué contiene `BASE` y por qué

| Grupo | Paquetes | Para qué sirve |
| --- | --- | --- |
| Herramientas de compilación | `base-devel git curl unzip zip` | Compilar paquetes del AUR y el núcleo nativo; descomprimir los zips. |
| Shell y scripts | `zsh jq python` | `.zshrc`, manejo de JSON y `palette-apply.py` (necesita Python 3.11 o superior). |
| Compositor | `hyprland hyprpaper hypridle hyprlock hyprpolkitagent hyprshot hyprsunset hyprshutdown hyprsysteminfo` | El gestor de ventanas y sus ayudantes. |
| Portales | `xdg-desktop-portal` + `-hyprland` + `-gtk` | Compartir pantalla y selectores de archivos. |
| Qt | `qt6-base qt6-declarative qt6-svg qt6-shadertools qt6ct` | Con lo que dibuja Quickshell; también las cabeceras para compilar el núcleo nativo. |
| Audio | `pipewire pipewire-pulse wireplumber libpulse` | Sonido. `libpulse` aporta `pactl`, que usa la grabación de pantalla para elegir el dispositivo de audio. |
| Hardware | `brightnessctl power-profiles-daemon upower` | Brillo, modos de energía y batería. |
| Red y Bluetooth | `networkmanager network-manager-applet bluez bluez-utils blueman` | Menús de Wi-Fi y Bluetooth. |
| Medios | `playerctl mpv mpvpaper ffmpeg socat` | Control de reproductores, fondos en vivo, optimización de video y unión de grabaciones. `mpv` también aporta `libmpv`, necesaria para compilar OozeWalls. |
| Utilidades de escritorio | `xdg-utils xdg-user-dirs libnotify imagemagick wtype wev` | Abrir enlaces, encontrar las carpetas Imágenes y Videos, notificaciones. |
| Captura | `grim slurp wf-recorder` | Capturas de pantalla y grabación. |
| Herramientas de audio | `cava pavucontrol qpwgraph` | Visualizador, control de volumen y grafo de rutas. |
| Varios | `fastfetch rofi tmux matugen` | Información del sistema, lanzador alternativo, sesiones del lanzador y paleta a partir del fondo. |
| Fuentes | JetBrainsMono Nerd Font, Symbols Nerd Font Mono, Noto Color Emoji, Silkscreen, DotGothic16, VT323 | Iconos, emoji y el tema pixel. |

Después de instalar la base, el script ejecuta `xdg-user-dirs-update`, que crea
tus carpetas estándar (Imágenes, Videos…) si aún no existen. Las capturas y las
grabaciones se guardan ahí.

**Para añadir un paquete:** pon su nombre en la lista `BASE`, o añade una entrada al
catálogo de programas extra (ver abajo). `install_pkgs` averigua solo si está en los repositorios
oficiales o en el AUR. El actualizador lee esta misma lista `BASE`, así que no
hay que tocar nada más.

### Catálogo de programas extra

Antes era una sola pregunta («paquete de extras») que instalaba todo. Ahora cada programa se elige por separado en tres selectores. Los datos viven al inicio del script:

* `CATALOG_TERMS`, `CATALOG_DEV`, `CATALOG_GAMING`, `CATALOG_UTIL`: lo que muestra cada selector.
* `EXTRA_PKGS`: qué paquete o paquetes de Arch instala cada identificador.

| Selector | Entradas |
| --- | --- |
| Desarrollo | Neovim, VSCodium, LazyGit, GitHub CLI, JDK 21, Python pip, uv, ruff, tree, ripgrep |
| Juegos | Lutris, Wine, GameMode, MangoHud, PrismLauncher, ProtonPlus, Protontricks, GOverlay |
| Utilidades | Dolphin, Yazi, Nomacs, Flatpak, Vim, wget, pw-viz, udisks2, cursor Bibata, Qt Quick 3D, rtkit, greetd y tuigreet |

`starship` y `fd` ya van en `BASE`, por eso no aparecen en los selectores.

`greetd` (con `greetd-tuigreet`) y `rtkit` se instalan pero **no** se configuran ni se activan; OozeLogin es la única opción que configura `greetd`. Las herramientas de Nix (`nixd`, `nixfmt`) **no** están en el catálogo: no se instalan en Arch.

**Para añadir un programa:** añade su entrada (`id|Nombre|Descripción`) a la lista del selector que corresponda y, en `EXTRA_PKGS`, el paquete de Arch con ese `id`. Si el `id` coincide con el nombre del paquete (como en las terminales), no hace falta la entrada en `EXTRA_PKGS`.

---

## Etapa 4B — Otras distribuciones

Se usa en NixOS y, solo si lo confirmas, en una distribución no soportada (ver Etapa 2). En ambos casos el script **no
instala ningún paquete**.

1. Descomprime OozeShell. Si falta `unzip` y existe `nix-shell`, usa uno temporal con `unzip`; si no, se detiene y te pide instalar `unzip`.
2. Si lo pediste, compila el núcleo nativo mediante `nix-shell`.
3. Escribe `NixOSInstallation.md` **solo si no existe**: el repositorio ya trae ese archivo, así que normalmente solo lo reutiliza. El texto de respaldo vive dentro del script; mantenlo idéntico al `NixOSInstallation.md` del repositorio.

---

## Etapa 5 — Enlazado

### Enlaces simbólicos

Cada nombre de `config_items` se enlaza desde `~/dotfiles/.config/<nombre>` a
`~/.config/<nombre>`. Enlaces extra: `.zshrc`, `random-fastfetch`, la carpeta de
temas de Vesktop, `nix-rofi` (solo fuera de Arch), `cachyeac` y `cachyos-eac.zsh` (solo CachyOS y si aceptas EAC) y `niri` / `mango` / `umbriel` si sus
carpetas existen en el repositorio. El comportamiento cuando el destino ya
existe es el de la tabla del README.

### Permisos de ejecución

Una lista explícita de scripts recibe `chmod +x`. Los archivos que faltan se
informan, pero no detienen la ejecución. Después corre un **barrido de
seguridad** sobre todos los `*.sh` y `*.py` de OozeShell y los hace ejecutables.
Cubre los scripts que se añadan en el futuro y los zips reconstruidos en
sistemas que pierden los bits de permiso.

### Migración de atajos (`migrate_ipc_binds`)

Las versiones antiguas de los dotfiles llamaban a nombres de IPC o rutas que ya
no existen. El script revisa estos archivos y los corrige en su sitio, dejando
una copia `.bak-<fecha>`:

* `hypr/modules/input/keybinds.lua`
* `hypr/modules/startup/programs.lua`
* `niri/modules/binds.kdl`
* `mango/conf/keybinds.conf`

| Forma antigua | Se reemplaza por |
| --- | --- |
| Objetivo IPC `pacsearch` | `nixsearch` (detecta Arch por sí mismo) |
| `.../OozeShell-mango/shell.qml` | `.../OozeShell/shell.qml` |
| `OozeShell call apps ...` con una ruta `/home/<usuario>` fija, sin `shell.qml` y sin `--` | `~/.config/quickshell/OozeShell/shell.qml call -- apps ...` |
| `spawn "qs ipc ..."` de niri y `,spawn,qs ipc ...` de mango | `spawn-sh` y `spawn_shell`, porque `spawn` a secas no ejecuta un shell y `~` nunca se expandiría |

### El comando `oozeshell`

`Tools/oozeshell` se enlaza a `~/.local/bin/oozeshell`. Es una forma corta de
llamar al IPC (`oozeshell apps open browser`). El script avisa si
`~/.local/bin` no está en tu `PATH`.

---

## Etapa 6 — Cierre y resumen

| Bloque | Qué ocurre |
| --- | --- |
| **Arch: env.lua** | Respalda `hypr/modules/system/env.lua`, activa la línea de la sugerencia de Electron y, si dijiste que sí a NVIDIA, las dos líneas de NVIDIA. Funciona quitando el `--` inicial de las líneas comentadas. |
| **Núcleo nativo: QML_IMPORT_PATH** | Si la compilación nativa funcionó, añade una línea a `env.lua` para que Quickshell encuentre el módulo. Tienes que cerrar sesión y volver a entrar una vez. |
| **Modo actualización** | Solo si se detectó una instalación existente. Le dice a git que ignore los cambios locales en `hypr/modules/appearance/autogen`, porque OozeShell regenera esos archivos. Se imprime el comando para deshacerlo. |
| **Motor OozeWalls** | Su propio paso, al final para que una compilación lenta no retrase lo demás. Solo si lo pediste. Ver [Compilaciones opcionales](#compilaciones-opcionales). |
| **Resumen** | Muestra «LISTO» (o «CASI LISTO» si hay algo en `FAILED`, que además se lista y se guarda en un informe con `write_report`), explica en cuatro pasos qué hacer ahora (cerrar sesión, elegir Hyprland, `SUPER+I`) y muestra cómo iniciar OozeShell y qué partes opcionales están activas. |
| **Reinicio** | Si hay terminal interactiva y no se usó `--yes`, pregunta si reiniciar ahora (por defecto no). Solo se reinicia si respondes que sí. |

---

## Compilaciones opcionales

### OozeAudio (importante)

Se pregunta en su propia sección, **OozeAudio (importante)**, y viene activado por defecto.

| | |
| --- | --- |
| Origen | https://github.com/oozeux/oozeaudio, mediante `Tools/oozeaudio-install.sh` de OozeShell. |
| Destino | `~/.local/share/oozeshell/bin/oozeaudio` (NixOS: perfil de Nix) y entrada `OozeAudio` en el launcher. |
| Arch | Instala `base-devel`, `pkgconf`, `pipewire` y `git`. |
| Si no lo instalas | Ajustes → OozeAudio y el ecualizador muestran un error hasta pulsar «Instalar OozeAudio». |

Las dos siguientes son opcionales. Cada una se pregunta en la sección **Compilaciones opcionales** del cuestionario.

### Núcleo nativo de OozeShell (C++)

| | |
| --- | --- |
| Origen | Dentro de `OozeShell.zip` (`native/`, compilado con `Tools/build-native.sh`). |
| Destino | `~/.local/share/oozeshell/qml/OozeShell/Native`. |
| Arch | Instala `cmake` y `pkgconf`. El compilador (`base-devel`) y Qt6 (`qt6-base`, `qt6-declarative`, `qt6-shadertools`) ya vienen con las dependencias base. |
| NixOS | Usa `native/shell.nix` mediante `nix-shell`. El Qt del shell debe ser el mismo que usa `quickshell`. |
| Si falla | OozeShell sigue funcionando en QML puro. |

### OozeWalls (Rust)

| | |
| --- | --- |
| Origen | https://github.com/oozeux/oozewalls |
| Código | Se clona en `~/.local/share/oozewalls/src`. Si ya había una versión, se reemplaza **excepto `target`**, para reaprovechar la caché de compilación. |
| Compilación | Se ejecuta `install.sh` desde esa carpeta; este llama a `cargo build --release`. |
| Destino | `oozewalls`, `oozewalls-gui` y `oozewalls-live` en `~/.local/bin`, más el icono y la entrada del lanzador. |
| Arch | Instala `rust` (si falta `cargo`), `pkgconf`, `mpv`, `wayland`, `libxkbcommon`, `mesa`, `libglvnd`, `fontconfig`, `freetype2`, `libx11`, `libxcursor`, `libxrandr`, `libxi`, `xdg-desktop-portal` y `xdg-desktop-portal-gtk`. **No usa Nix**: `install.sh` solo mira `/nix/store` si existe, y en Arch instala los programas directamente. |
| NixOS | Usa `nix-shell -p cargo rustc gcc pkg-config`. `install.sh` resuelve las librerías en `/nix/store` e instala envoltorios que fijan `LD_LIBRARY_PATH`. |
| Si falla | Se anota `oozewalls (compilación)` en `FAILED`; reintenta con `bash ~/.local/share/oozewalls/src/install.sh`. |

---

## Paquetes que NO se instalan a propósito

| Paquete | Por qué se deja fuera |
| --- | --- |
| `aria2` | Opcional. Acelera las descargas de fondos en línea. Sin él se usa `curl`. |
| `libsecret` + un llavero | Opcional. Guarda las claves de API de los agentes de IA en tu llavero. Sin ellos van a un archivo cifrado. |
| `nvidia-utils` | Viene con tu driver de NVIDIA y aporta `nvidia-smi` para las estadísticas de la GPU. Instalarlo aquí podría chocar con paquetes de drivers antiguos. |
| `niri`, `mango`, `umbriel` | Compositores alternativos. OozeShell los detecta si los instalas tú. |
| `nix`, `nix-search`, `nixd`, `nixfmt` | Herramientas de Nix. No tienen sentido en Arch, donde la búsqueda de paquetes usa pacman + AUR. |
| `claude`, `gemini`, `codex`, `ollama` | Motores opcionales para los agentes de IA. Instala los que uses. |

---

## Archivos que el instalador puede crear o cambiar

| Ruta | Cuándo |
| --- | --- |
| `~/.config/<nombre>` | Enlaces simbólicos, siempre. |
| `<destino>.bak-<fecha>` | Había un archivo o carpeta real y dijiste que sí a moverlo. |
| `~/.local/share/oozeshell/backups/OozeShell.bak-<fecha>` | Una copia anterior de OozeShell. |
| `~/.local/share/oozeshell/update-state` | Siempre que se extrae OozeShell o se compila OozeWalls (huella del zip y commit de OozeWalls). |
| `~/.local/share/oozeshell/qml/OozeShell/Native` | Compilación del núcleo nativo. |
| `~/.local/share/oozewalls/src` | Código clonado de OozeWalls y su caché de compilación. |
| `~/.config/fontconfig/conf.d/99-oozeshell-pixel.conf` | Arch, respaldo de iconos. |
| `~/.config/hypr/modules/system/env.lua` (+ `.bak-<fecha>`) | Arch, y núcleo nativo. |
| `~/.local/bin/oozeshell`, `oozewalls`, `oozewalls-gui`, `oozewalls-live`, `random-fastfetch` | Enlaces y compilaciones. |
| `~/.local/share/applications/oozewalls-gui.desktop` y su icono | Si compilas OozeWalls. |
| `~/.local/bin/cachyeac` y `~/.config/zsh/cachyos-eac.zsh` | Solo en CachyOS y si aceptas la pregunta de Easy Anti-Cheat. |
| `~/.local/share/oozeshell/oozelogin` | Solo si aceptas OozeLogin (copia del repositorio). |
| `/usr/local/bin/tachidesk` y `~/.config/systemd/user/tachidesk.service` | Solo si instalas Suwayomi. |
| `~/dotfiles/SuwayomiSetup.md` | Solo si omites Suwayomi. |
| `~/dotfiles/NixOSInstallation.md` | Rama de otras distribuciones, solo si el archivo no existe. |
| `~/dotfiles` (enlace a la carpeta del script) | Solo si descargaste el repositorio en otra carpeta y aceptas crear el acceso directo. |
| `~/.local/share/oozeshell/install-report-<fecha>.txt` | Solo si algún componente no se completó. Lista lo que falló para poder compartirlo. |

---

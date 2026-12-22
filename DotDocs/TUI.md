# Centro de control (TUI)

`./oozedots` es la forma principal de instalar, actualizar y desinstalar. Abre una interfaz de pantalla completa hecha con Python y [Textual](https://textual.textualize.io/). No reemplaza a los scripts `install-oozedots.sh`, `update-oozedots.sh` y `uninstall-oozedots.sh`: los usa por debajo, así que toda la lógica de instalación sigue en un solo lugar.

```bash
cd ~/dotfiles
./oozedots                # inicio
./oozedots instalar       # entra directo a una sección
./oozedots --classic      # menú en bash, sin Python
```

Secciones: `inicio`, `instalar`, `actualizar`, `desinstalar`, `registros`. Ejecutar `install-oozedots.sh`, `update-oozedots.sh` o `uninstall-oozedots.sh` sin argumentos en una terminal abre la sección correspondiente del TUI. Con argumentos (`-y`, `--dry-run`, `--preset`) se comportan como siempre; `OOZE_NO_TUI=1` desactiva la redirección.

## Primera ejecución

El arranque (`oozedots`) busca Python con Textual y, si falta, lo prepara con una animación de carga:

| Sistema | Qué hace | Cambios en el sistema |
| --- | --- | --- |
| NixOS | Abre `nix-shell -p 'python3.withPackages (ps: [ ps.textual ])'` y se relanza dentro. Si no hay `nix-shell`, prueba con `nix shell` y flakes. | Ninguno: todo es temporal. |
| Arch y otros | Crea `~/.local/share/oozedots/venv` e instala `requirements.txt`. Si falta Python en Arch, ofrece instalarlo con pacman. | Solo esa carpeta; no usa `sudo` salvo para instalar Python. |
| Cualquiera, si todo falla | Abre el menú clásico en bash. | Ninguno. |

Para borrar el entorno: `rm -rf ~/.local/share/oozedots/venv`.

## Qué verás

Cada pantalla tiene cabecera (`◆ OOZEDOTS · sección`, sistema a la derecha), contenido y barra de teclas de dos líneas: la primera cambia según lo enfocado y la segunda lista las teclas de siempre.

* **Inicio:** una acción principal (`Empezar`, o `Instalar de nuevo` si ya hay instalación) y un menú numerado: probar sin cambiar nada, actualizar, desinstalar, registros, ayuda y salir. Actualizar y Desinstalar se activan solo con una instalación. Con instalación muestra estado, componentes y una comprobación de novedades. Con 100 columnas o más aparece una columna lateral con el logo ANSI (`tui/assets/Ooze.ans`), los datos del equipo y los componentes; con menos, esa columna baja debajo del menú y el logo se oculta.
* **Instalar / Probar:** asistente de un paso por pantalla: Perfil (Recomendado, Mínimo, A mi manera), Componentes (solo en «A mi manera»), Revisión e Instalar. La revisión ofrece instalar, probar sin cambiar nada (`--emulate`) o ver el plan (`--dry-run`). En NixOS y otras distros solo aparecen las opciones que aplican.
* **Ejecución:** lista de pasos con nombre (los pendientes salen del plan previsto), barra de progreso, qué pasa ahora y registro en vivo. `C` cancela, `L` abre el registro completo, `Enter` o `Esc` vuelven al inicio al terminar.
* **Actualizar y Desinstalar:** opciones con casillas y acciones numeradas; las que cambian algo piden confirmar.
* **Registros:** historial en `~/.local/state/oozedots/logs`.

Si el repositorio no está en `~/dotfiles`, el TUI ofrece crear el acceso directo que el instalador necesita.

Teclas: `↑ ↓` mover, `Enter` elegir, número para elegir directo, `Espacio` marcar, `Tab` siguiente, `Esc` volver, `?` ayuda. Desde el inicio también `i`, `a`, `d`, `r`, `q`. Las casillas se muestran como `[x]` y `[ ]` para leerse bien en una TTY.

## Estructura del código

```text
oozedots              arranque en bash: detecta sistema, prepara Python + Textual, lanza el TUI
requirements.txt      dependencia de Python (textual)
tui/
├── __main__.py       argumentos y arranque de la app
├── app.py            aplicación: navegación, sudo, lanzamiento de tareas
├── askpass.py        contraseña de sudo para las tareas sin terminal
├── config.py         rutas y constantes
├── system.py         detección de sistema, estado, búsqueda de novedades
├── catalog.py        lee lib/catalog.sh (listas de programas)
├── options.py        opciones de instalación y archivo de respuestas
├── jobs.py           ejecución de scripts, registro y eventos
├── widgets.py        cabecera, barra de teclas, lista de opciones, tarjeta, progreso
├── oozedots.tcss     estilos
├── assets/Ooze.ans   logo ANSI del inicio
└── screens/          home, wizard, forms, run, logs, modals
```

### Pantalla de inicio (`screens/home.py`)

```text
╭───────────────────────────────────────────────────────╮
│ ◆ OOZEDOTS · Inicio                          sistema  │
│ subtítulo                                             │
├───────────────────────────┬───────────────────────────┤
│ columna principal         │ columna lateral           │
│  · saludo / estado        │  · logo                   │
│  · menú                   │  · Tu equipo              │
│  · Sobre esta opción      │  · Componentes            │
├───────────────────────────┴───────────────────────────┤
│ barra de teclas                                       │
╰───────────────────────────────────────────────────────╯
```

| Bloque | Qué hace |
| --- | --- |
| composición | Arma la pantalla: `#home-main` (saludo, comprobación de novedades, menú y panel de descripción) y `#home-side` (logo y paneles de datos), dentro de un área con desplazamiento. |
| redimensionado | `on_resize` compara el ancho con `WIDE_FROM` (100). Si es menor, añade la clase `narrow` a la pantalla y el CSS apila la columna lateral debajo del menú. También limita la altura del área de contenido (`CHROME_ROWS` reserva cabecera, teclas y márgenes): el marco se ajusta al contenido y queda centrado, y solo desplaza si la terminal es baja. |
| menú | `build_menu` crea los `Choice`. El menú usa `stack=True` (descripción en una segunda línea) y `spacing=1` (línea en blanco entre opciones). |
| paneles | `render_machine` muestra sistema, equipo, kernel, sesión, GPU, memoria y disco (avisa si quedan menos de `LOW_DISK_GB`). `render_parts` muestra los componentes con ✓ o ·. `preview_for` y `on_choice_list_highlighted` actualizan «Sobre esta opción» según la opción resaltada. |
| estado | `load_status` lee la instalación, actualiza saludo, componentes y menú; `load_check` busca novedades. `load_machine` lee los datos del equipo en segundo plano. |
| acciones | `action_go` valida que la opción esté habilitada y navega. |

Piezas nuevas en `widgets.py`: `gradient` (texto con degradado, usado en la cabecera), `Panel` (tarjeta con título que recorta con «…» lo que no cabe) y los parámetros `stack` y `spacing` de `ChoiceList`. `Header` acepta un `subtitle` opcional (la cabecera pasa a 3 filas). `system.read_machine` devuelve un `Machine` con los datos mostrados. `Frame` es el marco único de todas las pantallas (con la clase `fit`, como en el inicio, se ajusta a su contenido en vez de ocupar todo el alto): borde redondeado de hasta 124 columnas con una fila libre arriba y abajo; la cabecera, el contenido y la barra de teclas quedan separados por divisores internos. `Header` deja una fila libre sobre el título.

### Bloques de `oozedots` (arranque)

| Bloque | Función |
| --- | --- |
| animación de espera | `spin` ejecuta un comando en segundo plano y muestra un indicador giratorio; si falla, muestra el final del error. |
| detección | `is_nixos` y `has_textual` deciden el camino. `OOZE_SYSTEM=nixos\|arch\|other` fuerza el sistema (pruebas). |
| NixOS | `bootstrap_nix` valida el entorno con `--run true` (así la descarga se ve con animación) y luego se relanza con `OOZE_BOOTSTRAPPED=1`. |
| entorno virtual | `bootstrap_venv` crea el venv, instala Textual y lanza el TUI. |
| principal | `main` atiende `--help` y `--classic`, rechaza `root` y sin terminal, y elige el camino. |

### Módulos de `tui/`

* **`system.py`**: `detect_system` replica la detección de `oozedots.sh` (Arch, CachyOS, NixOS, GPU Nvidia, ayudante AUR). `read_status` revisa enlace de `hypr`, git y componentes. `check_updates` ejecuta `update-oozedots.sh --check` y busca «HAY NOVEDADES» o «AL DIA».
* **`catalog.py`**: lee los arreglos `CATALOG_*` de `lib/catalog.sh`; la lista de programas se mantiene en un único archivo para el TUI y el instalador.
* **`options.py`**: `InstallOptions.to_preset()` escribe el archivo `CLAVE=valor` que entiende `install-oozedots.sh --preset`. `PRESET_BOOLS` y `PRESET_LISTS` son la tabla de claves.
* **`jobs.py`**: `Job` lanza el script en su propio grupo de procesos, con `OOZE_UI=plain`, y lee de forma incremental dos archivos: el registro y el de eventos (`OOZE_EVENTS`). Las líneas `phase|i|n|título` y `step|i|n|título` que emite `lib/ui.sh` alimentan la lista de pasos y la barra. `cancel` envía SIGTERM al grupo y SIGKILL a los 3 s.
* **`widgets.py`**: `ChoiceList` es la lista única de opciones (numeradas, con casillas, en línea o como tarjeta); las pantallas solo le pasan `Choice` y reaccionan a `Chosen`, `Toggled` y `Highlighted`.
* **`screens/wizard.py`**: asistente de instalación (Perfil, Componentes, Revisión). Construye `InstallOptions` y lanza el trabajo con el plan de pasos de `options.install_plan`.
* **`screens/forms.py`**: pantallas de actualizar y desinstalar.
* **`screens/run.py`**: pantalla de ejecución; un temporizador de 0,1 s lee el trabajo y refresca pasos, progreso y registro. `FRIENDLY` traduce los títulos del script a nombres y explicaciones para el usuario.
* **`app.py`**: `run_job` pide la contraseña con `PasswordModal` si `sudo` la requiere y abre la pantalla de ejecución.

## Cómo se conecta con los scripts

```text
Asistente → InstallOptions → archivo de respuestas (/tmp/oozedots-preset-*.conf)
          → bash install-oozedots.sh --preset ARCHIVO [--dry-run | --emulate]
          → registro + eventos → barras y registro en vivo
```

Los tres scripts reciben `OOZE_NO_TUI=1` para no volver a abrir el TUI.

## Problemas

| Problema | Solución |
| --- | --- |
| Se abre el menú clásico | Falló la preparación de Python. Revisa internet y ejecuta `./oozedots` otra vez; el mensaje previo indica el paso. |
| En NixOS tarda la primera vez | Descarga Python y Textual a `/nix/store`; las siguientes veces es inmediato. |
| Terminal muy pequeña | Amplía la ventana o usa `./oozedots --classic`. |
| Caracteres raros en la consola de Linux (TTY) | Usa `./oozedots --classic`, que tiene modo ASCII. |

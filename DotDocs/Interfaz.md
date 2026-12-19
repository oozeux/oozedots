# La interfaz de los scripts (`lib/ui.sh`)

El instalador, el actualizador y el desinstalador comparten un solo archivo de
interfaz: `lib/ui.sh`. Los tres lo cargan con `source` al principio. Antes cada
script llevaba su propia copia (unas 300 líneas); ahora un arreglo visual se
hace una vez y se ve igual en los tres.

Si solo quieres **usar** los scripts, no necesitas esta página. Léela si vas a
cambiar el aspecto, si algo se ve raro en tu terminal o si añades un script nuevo.

## Índice

1. [Cómo se elige el aspecto](#cómo-se-elige-el-aspecto)
2. [Los niveles de símbolos](#los-niveles-de-símbolos)
3. [Forzar un aspecto](#forzar-un-aspecto)
4. [Bloques de `lib/ui.sh`](#bloques-de-libuish)
5. [Funciones para usar en un script](#funciones-para-usar-en-un-script)
6. [Qué hace cada script con la interfaz](#qué-hace-cada-script-con-la-interfaz)
7. [Cómo probarla](#cómo-probarla)
8. [Límites conocidos](#límites-conocidos)

## Cómo se elige el aspecto

Al cargarse, `lib/ui.sh` mira tu terminal una sola vez y decide tres cosas por
separado:

| Decisión | Variable | Cómo se decide |
| --- | --- | --- |
| ¿Hay colores? | `UI_COLOR` | Sí si la salida es un terminal, `TERM` no es `dumb`, no existe `NO_COLOR` y `tput colors` da 8 o más. |
| ¿Hay 256 colores? | `UI_256` | Sí si `tput colors` da 256 o más. Solo entonces las letras grandes llevan degradado. |
| ¿Es interactivo? | `UI_TTY` | Sí si la entrada y la salida son un terminal. Habilita menús con flechas, botones y redibujado. |
| ¿Qué símbolos? | `UI_GLYPHS` | `rich`, `vt` o `ascii` (ver la tabla siguiente). |

Sin `UI_TTY` los menús no se dibujan: se hacen preguntas numeradas con `read`,
que sirven por SSH lento, en `script`, en un registro o con la entrada redirigida.

## Los niveles de símbolos

La consola de Linux (el TTY real, `Ctrl+Alt+F3`) tiene una fuente limitada:
muestra bien acentos, `─ │ █ ░ • · ↑ ↓ ← → ► ◄`, pero puede no tener `✓ ✗ ▶ ◀ ╭ ╮`.
Por eso hay tres juegos:

| Nivel | Cuándo se usa | Marcas | Cajas y barras | Puntero |
| --- | --- | --- | --- | --- |
| `rich` | Terminales gráficos (kitty, foot, alacritty…) | `✓ ✗ •` | `╭╮╰╯ ─ │` y `█ ░` | `▶ ◀` |
| `vt` | `TERM=linux` o un terminal `/dev/tty1`…`/dev/tty63` | `+ x •` | `┌┐└┘ ─ │` y `█ ░` | `► ◄` |
| `ascii` | `TERM=dumb`, o un locale sin UTF-8 | `+ x *` | `+ - |` y `# .` | `> <` |

Además, en el nivel `vt` el texto atenuado (`C_DIM`) se dibuja como negro
brillante, porque la consola de Linux no tiene un atenuado real, y los fondos de
botón usan negrita en vez de los colores brillantes `90`–`97`.

Si el terminal tiene menos de 30 filas se activa el modo compacto
(`UI_COMPACT`): los títulos de fase pasan de letras grandes de 5 filas a una
línea, para no llenar una pantalla de 24 filas. Con menos de 24 filas también
el título de bienvenida es una línea. Sin colores ni terminal interactivo
(un registro) las letras grandes tampoco se dibujan.

## Forzar un aspecto

La detección automática puede equivocarse (por ejemplo dentro de `tmux` sobre un
TTY real, o por SSH desde una consola). Para forzarla:

```bash
OOZE_UI=vt     ./install-oozedots.sh      # símbolos seguros de consola Linux
OOZE_UI=ascii  ./update-oozedots.sh       # solo ASCII, con colores
OOZE_UI=plain  ./uninstall-oozedots.sh    # sin colores, sin redibujado, solo ASCII
OOZE_UI=rich   ./install-oozedots.sh      # símbolos completos
NO_COLOR=1     ./install-oozedots.sh      # quita los colores, mantiene el resto
```

`plain` es lo más cercano a un registro: sin una sola secuencia de escape y con
preguntas numeradas.

## Bloques de `lib/ui.sh`

El archivo está dividido por bloques, en este orden. Cada uno empieza con una
línea `# ── Nombre ──`.

| Bloque | Qué contiene |
| --- | --- |
| **Interfaz compartida** | Evita cargar el archivo dos veces (`OOZE_UI_LOADED`). |
| **Detección del terminal** | Charmap UTF-8, consola Linux, `kbd_mode`, colores, `UI_TTY` y `OOZE_UI`. |
| **Símbolos** | Las variables `G_*` de cada nivel (`G_OK`, `G_ERR`, `G_H`, `G_FULL`, `G_PTR`…). |
| **Colores** | Las variables `C_*`; quedan vacías si no hay color. |
| **Tamaño** | `ui_measure` calcula `UI_COLS`, `UI_WIDTH` (máximo 76), `UI_ROWS` y `UI_COMPACT`; se vuelve a ejecutar si cambias el tamaño de la ventana (`SIGWINCH`). |
| **Fuente de letras grandes** | El mapa de 3×5 que dibuja `ui_big`. |
| **Texto y medidas** | `ui_repeat`, `ui_ascii`, `ui_clip`, `ui_wrapped`, `ui_center`, `ui_pad_center`. |
| **Bloques de título** | `ui_rule`, `ui_title`, `ui_big`, `ui_hero`, `ui_bar`, `ui_phase`, `ui_step`, `ui_wizard_section`. |
| **Mensajes** | `ui_intro`, `ui_task`, `ui_ok`, `ui_warn`, `ui_err`, `ui_info`, `ui_more`, `ui_yn`, `ui_badge`, `ui_row`, `ui_box`. |
| **Cursor y teclado** | `ui_cursor_hide`, `ui_cursor_show`, `ui_restore`, `ui_key`, `ui_auto`, `ui_question`. |
| **Botones Sí/No** | `ui_button_line`, `ui_buttons`, `ask_yes_no`. |
| **Menú de opciones** | `ui_menu_draw`, `ask_choice`. |
| **Selección múltiple** | `ui_multi_draw`, `multi_fallback`, `ask_multi`. |

## Funciones para usar en un script

| Función | Para qué sirve |
| --- | --- |
| `ui_hero "TÍTULO" "subtítulo" [tono]` | Bienvenida. El tono puede ser `cyan`, `green`, `yellow` o `red`. |
| `ui_phase "Nombre" ["MAYÚSCULAS"]` | Título de fase; usa `UI_PHASE_TOTAL` para la barra de progreso. |
| `ui_step "Nombre"` | Encabezado de paso con barra; usa `UI_TOTAL`. |
| `ui_title "Texto"` | Título de una línea. |
| `ui_ok`, `ui_warn`, `ui_err`, `ui_info`, `ui_task` | Líneas de estado con su marca. Si el texto no cabe en el terminal, se parte por palabras con sangría. |
| `ui_more "texto"` | Línea de detalle con sangría. **No se parte nunca**, porque aquí van los comandos para copiar y pegar. |
| `ui_row "Etiqueta" "Valor"` | Fila con puntos de relleno; el valor se recorta si no cabe. |
| `ui_box tono "Título" "línea"…` | Caja con borde; las líneas largas se parten por palabras. |
| `ui_badge ok\|warn\|err\|info "TEXTO"` | Etiqueta con fondo de color (en plano, `[TEXTO]`). |
| `ask_yes_no "Pregunta" y\|n ["ayuda"…]` | Botones SÍ/NO; devuelve 0 si es sí. |
| `ask_choice VAR "Pregunta" N ["ayuda"…] -- opción…` | Menú; `N` es la opción sugerida (desde 1). |
| `ask_multi ARRAY "Pregunta" ["ayuda"…] -- id\|Nombre\|Descripción…` | Selección múltiple; un `+` inicial marca la entrada. |
| `ui_restore` | Muestra el cursor y repone atributos y eco. Llámala desde el `trap` de salida. |

Teclas: `↑`/`↓` o `Tab` mueven, `Enter` confirma, el número elige en un menú,
`S`/`N` contestan Sí/No, y en el selector múltiple `Espacio` marca, `A` marca
todo y `N` limpia. Las secuencias con modificadores (por ejemplo `Shift+↓`) se
leen completas y no dejan teclas sueltas.

Un script que use la biblioteca puede definir una función `multi_installed ID`
que devuelva `true` o `false`; `ask_multi` la usa para añadir «(ya instalado)».

## Qué hace cada script con la interfaz

| Script | Carga la biblioteca desde | Detalles |
| --- | --- | --- |
| `install-oozedots.sh` | `$SCRIPT_DIR/lib/ui.sh` | Conserva su catálogo de programas, `ui_labels` y `multi_installed`. Cierra con cajas «Qué hacer ahora» y, si algo falló, «Estos componentes NO se completaron». |
| `update-oozedots.sh` | `lib/ui.sh` junto al script o en `~/dotfiles` | Resumen final con caja de pasos fallidos. |
| `uninstall-oozedots.sh` | `lib/ui.sh` junto al script o en `$DOTFILES` | Antes era texto plano. Ahora muestra bienvenida, caja informativa, estado de las opciones, botones de confirmación, un resumen por enlace y un total. Sin terminal interactiva sigue pidiendo `-y`. |

Los tres terminan con `trap … ui_restore EXIT`, así que `Ctrl+C` o un error
nunca dejan el cursor oculto.

Si falta `lib/ui.sh`, el script se detiene con un mensaje claro en vez de
ejecutarse a medias. La solución es volver a descargar los dotfiles
(`git pull`).

## Eventos y archivos relacionados

- `ui_event TEXTO` añade una línea a `$OOZE_EVENTS` si la variable existe;
  `ui_phase` y `ui_step` la usan. Ver [Aplicacion.md](Aplicacion.md).
- `lib/tui.sh` (pantalla completa, teclado, paneles) y `lib/catalog.sh`
  (catálogo de programas) los cargan `oozedots.sh` y, el segundo, el instalador.

## Cómo probarla

Cada nivel se puede ver sin cambiar de terminal:

```bash
OOZE_UI=vt    ./uninstall-oozedots.sh --dry-run
OOZE_UI=ascii ./uninstall-oozedots.sh --dry-run
OOZE_UI=plain ./uninstall-oozedots.sh --dry-run | cat -v     # no debe haber ^[
TERM=dumb     ./uninstall-oozedots.sh --dry-run
```

La prueba de verdad es abrir un TTY (`Ctrl+Alt+F3`), entrar y ejecutar el script
sin variables: debe elegir `vt` solo. Para anchos pequeños, comprueba con
`stty cols 40 rows 18`.

## Límites conocidos

- La consola de Linux debe estar en modo UTF-8 (lo normal en Arch y CachyOS). Si
  no lo está, la biblioteca lo detecta con `kbd_mode`, avisa y usa ASCII, pero
  los acentos de los textos seguirán saliendo mal hasta que ejecutes
  `unicode_start`.
- Dentro de `tmux` o `screen` sobre un TTY real, `TERM` no es `linux`; si ves
  cuadros vacíos usa `OOZE_UI=vt`.
- El selector múltiple necesita `filas del terminal >= entradas + 9`; con menos
  cae a la lista numerada en vez de desplazarse.
- Las líneas con comandos (`ui_more`) no se parten: en un terminal estrecho las
  parte el propio terminal, y copiarlas sigue funcionando.

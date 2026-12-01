# WIDGETS — widgets de escritorio

- Qué es
  - Widgets flotantes de escritorio (reloj, sistema, visualizador, marco de imagen, clima, pomodoro). `WidgetHost.qml` (Scope con IPC `widgets`) crea una `WidgetWindow` por widget activo; `WidgetConfig` guarda el estado (incluye el estado en memoria del panel rápido `quickOpen/quickId/quickMonitor` y del menú contextual `menuOpen/menuId/menuMonitor/menuX/menuY`); `WidgetRegistry` es el catálogo de tipos.
- Reloj: estilos y bloques en CLOCK.md (incluye los estilos serif `serif`, `serifday`, `serifstack`, `serifcal`, `serifshadow`) y los estilos `pixel` y `floral`.
- Archivos
  - `Modules/Widgets/WidgetHost.qml` → Scope raíz + `IpcHandler target "widgets"` (`list/types/add/remove/enable/disable/toggle/style/move/size/monitor/option/pomodoro/layer/edit/raise`).
  - `Modules/Widgets/WidgetRegistry.qml` → singleton: `types[]` (id/title/source/styles/size/styleSizes/defaults/ranges/styleOptions/pickers/needsNative), `get/has/sizeFor/optionVisible`. EL anexador: dar de alta un tipo es añadir una entrada aquí; `styleOptions` limita una opción a ciertos estilos (el editor la oculta en el resto); `styleDefaults` fija valores propios de un estilo (`optionsFor`, `styleDefaultKeys`) que `WidgetConfig.add/setStyle` aplican al crear o cambiar de estilo.
  - `Modules/Widgets/WidgetConfig.qml` → singleton: `widgets[]/byId/enabledIds`, `layer` (`bottom|background`), `widgetsEnabled/globalOpacity/globalBlur`, `add/remove/update/setStyle/setOption/setLayer`, `save/load/serialize/normalize/rebuild/clampToScreen` + señales `raiseRequested` y `widgetRemoved(id)`.
  - `Modules/Widgets/WidgetWindow.qml` → ventana por widget (mover/redimensionar en `editMode`).
  - `Modules/Widgets/WidgetBase.qml` → base de cada widget (`cfg/editMode`, `widgetId/widgetStyle/options`, `opt(key,def)`, `blurStrength`, `blurItems`, `registerBlur/unregisterBlur`).
  - Ajustes rápidos (panel lateral): `Settings/WidgetQuickSettings.qml` (ver SETTINGS.md) montado en `shell.qml` con un `LazyPopup` que escucha `WidgetConfig.quickOpen`. Dos formas de abrirlo: clic derecho sobre un widget (menú con «Ajustes rápidos», dibujado por `WidgetHost`) o el botón «Abrir» en Ajustes avanzados → Widgets (también `widgets quick open`).
  - Clic derecho: `WidgetWindow.contextArea` (solo botón derecho, el clic izquierdo sigue a los controles del widget) llama a `WidgetConfig.openMenu(id, monitor, x, y)`. La máscara de entrada de la ventana es ahora siempre el marco del widget, para poder recibir ese clic.
  - `Modules/Widgets/WidgetText.qml` → `Text` de todos los widgets. Usa `Text.CurveRendering` desde 24 px y `QtRendering` por debajo (ver «Render de texto»). Los widgets deben usarlo en lugar de `Text`.
  - `Modules/Widgets/WidgetCard.qml`, `Modules/Widgets/WidgetBlur.qml`, `Modules/Widgets/WidgetBorder.qml` → piezas visuales. `WidgetBlur` no dibuja nada: registra su silueta en `WidgetBase.blurItems` y `WidgetWindow` la convierte en `BackgroundEffect.blurRegion` (blur real del compositor, funciona con wallpaper animado; la intensidad la fija el WM y la opción `blur` solo activa/desactiva). `WidgetBorder` dibuja el anillo con degradado alrededor del widget.
  - `Modules/Widgets/clock/ClockWidget.qml`, `Modules/Widgets/sysinfo/SysInfoWidget.qml`, `Modules/Widgets/audiovisualizer/AudioVisualizerWidget.qml`, `Modules/Widgets/imageframe/ImageFrameWidget.qml`, `Modules/Widgets/weather/WeatherWidget.qml` + `Modules/Widgets/weather/WeatherService.qml` + `Modules/Widgets/weather/WeatherIcon.qml`, `Modules/Widgets/pomodoro/PomodoroWidget.qml` + `Modules/Widgets/pomodoro/PomodoroService.qml` → los 6 tipos.
  - `WeatherService` también lo usa OozeLock (`Modules/Lock/LockWeather.qml`, watcher `"lock"`; ver LOCK.md).
  - `Modules/Widgets/qmldir` → declara singletons (`WidgetRegistry`, `WidgetConfig`, `WeatherService`) y componentes (`WidgetBase`, `WidgetCard`, `WidgetBlur`, `WidgetBorder`, `WidgetWindow`, `WidgetHost`, `FusedClock` y sus piezas `PixelEdge`, `Sakura`, `Sparkle`). Las carpetas sin `qmldir` propio (`clock/`, `clock/parts/`) no resuelven tipos vecinos en Quickshell: todo tipo nuevo debe declararse aquí.
- IPC (Modules/Widgets/WidgetHost.qml target `widgets`)
  | target | función | efecto |
  |---|---|---|
  | `widgets` | `list` / `types` | lista instancias / tipos con estilos |
  | `widgets` | `add <tipo> <estilo>` / `remove <id>` | crear (devuelve id) / borrar |
  | `widgets` | `enable` / `disable` / `toggle <id>` | on/off |
  | `widgets` | `style <id> <estilo>` / `move <id> x y` / `size <id> w h` / `monitor <id> <nombre>` | geometría |
  | `widgets` | `option <id> <clave> <valor>` | opción (convierte `true/false`/número) |
  | `widgets` | `pomodoro <id> toggle\|skip\|reset\|restart` | control del pomodoro |
  | `widgets` | `layer bottom\|background` / `edit true\|false` / `raise` | capa / modo edición / traer al frente |
  | `widgets` | `freemove true\|false` / `arrange` / `border all\|none\|individual` | movimiento libre desde el escritorio / reordenar sin overlap / borde global |
  | `widgets` | `quick open\|close\|toggle\|left\|right\|side` | panel de ajustes rápidos: abrir/cerrar y lado |

  ```bash
  quickshell ipc -c OozeShell call widgets list
  quickshell ipc -c OozeShell call widgets types
  quickshell ipc -c OozeShell call widgets add clock minimal
  quickshell ipc -c OozeShell call widgets option <id> seconds true
  ```
  - Selectores (`pickers`): `{ clave: "image" }` añade el botón de explorar imágenes o carpetas a una opción de texto; `{ clave: "font" }` la muestra como selector de fuentes (`Settings/pages/WidgetFontPicker.qml`). `WidgetOptionGroup.pickerKind(key)` devuelve el tipo.
- Estado y datos
  - Singletons: `WidgetRegistry`, `WidgetConfig`, `WeatherService`, `PomodoroService` (`pragma Singleton`).
  - Persistencia en `~/.config/oozeshell/widgets.toml` (`WidgetConfig.file = Theme.prefsDir + "/widgets.toml"`): `{version, layer, widgetsEnabled, globalOpacity, globalBlur, globalBorder, freeMove, widgets[]}`. Campo nuevo `quickSide` (`left|right`, lado del panel rápido). Escritura con retardo 400 ms vía `writer` (`mv` atómico); lectura con `FileView watchChanges`.
  - `normalize()` fusiona `options` con `defaults` del tipo y recalcula tamaño con `sizeFor(type,style)`; `rebuild()` deriva `byId/enabledIds/allIds` (ignora tipos desconocidos). `clampToScreen()` recoloca un widget si su pantalla encogió o desapareció (se aplica al añadir, al cargar y al cambiar de monitor).
  - Pomodoro: estado en memoria por id (`PomodoroService.states`, el dashboard usa el id virtual `dashboard`); el aviso sale por `NotificationsBackend.pushAlarm` (toast `AlarmToast`, ignora «no molestar») y el sonido por `AlertSound.play` con las opciones `volume` (0-100) y `soundFile` (vacío = predeterminado); `testAlert()` dispara un aviso de prueba; al borrar un widget se descarta su estado (`WidgetConfig.widgetRemoved`).
- Dependencias
  - `WidgetHost` importa `COMMON`, `Services/Lang`, `Modules/Widgets/pomodoro`; `WidgetConfig` importa `COMMON` (`Theme.prefsDir`); cada widget lee `Theme` + `Translations`.
- Notas — cómo dar de alta un tipo nuevo vía WidgetRegistry
  1. Crear `Modules/Widgets/<tipo>/<Tipo>Widget.qml` basado en `WidgetBase` (leer opciones con `w.opt("clave", defecto)`).
  2. Añadir entrada en `WidgetRegistry.types`: `{id, title, source, styles[], size:[w,h], styleSizes:{}, defaults:{}, ranges:{}, pickers:{}}` (+ `needsNative:false`).
  3. Si necesita servicio con estado (clima/pomodoro), añadir singleton `<Tipo>Service.qml` y declararlo en `qmldir`; la página `Settings/pages/WidgetsPage.qml` lo lista solo con `defaults/ranges/pickers` (sin tocar UI).

- Shapes Material (ver MATERIAL.md): reloj analógico sobre `cookie12`, clima con `Modules/Widgets/weather/WeatherBadge.qml` (`cookie7`, declarado en `qmldir`), chips de sysinfo en `pixelCircle`, anillo del Pomodoro con `MdWavyRing`. En el visualizador la carátula vive solo al centro (`circular`, `pulse`) o en el cover del `player`; `centerCover` evita que la franja superior la dibuje una segunda vez.

- Render de texto
  - Síntoma: cifras y letras grandes (sobre todo serif) con bordes ondulados. Causa: el render por defecto (distance field) pierde precisión al escalar glifos grandes. `WidgetText` los dibuja como curvas (Qt 6.7+, el proyecto usa 6.11).
  - `WidgetText.curveFrom` (24) → vigilar. Si un texto pequeño se ve borroso, subirlo; si aparece ondulación en tamaños medianos, bajarlo. No usar `NativeRendering` con texto rotado (el reloj `serifstack` rota el día −90°).
  - `ClockWidget.TimeText` → vigilar. Es el punto donde se calcula el tamaño de la hora (`px`); un `pixelSize` fraccionario reintroduce temblor, por eso se redondea.

- Mover y redimensionar (`WidgetWindow.qml`)
  - Asas: 8 `MouseArea` centradas sobre el borde (esquinas 22 px, bordes 14 px), mitad dentro y mitad fuera del widget.
  - `mask` cambia según el estado: marco del widget (normal) → marco + `hitPad` 14 px (edición) → superficie completa (mientras se arrastra o redimensiona). Sin esto el compositor soltaba el puntero cuando el marco crecía más rápido que la máscara y el gesto se cancelaba.
  - `commitDrag/commitResize` guardan también en `onCanceled`, para que un gesto interrumpido no pierda el cambio.
  - `hitPad` y `grip.g/e` → modificables. Deben mantenerse coherentes: `hitPad` ≥ `g / 2`, o las asas exteriores dejan de recibir clics.
  - `mask` → vigilar. Es la pieza más delicada: dejar la máscara completa en reposo bloquearía los clics del escritorio y de los demás widgets.

- Novedades de widgets
  - Tipo `mpris` (reproductor) con 8 estilos → ver MPRIS.md.
  - `sysinfo` suma `cat`, `checker`, `tech`, `drip`, `ringlist`; `audiovisualizer` suma `glass`, `tech`, `drip`, `cat` (`VisualizerSkinned.qml`, con `cover` y `title` activados por `styleDefaults`).
  - Los marcos compartidos están en WIDGETSKINS.md; el reloj nuevo en CLOCK.md.
  - Todo componente nuevo debe declararse en `Modules/Widgets/qmldir`.
  - Los estilos nuevos del visualizador desactivan la franja antigua de portada y título (`stripOn`) y dibujan la suya, para no duplicarlos.

- Colores por widget
  - Opciones `colorBg`, `colorAccent`, `colorText`, `colorBorder` con selector (`Settings/pages/WidgetColorPicker.qml`). Ver WIDGETCOLORS.md.

- Rendimiento al redimensionar
  - `WidgetWindow.resizeStep` (8 px): el tamaño en vivo avanza en pasos, así el contenido se recalcula una vez cada 8 px y no en cada movimiento del ratón. Al soltar se guarda el tamaño ya ajustado.
  - `WidgetSkin` (checker): cuadrícula fija de 64 celdas (36 visibles), independiente del tamaño; antes se recreaban cientos de rectángulos.
  - `ClockDesigns` `StackDigits.shadow`: apagado por defecto (la sombra es una capa que se vuelve a dibujar en cada cambio); solo `stacked` y `stackorbit` la usan.
  - `ClockDesigns` `Tile`: el tamaño de letra se calcula con una fórmula, sin `fontSizeMode: Fit`.

## Redimensionado, alineación y ajuste

- Al arrastrar una manija, el contenido no se recalcula en cada movimiento: `WidgetWindow` lo mantiene al tamaño inicial dentro de `stage` y lo escala por GPU hasta el tamaño en vivo. Al soltar se aplica el tamaño real y el contenido se redistribuye una sola vez. El blur del compositor se pausa mientras dura el arrastre.
- `ClockDesigns`: la unidad `u` ya no reserva el ancho del globo de fecha cuando la fecha está oculta; `orbit` usa casi todo el ancho sin fecha; los dígitos de `stack` y `stacked` llenan un 94 % × 84 % del cuadro.
- Alineación: las opciones `alignX` (`left` | `center` | `right`) y `alignY` (`top` | `center` | `bottom`) de cualquier widget desplazan el contenido hacia ese lado del cuadro. Se calculan midiendo el contenido pintado (`WidgetWindow.measure`) 300 ms después de cada cambio de configuración; no se remiden con cada tick del reloj. Si el widget tiene un panel que ocupa todo el cuadro, no se desplaza nada.
- Ajuste: `WidgetConfig.fit(id)` reduce el cuadro al contenido medido (margen de 6 px) y mueve la posición para que el contenido no se mueva. Con un panel a cuadro completo no hace nada. Conviene aplicarlo una sola vez: el contenido se reescala al nuevo cuadro.
- IPC: `widgets fit <id>` y `widgets align <id> <left|center|right> <top|center|bottom>`.
- Ajustes → Widgets → editor: dos filas de alineación y el botón «Ajustar el cuadro al contenido».

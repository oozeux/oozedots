# SETTINGS — ajustes rápidos, ajustes avanzados e idioma

- Qué es
  - Tres piezas: paneles rápidos sueltos (`BarSettings`, `LauncherSettings`, `TerminalSettings`, `TodoAlarmSettings`), ventana grande `AdvancedSettings.qml` (categorías de `SettingsRegistry` + páginas en `Settings/pages/`), e idioma (`Services/Lang/Translations` + `LanguagePicker`).
  - `Core/Ipc/SettingsIpc.qml` y `Core/Ipc/LangIpc.qml` exponen los targets IPC `settings` (niveles de UI) y `lang` (idioma); la ventana avanzada cuelga del flag `advancedSettingsOpen`.
- Archivos
  - `Settings/AdvancedSettings.qml` → ventana de tamaño fijo según `Theme.settingsSizes` (`open/targetScreen/category/query`): sidebar agrupado por `group`, buscador con índice (`searchIndex/searchHay/searchResults`), navegación por teclado `kb*`, editor HyprMonitors (`hm*` → `monitors.lua` + `hyprctl reload`). Es la única categoría que sigue inline; el resto vive en `Settings/pages/`.
  - `Settings/SettingsRegistry.qml` → singleton: `allCategories[]` (id/group/icon/titleKey/page/sections con keywords, en el orden del sidebar), `groupLabel(group)`, `byId/iconOf/titleKeyOf/pageOf`, `searchEntries`.
  - `Settings/pages/` → páginas migradas: `AboutPage`, `AgendaPage`, `AppearancePage`, `AudioPage`, `BarPage`, `DashboardPage` (ver DASHBOARD.md), `DefaultAppsPage` (ver DEFAULTAPPS.md), `DockPage`, `GeneralPage`, `GlobalManagerPage`, `HidePage` (ver HIDE.md), `InterfacePage`, `KeybindsPage`, `LauncherPage`, `NightLightPage` (ver NIGHTLIGHT.md), `OozeLockPage` (ver LOCK.md), `PowerMenuPage`, `ProfilePage`, `QuickBarPage`, `SuwayomiPage` (ver SUWAYOMI.md), `WallpapersPage`, `WidgetsPage`.
  - `Settings/WidgetQuickSettings.qml` → panel lateral compacto de ajustes de widgets (ver WIDGETS.md). Ventana layer-shell pegada a un borde (`WidgetConfig.quickSide`), del ancho justo (`380 × Theme.settingsTextScale` px) y sin máscara fuera del panel, así el resto del escritorio sigue interactivo. Se cierra solo con Esc o con su botón; el botón de flecha cambia el lado.
  - `Settings/pages/WidgetEditorBody.qml` → cuerpo de edición de un widget (estilo, monitor, posición/tamaño, opciones); lo comparten `WidgetsPage` y `WidgetQuickSettings`. `Settings/pages/WidgetOptionGroup.qml` y `Settings/pages/WidgetGlobalRow.qml` son sus piezas.
  - `Settings/BarSettings.qml`, `Settings/LauncherSettings.qml`, `Settings/TerminalSettings.qml`, `Settings/TodoAlarmSettings.qml` → paneles rápidos independientes (`open/targetScreen`).
  - `Settings/SettingsPage.qml`, `Settings/SettingsSection.qml`, `Settings/SettingsBtn.qml`, `Settings/SettingsPanelTitle.qml` → piezas reutilizables de las páginas.
  - Estructura común de toda página: `SettingsSection` (título + ayuda `(?)`) → `SettingsRow` (etiqueta con ayuda `(?)` a la izquierda, control a la derecha; `stacked` baja el control debajo) → control. Controles: `SettingsSwitch` (booleanos), `SettingsChoice` (2-4 opciones), `SettingsChips` (muchas opciones), `SettingsList` (desplegable con lista desplazable, para listas largas como los modos de monitor), `ScaleSlider`, `NumberStepper`, `LevelPicker`, `SettingsField`, `SettingsBtn`/`SettingsIconBtn` (acciones), `SettingsValue` (solo lectura) y `SettingsNote` (avisos). Orden dentro de una página: motor/estado → posición/layout → apariencia → comportamiento → avanzado/herramientas. Las filas deben conservar su `titleKey`: la búsqueda salta a ellas por texto.
  - `Settings/FontPicker.qml`, `Settings/LevelPicker.qml` (`count` = nº de niveles fijos, 5 por defecto), `Settings/ScaleSlider.qml`, `Settings/NumberStepper.qml`, `Settings/ImageBrowser.qml` → controles reutilizables.
  - `Services/Lang/Translations.qml` → singleton: `current` (`"en"` por defecto), packs `LangEn/LangEs`, `t(key)`/`tw(key,wm)`/`sections()`/`vimSections()`, `availableLanguages`, `localeCode` (`en_US`/`es_ES`, para fechas con `Qt.locale(...)`).
  - `Services/Lang/LanguagePicker.qml` → selector (`open/current/targetScreen`, señal `languageChosen(code)`).
  - `Services/Lang/languages/` → `LangEn.qml`, `LangEs.qml` (un objeto con `code/name/strings/sections/vimSections` cada uno).
- IPC (Core/Ipc/SettingsIpc.qml target `settings`, Core/Ipc/LangIpc.qml target `lang`):
  | target | función | efecto |
  |---|---|---|
  | `settings` | `toggle` / `open` / `close` | ventana de ajustes avanzados |
  | `settings` | `get` | JSON `{font,bar,window,settingsSize}` (niveles `Theme` + tamaño de la ventana de ajustes: `min\|compact\|normal\|large`) |
  | `settings` | `setUi <n>` | `Theme.setInterfaceLevel(n)` (barra + ventanas) |
  | `settings` | `setLevel font\|bar\|window <n>` | `Theme.setLevel(kind,level)` |
  | `settings` | `reset` | `Theme.resetLevels()` |
  | `settings` | `setSize <0-3>` / `resetWindow` | tamaño de la ventana de ajustes (0 mínimo · 1 compacto · 2 normal · 3 grande) |
  | `lang` | `set <code>` / `get` / `list` / `togglePicker` | idioma (`en/es`) |

  ```bash
  quickshell ipc -p .../shell.qml call -- settings toggle
  quickshell ipc -p .../shell.qml call -- settings setLevel font 4
  quickshell ipc -p .../shell.qml call -- lang set es
  quickshell ipc -p .../shell.qml call -- lang list
  ```
- Estado y datos
  - Singletons: `SettingsRegistry`, `Translations` (`pragma Singleton`). Niveles y preferencias viven en `Theme` (`~/.config/oozeshell/ui.toml`, `prefsDir = $HOME/.config/oozeshell` en `COMMON/Theme.qml:1916`).
  - Idioma: `shell.qml` guarda `currentLang` con `StateStore.set("lang", code)` en `~/.cache/oozeshell/state.toml` (`Core/StateStore.qml`); `onCurrentLangChanged` lo propaga a `Translations.current`, lo que re-evalúa todos los `t()` por binding.
  - `AdvancedSettings` no persiste nada propio: escribe a través de `Theme`, `WM`, `AudioService` y genera `~/.config/hypr/modules/hardware/settings/monitors.lua`.
- Dependencias
  - `SettingsRegistry` importa `Services/Lang` + `COMMON`; `AdvancedSettings` importa `COMMON`, `Services/Lang`, `Services/Agenda`, `Modules/Appearance`, `Services/OozeAudio/data`, `Services/Audio`.
  - `Translations` importa `languages` (los 2 packs); claves nuevas de sidebar: `setGroupUser/Look/Desktop/System`, `setEnable`, `setGeneral`; categorías con `requires: "monitorEditor"` se filtran por `WM.has()`.
- Notas
  - Añadir categoría = una entrada en `SettingsRegistry.allCategories` (+ `Settings/pages/<Nombre>Page.qml` si necesita página propia); el buscador la indexa solo con `titleKey/sections/rows` y keywords `kw`.
  - Añadir idioma = nuevo `LangXx.qml` con las mismas claves + pack en `Translations.qml`; las claves sin traducir devuelven la clave (`t()` filtra `searchIndex` así).

- `Settings/pages/OozeLockPage.qml` (categoría `oozelock`, grupo Escritorio) agrupa todo lo de la pantalla de bloqueo: fondo (modo, imagen, desenfoque, oscurecido), reloj e información, posición de widgets, clima y reproductor. Las opciones viven en `LockConfig` (`~/.config/oozeshell/lock.toml`); el fondo sigue en `Theme`. `GeneralPage` ya no contiene la sección de bloqueo.

- `Settings/pages/BarPage.qml` incluye la sección **Módulos** (picker de qué va en cada isla de la barra y en qué orden); ver `Docs/Architecture/BAR.md`.

- Tamaño de la ventana de ajustes (4 niveles fijos)
  - `Theme.settingsSizes` define cada nivel: `w/h` de la ventana, `content` (ancho máximo del detalle) y `text` (multiplicador de fuente). Se elige en Interfaz → Ventana de ajustes con un `LevelPicker` de 4 segmentos y se guarda en `ui.toml` como `settingsSize` (0-3, por defecto 2).
  - No hay escalado artificial: `AdvancedSettings.winW/winH` son píxeles reales (limitados al área libre de la pantalla) y el texto usa `Theme.sfs(px)` = `round(px × fontScale × settingsTextScale)`, un `pixelSize` entero que Qt rasteriza nítido. Todos los controles de `Settings/` usan `sfs`; `SectionLabel` recibe `textScale: Theme.settingsTextScale`. Los paneles sueltos `BarSettings`, `LauncherSettings` y `TerminalSettings` siguen con `Theme.fs`.
  - La ventana mide lo mismo que su tarjeta y su máscara de entrada es solo la tarjeta: ya no hay capa a pantalla completa, por eso un clic fuera no la cierra. Se cierra con Esc o con su botón.
  - `Settings/SettingsScrollBar.qml` es la barra de desplazamiento de Ajustes avanzados (lista de categorías y detalle): pista de 18 px de zona activa con pulgar de 10 px; un único `MouseArea` cubre toda la barra y `hitInset` px más hacia el interior (en el detalle, junto al borde de la ventana, la zona que responde quedaba corrida respecto de lo dibujado) y resuelve el arrastre del pulgar y el clic en la pista (salta y sigue arrastrando), con resalte al pasar el ratón. Recibe el `Flickable` en `flickable` y márgenes en `topInset/bottomInset`. Debe ser hermana del `Flickable`, nunca hija suya (el `Flickable` intercepta los clics de sus hijos): en el detalle, `flick` va dentro de un `Item` que lleva el `Layout.*` y la barra. Las ventanas y el panel lateral (`sideW`) son ~40 px más anchos que antes y el detalle reserva `pad` suficiente para que la barra no pise el contenido.
  - Centrado con barra: `detailCol` (la columna del detalle en `AdvancedSettings.qml`) se centra en `usableWidth`, que es el ancho del `Flickable` menos `barReserve` (distancia del borde de la ventana al borde visible del carril: mitad de la zona de 18 px + mitad del pulgar + `edgeGap`, es decir 17 px con el pulgar de 10; solo mientras la barra es desplazable; `detailBar` es el `id` de la barra del detalle). Así el hueco a la izquierda, entre el riel de categorías y las tarjetas, es igual al de la derecha entre las tarjetas y el carril que se ve. Si la página cabe sin desplazarse, la barra no existe y el contenido se centra en todo el ancho. `barReserve` se asigna desde `onScrollableChanged` de la barra y no con un binding: la altura del contenido depende del ancho y el ancho depende de `barReserve`, y un binding cerraría un ciclo («binding loop»). Con el manejador, aparecer la barra estrecha el contenido una sola vez; estrecharlo no lo acorta, así que no vuelve a oscilar.
  - Foco de teclado: `Exclusive` los primeros 250 ms tras abrir (para que Esc y escribir funcionen al instante) y luego `OnDemand`, de modo que al hacer clic en otra ventana o widget el teclado vuelve a ella.
- `Settings/pages/CapturePage.qml` (categoría `capture`, grupo Escritorio) agrupa carpetas, formato de capturas, grabación de pantalla (formato, fps, calidad, audio, VAAPI, cuenta atrás), avisos y comprobación de herramientas. Las opciones viven en `CaptureConfig` (clave `capture` de `~/.config/oozeshell/config.toml`). `Settings/FolderField.qml` es el campo de carpeta con explorador. Ver CAPTURE.md.
- `Settings/pages/TerminalPage.qml` (categoría `terminal`, grupo Aspecto) busca los dotfiles de terminal, cambia la opacidad de cada terminal y edita el prompt de starship. `Settings/pages/FastfetchPage.qml` (categoría `fastfetch`, grupo Aspecto) controla fastfetch: encendido, logo, tipo de entrada, márgenes, estilo y logo ANSI (ver FASTFETCH.md). Las opciones viven en los propios dotfiles y en `~/.config/oozeshell/terminal.toml`; el acceso es `Services/Terminal/TerminalConfig.qml`. Ver TERMINAL.md.

- Modo lateral de Ajustes avanzados
  - `Theme.settingsSideMode` (bool) + `Theme.settingsSide` (`left|right`) se guardan en `ui.toml` (`settingsSideMode`, `settingsSide`); `Theme.settingsDockMode` los resume en `window|left|right`. API: `setSettingsSideMode(on)`, `setSettingsSide(side)`, `toggleSettingsSide()`, `setSettingsDockMode(mode)`.
  - Es la misma `AdvancedSettings.qml` en otra forma (no hay una segunda ventana): con `sideMode` el `PanelWindow` se ancla arriba/abajo y al borde elegido (`430 × Theme.settingsTextScale` px de ancho, `exclusiveZone: 0`, máscara = tarjeta), así el escritorio sigue interactivo. Las páginas de `Settings/pages/` se cargan igual (mismo `host`); el título de cada página se oculta (`showTitle`) porque lo muestra el selector.
  - El cuerpo es un `GridLayout`: en ventana 3 columnas (barra lateral · divisor · detalle); en lateral 1 columna con `Settings/SettingsSideNav.qml` encima del detalle. El buscador (`searchInput`) se reparenta a su propia fila bajo el encabezado.
  - `Settings/SettingsSideNav.qml` → selector compacto: flechas anterior/siguiente, botón con la categoría actual y cuadrícula de 2 columnas agrupada por `group` que se despliega en línea (se cierra al elegir). Se oculta mientras hay una búsqueda activa. Navegación por teclado: sus controles forman la zona `side` (`sideHost`).
  - `Settings/SettingsDockBtn.qml` → botón redondo del encabezado (dock lateral · cambiar lado · volver a ventana); `Settings/CatIcon.qml` dibuja `shape:dockleft`, `shape:dockright` y `shape:dockwindow`.
  - Se elige en Interfaz → Ventana de ajustes → Modo, o con los botones del encabezado. IPC: `settings dock window|left|right|toggle|swap`; `settings get` devuelve también `dock`.

## SettingsChoice: simetría

`SettingsChoice.qml` calcula `natural` como relleno (6) + ancho de cada opción (`optWidth`, redondeado hacia arriba) + separaciones, sin margen extra. El `Flow` interno se centra con `childrenRect`, de modo que el espacio a izquierda y derecha de las pastillas es el mismo en todos los ajustes que lo usan.

## Rediseño de páginas: fuente de color y previsualización de la barra

- `Settings/pages/AppearancePage.qml` ordena sus secciones como: Fuente de color (`SettingsSourceCards` + modo de tema en Automático o sincronización con el sistema en Paletas) → Galería de paletas (solo en modo Paletas) → Estilo de interfaz → CoOzey → Hyprland. Ver PALETTES.md.
- `Settings/BarPreview.qml` dibuja un monitor en miniatura leyendo `Theme.barPosition`, `Theme.barFloatingPref` y `Theme.islandsPref`; la barra se anima al cambiar. Los cuatro bordes de la pantalla son zonas de clic que llaman a `Theme.setBarPosition`. No guarda estado propio.
- `Settings/pages/BarPage.qml` divide lo que antes era una sola sección «Barra» en: Posición y estilo (preview + posición, flotante, islas) → Disposición (fusión y modular) → Colores y estilo (mixto, tonal, bandeja) → Visibilidad (ocultar, revelar, marco). Las filas conservan sus `titleKey`; `SettingsRegistry` indexa cada sección nueva y las filas de Workspaces tienen su propia entrada.
- Regla de organización: un ajuste vive en una sola página y en una sola sección; cada sección agrupa por intención (qué es, dónde va, cómo se ve, cuándo aparece).

## Piezas base del rediseño

- `SettingsSection.icon` (opcional): chip con icono junto al título de la sección. Se usa con glifos Nerd Font ya presentes en el proyecto o con `shape:`.
- `Settings/SettingsGrid.qml`: rejilla de hasta 2 columnas iguales para secciones pequeñas; pasa a 1 columna cuando el ancho no da `minColumnWidth` (400 px) por columna. Las secciones con anchos grandes (galerías, listas, exploradores) van fuera de la rejilla.
- Pie de página global: `AdvancedSettings` muestra la nota `advAutoSaveNote` bajo cualquier página cargada; una página con ajustes que requieren reinicio debe marcarlo en la fila afectada.
- `AdvancedSettings.detailScrollY` y `detailContent` exponen el scroll del detalle a las páginas. `PaletteGallery` los usa para dejar fija la vista previa arriba mientras se desplaza la lista (`host: page.host`); otros controles pueden hacer lo mismo.
- Alturas: ninguna tarjeta de ajustes usa alto fijo para texto; `SettingsSourceCards` y las tarjetas de `PaletteGallery` se miden por contenido para que `Theme.settingsTextScale` no recorte el texto.

## Selector de niveles y página de perfil

- `LevelPicker.qml` ya no es una barra segmentada: son tarjetas iguales (`RowLayout`) con «Aa» creciente alineado por la base, nombre opcional (`showNames`) y la activa con borde y texto primarios. Mantiene la API (`level`, `count`, `names`, `showNames`, `picked(index)`), así que sirve igual para tamaño de interfaz, ajuste fino (Fuente/Barra/Ventanas) y tamaño de la ventana de ajustes.
- `InterfacePage`: las animaciones del shell usan claves traducidas (`uiAnimTitle/Normal/Minimal/Off`) y el ajuste fino muestra una muestra de texto real (`uiPreviewSample`) con la conversión `13 px → sfs(13) px`.
- `ProfilePage`: tarjeta superior con foto grande, nombre, usuario de Linux y estado, con los botones de cambiar/quitar. El explorador de imágenes aparece como sección solo mientras se elige foto. Nombre para mostrar y vista previa (cómo se ve el nombre con la foto) van en `SettingsGrid`.

## Marco de pantalla (Interface)

- `Settings/FrameStyleCards.qml`: dos tarjetas con vista previa dibujada con `QtQuick.Shapes`. «Esquinas» muestra solo las cuatro piezas de esquina; «Completo» muestra un marco cerrado cuyo grosor y radio interior siguen a `Theme.frameThickness` y `Theme.frameCurveRadius` (escalados para la miniatura). La miniatura se atenúa si el marco está desactivado (`shown`).
  - El marco se pinta en rojo fijo (`markColor`, `#EF4444`) sobre un fondo neutro (`surfaceHigh` → `surface`) para ver de un vistazo qué zona ocupa. No es el color real del marco (que es `Theme.bg`).
  - Vigilar: `markColor` es fijo a propósito. Si se cambiara a un color del tema (p. ej. `Theme.error`), en algunas paletas volvería a perder contraste con el fondo de la miniatura.
- Radio y grosor son `ScaleSlider` (solo visibles con el estilo completo) y actualizan la vista previa al arrastrar.

## Rediseño: ayuda (?), insignias y agrupación

- **Ayuda `(?)`** (`Settings/SettingsHelp.qml`): `hint`/`hintKey` de una fila y `hintKey` de una sección ya no se escriben como texto; se muestran en un popup al pulsar el botón `(?)` junto al título. Con eso cada página pierde casi todo su texto fijo y las tarjetas quedan más bajas, también en vista compacta.
  - Excepciones: una fila sin título pone el `(?)` junto a su control; una sección sin título deja el hint inline; `inlineHint: true` (fila o sección) mantiene el texto visible y se usa solo para datos de estado (ruta del repo en `UpdaterPage`, medidas del monitor en el editor Hypr).
  - Una fila con `hint` pero sin control no tiene dónde colgar el `(?)`: usar `inlineHint: true`.
- **Insignias** (`Settings/SettingsBadge.qml`): píldora de estado (`kind`: `ok`, `accent`, `muted`). `SettingsSection.badge/badgeKind` la muestra en el encabezado; `GeneralPage` la usa para «Conectado» y el monitor activo.
- **Rejillas**: toda tarjeta lleva `icon` y las tarjetas pequeñas y afines van de dos en dos dentro de `SettingsGrid`. Las que llevan galerías, listas, exploradores o selectores anchos (matugen, imágenes del launcher, lista de atajos) siguen a ancho completo.
- **Vista compacta**: `SettingsGrid` cae a 1 columna cuando el detalle mide menos de 814 px, es decir, en la vista lateral y en los tamaños de ventana «mínimo» y «compacto». Las filas con sliders o choices anchos deben usar `stacked: true` para caber en media tarjeta.
- **Sidebar**: nuevo grupo `tools` (`setGroupTools`) con QuickSearch, PowerMenu, OozeLock, Agenda, Focus, Capture, Ocultar y Luz nocturna. `advCatMpris` pasa a «Reproductor» / «Media player» para que no se corte.

### Puntos a vigilar o que conviene modificar

| Dónde | Por qué vigilarlo |
|---|---|
| `SettingsHelp` → `parent: help.Window.window.contentItem` | El popup se reparenta a la raíz de la ventana para escapar del `clip: true` de `SettingsSection` y de la escala de la tarjeta. Si la raíz de `AdvancedSettings` cambia (por ejemplo otro `contentItem`) o la máscara de entrada deja de cubrir la tarjeta, el popup quedaría recortado o sin clics. |
| `SettingsHelp` → `mapToItem` en `Component.onCompleted` | La posición se calcula una sola vez al abrir y no sigue al botón. Si la página puede moverse con el popup abierto, hay que recalcularla; ahora se cierra con la rueda (`onWheel`) para evitarlo. |
| `SettingsHelp` y `Esc` | `Esc` cierra la ventana de ajustes completa porque `keyCatcher` lo atiende primero; cerrar solo el popup exigiría interceptar la tecla en `AdvancedSettings.kbKey`. |
| `SettingsRow` → `tight`, `flat`, `textW` | Dependen de `slot.implicitWidth` para decidir si el control baja bajo el texto. El `(?)` de filas sin título vive fuera de `slot` a propósito: si se mete dentro, cambia el cálculo y las filas saltan a modo plano antes de tiempo. |
| `SettingsRegistry.allCategories` (orden) | El sidebar y `SettingsSideNav` abren un grupo nuevo cada vez que cambia `group` entre entradas consecutivas. Un grupo debe ser contiguo; si se separa, su etiqueta se repite. |
| `SettingsGrid.minColumnWidth` (400) | Es el umbral que activa las dos columnas; si se baja, las tarjetas emparejadas se aprietan en la ventana «compacta». |
| Claves de `titleKey` en las filas | La búsqueda salta a una fila por su texto; al añadir título a filas que antes no lo tenían (`GeneralPage`) hay que registrar la clave en el índice de `AdvancedSettings` si se quiere que aparezca al buscar. |

## Rediseño: Apariencia compacta y Acerca de adaptable

### Fuente de color y tema en una sola tarjeta

- La sección «Tema» ya no existe. Su contenido vive dentro de «Fuente de color» (`AppearancePage.qml`) y cambia según la fuente elegida:
  - Automático (matugen): fila «Modo de tema» (`SettingsChoice` Oscuro / Claro / Colorido) y, solo con Colorido, la fila «Intensidad del fondo» (`ScaleSlider`).
  - Paletas: nota breve (`advPaletteManualHint`) y el interruptor «Aplicar al sistema». El modo de tema no aplica con una paleta fija, así que su fila se oculta y ya no hace falta la nota `themeModePalettesNote` (eliminada de `LangEn`/`LangEs`, igual que `themeSection`).
- `themeModeLabel` ahora dice «Modo de tema» / «Theme mode» porque la fila ya no cuelga de un título «Tema».
- Búsqueda (`AdvancedSettings.searchIndex`): las filas `themeModeLabel` y `themeColorfulDepth` apuntan a la sección `advColorSourceTitle`, y la entrada `advColorSourceTitle` reemplaza a la antigua `advPaletteTitle` con palabras clave de fuente, matugen y paletas.

### SettingsSourceCards compactas

| Bloque | Qué hace |
|---|---|
| `RowLayout` raíz | Reparte las tarjetas a partes iguales con 8 px entre ellas. API sin cambios: `model` (`value/icon/label/sub/enabled`), `current`, `picked(value)`. |
| Tarjeta (`SkinRect`) | Alto = contenido + 20 px (antes: columna centrada con icono de 20 px, más de 100 px de alto). Activa: fondo y borde primarios. |
| Chip de icono | Cuadro de `sfs(30)` con el glifo; en la tarjeta activa se rellena con el color primario. |
| Texto | Nombre en negrita y subtítulo debajo, ambos con `elide`, de modo que caben incluso en la vista lateral (~170 px por tarjeta). |

### SettingsSection: slot `actions`

- `SettingsSection.actions` coloca botones en el encabezado, a la derecha del título y antes del `(?)`. Si ningún hijo está visible el contenedor se oculta y no añade espacio.
- Sirve para acciones que afectan a toda la tarjeta (copiar, refrescar). Las secciones existentes no cambian.

### SettingsInfoGrid

- `Settings/SettingsInfoGrid.qml` (registrado en `Settings/qmldir`): rejilla de datos de solo lectura para páginas informativas.
- Modelo: `[{ key, value, icon }]`. Cada celda es un `SkinRect` con chip de icono, nombre pequeño y valor en negrita (máximo dos líneas, `WrapAnywhere`, con `elide`).
- Columnas: `floor((ancho + 10) / (minCellWidth + 10))` limitado entre 1 y 3, con `minCellWidth` = 220 px. Con el tamaño «normal» (detalle ~920 px) salen 3 columnas; en «compacto» y «mínimo», 2.

### SettingsInfoList

- `Settings/SettingsInfoList.qml` (registrado en `Settings/qmldir`): lista compacta de datos de solo lectura. Es un único panel (`SkinRect`) con una fila por dato: icono, nombre en columna fija (`sfs(72)`) y valor en negrita (máximo dos líneas).
- Modelo: `[{ key, value, icon }]`, el mismo que `SettingsInfoGrid`.
- Columnas: 2 cuando el panel mide al menos `2 × minColWidth + 48` px (minColWidth = 200), si no 1. Las filas comparten altura por renglón y se separan con una línea fina, sin tarjetas individuales.
- Sustituye a `SettingsInfoGrid` en `AboutPage`. Ese componente sigue registrado pero ya no lo usa nadie; se puede borrar en una limpieza aparte.

### AboutPage: dos presentaciones

- `infoSec.wide` es verdadero cuando el ancho interior de la sección es de 450 px o más. Decide qué se dibuja:
  - Expandida (`wide`): botones de copiar y refrescar en el encabezado de la sección y los datos en `SettingsInfoList`. Se elimina el hueco enorme entre el nombre y el valor que dejaban las filas a ancho completo.
  - Compacta (vista lateral, por debajo de 450 px): sin cambios respecto al diseño anterior: fila «Copiar» y una `SettingsRow` por dato con icono y valor a la derecha. Los datos largos (CPU, Quickshell) bajan solos debajo del nombre por la lógica `tight` de `SettingsRow`.
- La fuente de datos es la misma en ambos casos (`page.aboutRows`), así que copiar al portapapeles no depende de la presentación.

### Puntos a vigilar

Cualquier fallo favor de reportar.

| Dónde | Por qué vigilarlo |
|---|---|
| `AboutPage` → umbral `450` | La lista necesita `2 × minColWidth + 24 (separación) + 24 (márgenes)` = 448 px para dibujar 2 columnas. Si se sube `minColWidth` por encima de 200 sin subir el umbral, entre 450 y el nuevo mínimo la vista expandida quedaría en 1 columna. |
| `SettingsInfoList` → valores largos | CPU y Quickshell se parten en dos líneas y estiran toda la fila (también la celda vecina). Si molesta, la mejora sería que esos datos ocupen las dos columnas. |
| `AboutPage` → botones duplicados | Los botones del encabezado y los de la fila «Copiar» son los mismos en dos sitios y solo uno es visible a la vez; si se cambia uno hay que cambiar el otro. |
| `SettingsSection.actions` | Los hijos deben ocultarse con su propia propiedad `visible` para que el contenedor deje de ocupar espacio. |

Modo cristal: la tarjeta de `AdvancedSettings` usa `Theme.panelBg` y registra su blur (`GlassRegion`); las tarjetas y controles (`MdTokens`) se vuelven translúcidos con `Theme.glassCtl`.

# DASHBOARD — panel central con secciones conmutables (barra y píldora)

- Qué es: contenedor único (`Modules/Dashboard/Dashboard.qml`) con una cabecera de iconos y **una
  sección visible a la vez** (energía, reproductor, rendimiento, audio, avisos, enfoque, calendario,
  accesos rápidos y —si el WM no trae vista general nativa— workspaces). Lo usan los dos modos:
  - **Barra**: `Modules/Dashboard/DashboardPanel.qml` (`FusedWindow` + `FusedPanel`, namespace
    `oozeshell-dashboard`); solo activo en modo barra.
  - **Píldora**: `Modules/Pill/Pill.qml` (el mismo `Dashboard` dentro del cuerpo de la píldora, con
    `backMode: true`: la misma fila de iconos de `DashboardHeader`, flanqueada por el botón ✕ y la pista
    `Esc` de `DashboardBack`).
  Ambos comparten estado (`AppState.dashboardOpen` / `dashboardScreen` / `dashboardSection`) y el
  mismo `Dashboard.qml`. El antiguo `Modules/Menu/Menu.qml` ya no existe: `Modules/Menu/` conserva solo
  los componentes compartidos `Sparkline.qml` y `SystemStats.qml`.
- Archivos:
  - `Modules/Dashboard/Dashboard.qml` → contenedor: orden de secciones, dos ranuras (`slotA`/`slotB`)
    con transición deslizante, precarga y reenvío de teclas (`handleKey` delega en la sección)
  - `Modules/Dashboard/DashboardHeader.qml` → cabecera estilo launcher: fila de iconos y, **solo en el
    item activo**, su etiqueta (ver «Medidas»). Se muestra en barra y en píldora
  - `Modules/Dashboard/DashboardBack.qml` → solo en píldora (`backMode`): botón ✕ a la izquierda y la
    pista `Esc` a la derecha, con la fila de iconos entre ambos; emite `backRequested` (cierra el panel)
  - `Modules/Dashboard/DashboardSections.qml` → lista única de secciones (`all`, `forBar`, `forPill`) y
    reglas de ocultación (`covered`, `shownFor`); la usan la cabecera y `DashboardIpc`
  - `Modules/Dashboard/DashboardTile.qml` → ficha compacta (icono, título y estado) usada por Ajustes en modo píldora
  - `Modules/Dashboard/DashboardNav.qml` → movimiento por cuadrícula con el teclado (ver «Teclado»)
  - `Modules/Dashboard/DashboardPanel.qml` → host de barra (`notifsShown`, montaje sobre `FusedWindow`)
  - `Modules/Dashboard/DashboardPower.qml` → energía/sesión
  - `Modules/Dashboard/DashboardMpris.qml` → reproductor (reutiliza `MPRIS`)
  - `Modules/Dashboard/DashboardPerformance.qml` → CPU/RAM/GPU (reutiliza `Backends/SystemMonitor` y
    `Modules/Menu/Sparkline.qml`)
  - `Modules/Dashboard/DashboardAudio.qml` → audio (reutiliza `Services/Audio`)
  - `Modules/Dashboard/DashboardNotifications.qml` → centro de avisos (solo barra)
  - `Modules/Dashboard/DashboardFocus.qml` (alto reducido; publica `minHeight`, que `Dashboard.sectionMinH` usa en lugar de `minContentH` en píldora) → página Enfoque: `DashboardPomodoro.qml` +
    `DashboardTodo.qml` en una sola fila
  - `Modules/Dashboard/DashboardCalendar.qml` → calendario/agenda (reutiliza `Services/Agenda`)
  - `Modules/Dashboard/DashboardQuickAccess.qml` → accesos rápidos (red, bluetooth, brillo, ajustes…)
  - `Modules/Dashboard/DashboardPomodoro.qml`, `DashboardTodo.qml` → piezas de Enfoque
  - `Modules/Dashboard/DashboardHome.qml` → página **Inicio** (barra y píldora): datos compartidos (reloj,
    saludo, `SystemStats`, tareas de hoy) y carga del estilo elegido según el modo; ver «Inicio»
  - `Modules/Dashboard/HomeProfile.qml`, `HomeCompact.qml`, `HomeGallery.qml` → estilos de Inicio de
    píldora (también disponibles en barra)
  - `Modules/Dashboard/HomeControl.qml` → estilo **Control**, propio de la barra; ver «Inicio (barra)»
  - `Modules/Dashboard/HomeCard.qml`, `HomeAvatar.qml`, `HomeIdentity.qml` (saludo, reloj, fecha y chip de eventos), `HomeRing.qml` (tarjeta con `HomeGauge`), `HomeMedia.qml`, `HomeVolume.qml`,
    `HomeToggles.qml`, `HomeButtons.qml`, `HomeSlider.qml` → piezas de Inicio compartidas
    (`HomeSlider` es el control deslizante arrastrable que usan el audio del estilo compacto y el brillo)
  - `Modules/Dashboard/HomeGauge.qml`, `HomeBrightness.qml`, `HomeNotifs.qml`,
    `HomeMediaWide.qml` → piezas del estilo Control (`HomeGauge` también la usa el estilo Compacto)
- Secciones por modo (`DashboardSections.all` + `barExcluded` / `pillExcluded`):
  - **Barra** (`barExcluded = ["power", "mpris"]`, 7 items; `home` también se excluye si Inicio de barra
    está desactivado): `home`, `performance`, `audio`, `notifs`, `focus`, `calendar`, `quickaccess`.
  - **Píldora** (`pillExcluded = ["notifs"]`, 8 items): `home`, `power`, `mpris`, `performance`, `audio`,
    `focus`, `calendar`, `quickaccess`. `home` se oculta si Inicio está desactivado en Ajustes. La sección de avisos no se muestra porque la
    píldora ya tiene su propia lista (`Modules/Pill/PillNotifications.qml`).
  - Además, cada modo puede ocultar secciones desde Ajustes (ver «Secciones activables»).
  - Las exclusiones viven en `DashboardSections.qml`. Una sección nueva se registra en `all`, en
    `Dashboard.urlFor` y con su clave `dashboardSectionX` en `LangEs`/`LangEn`.
- IPC: sin target propio. Se controla a través de `AppState` y de los targets que **redirigen** al
  dashboard: `menu toggle` (accesos rápidos), `dashboard toggle <sección>` (cualquier sección del modo actual); `toggle/open performance` se redirige a `home` cuando Inicio está activo y cubre Rendimiento (`DashboardIpc.resolve`), `audio` (sección Audio), `agenda` y clic derecho del reloj
  (sección Calendario), `notify` (avisos, solo barra), `performance`, `mpris` y `powermenu` (solo píldora
  para los dos últimos).
- Estado y datos: `COMMON/AppState.qml` (`dashboardOpen`, `dashboardScreen`, `dashboardSection` y
  `openDashboard/closeDashboard/toggleDashboard`). `Dashboard.section` es derivada: si
  `AppState.dashboardSection` no está en el modo actual se usa la primera del modo, y `AppState` se
  normaliza al abrir. `DashboardPanel` publica `notifsShown` en `NotificationsBackend.centerOpen` (solo
  barra) y lo resetea al destruirse. `DashboardTodo` fija `todayKey` al crearse.
- Dependencias: `COMMON`, `Services/Lang`, `Modules/Menu` (Sparkline/SystemStats) y, por sección,
  `Services/Notify`, `Services/Agenda`, `Services/Audio`, `Services/Mpris` y `Backends`.
- Notas: los hosts reaccionan a las señales `requestNetwork`, `requestBluetooth`, `requestAppearance`,
  `requestWalls` y `requestAdvancedSettings` que emite el dashboard (accesos rápidos) para abrir el popup
  o la página de ajustes que toque en cada modo.

## Secciones activables

Ajustes avanzados → Dashboard permite ocultar secciones por modo, de forma independiente para píldora y barra. Se guardan en `Theme` como listas separadas por comas: `dashPillHidden` y `dashBarHidden` (`ui.toml`/prefs: `dashPillHidden`, `dashBarHidden`).

- **Elegibles**: píldora, `power`, `mpris`, `performance`, `audio`, `focus`, `calendar`, `quickaccess`; barra, `mpris`, `performance`, `audio`, `notifs`, `focus`, `calendar`, `quickaccess`. `home` sigue gestionándose con su propio interruptor.
- **Efecto**: `DashboardSections.forBar` / `forPill` descartan las ocultas, así que desaparecen de la cabecera, de `Dashboard.sectionOrder` (deslizar, teclado, `Alt+1…9`) y de la validación de `dashboard toggle/open`. Si algo abre una sección oculta (otros IPC, `AppState.dashboardSection`), `Dashboard.section` cae en la primera visible.
- **Tarjetas de Inicio**: `mpris` oculta `HomeMedia` y `HomeMediaWide` (también en barra, donde no existe como sección) y `notifs` oculta `HomeNotifs`. `HomeButtons` omite los botones de sección ocultos; los de energía no se ven afectados. `HomeGauge` no navega a una sección oculta.
- **Mínimo**: `Theme.toggleDashSection` rechaza ocultar la última sección visible cuando Inicio está desactivado, y `setDashHomeEnabled` / `setDashBarHomeEnabled` rechazan desactivar Inicio si no queda ninguna sección. Con Inicio activo siempre hay al menos una página.
- **Ajustes**: `DashboardPage.qml` usa `SettingsChips` con `Theme.dashPillToggleable` / `dashBarToggleable`, `Theme.toggleDashSection(pill, id)` y `Theme.resetDashSections(pill)`.
- **Añadir una sección elegible**: añadirla a `dashPillSections` / `dashBarSections` en `Theme` y a `sectionLabels` / `sectionIcons` en `DashboardPage.qml`.

## Inicio

Primera página del Dashboard en los dos modos. En píldora el clic en la píldora abre Inicio; el clic derecho sigue abriendo Calendario y las IPC que piden una sección concreta no cambian. En barra Inicio es la primera pestaña de la cabecera de iconos. `DashboardHome.qml` elige el estilo según el modo: `Theme.dashHomeStyle` en píldora y `Theme.dashBarHomeStyle` en barra.

- **Estilos de píldora** (`Theme.dashHomeStyle`): `profile` (identidad con foto editable, reloj grande, reproductor, anillos CPU/RAM/GPU, volumen, modo noche y perfil de energía) y `compact` (cabecera con foto y reproductor, cinco fichas —anillos `HomeGauge` de CPU/RAM/GPU en tarjeta, Audio y Fecha— y fila de modo noche y perfil).
- **`gallery`** (píldora y barra): tarjeta principal con `HomeIdentity` y, a su derecha, un hueco opcional para imagen (`HomeGallery.heroImage`; vacío = sin hueco y la identidad ocupa todo el ancho), anillos CPU/RAM/GPU con modo noche y perfil de energía, y una fila de reproductor y volumen.
- **Estilos de barra** (`Theme.dashBarHomeStyle`): `control` (propio de la barra), `profile`, `compact` y `gallery` (los mismos de píldora).
- **Fila de botones** (`HomeButtons`): la usan los tres estilos (`control`, `profile` y `compact`). La configuración es independiente por modo: píldora usa `Theme.dashHomeButtons` / `dashHomeLabels` y barra `Theme.dashBarHomeButtons` / `dashBarHomeLabels` (sin `mpris`, que no existe como sección de barra; `dashBarHomeButtonChoices`). Ajustes avanzados → Dashboard tiene una sección de botones por modo. Si `ui.toml` no trae las claves de barra, se copian de las de píldora al cargar. Los botones de sección reemplazan el contenido del Dashboard con la transición habitual (`AppState.dashboardSection`); los de energía (`PowerActions`) piden un segundo clic en 3 s. El botón de Aplicaciones no existe en esta fila por diseño.
- **Volver**: en los dos modos se vuelve a Inicio con su icono en la fila de iconos de la cabecera.
- **Foto de perfil**: el lápiz del avatar emite `requestProfile`, que `shell.qml` convierte en Ajustes avanzados → Perfil (en barra pasa por `DashboardPanel`).
- **Ajustes**: Ajustes avanzados → Dashboard (`Settings/pages/DashboardPage.qml`): tamaño, activar Inicio de píldora y su estilo, activar Inicio de barra y su estilo, secciones visibles por modo, etiquetas y botones. Se guardan en `Theme` (`dashHomeEnabled`, `dashHomeStyle`, `dashBarHomeEnabled`, `dashBarHomeStyle`, y por modo: píldora `dashHomeLabels` / `dashHomeButtons`, barra `dashBarHomeLabels` / `dashBarHomeButtons`).
- **Añadir un estilo**: crear `HomeX.qml` con `property var home`, registrarlo en `Theme.dashHomeStyles` (píldora) y/o `Theme.dashBarHomeStyles` (barra), en los `Component` y el `sourceComponent` de `DashboardHome.qml` y añadir `dashHomeSty_x` en `LangEs`/`LangEn`.

## Inicio (barra)

Estilo `control` (`HomeControl.qml`). Se muestra dentro de `DashboardPanel`, que usa `fixedStage`; como Inicio publica `stageHeight`, `Dashboard.stageH` usa esa altura en lugar de los 340 px comunes. Ancho preferido 580 px (máximo 620), con columna izquierda de 208 px, reloj de 34 px, anillos de 72 px y tarjetas de reproductor (mínimo 100 px; crece si su contenido, barra de progreso incluida, necesita más) y avisos de 96 px (todo multiplicado por la escala del dashboard).

Estructura, de izquierda a derecha y de arriba abajo:

- **Columna izquierda** (sin tarjeta): `HomeAvatar` con saludo y nombre, separador, reloj grande con fecha corta y tres `HomeGauge` (CPU, RAM, GPU). Cada medidor es un `RingGauge` de 270° que se pone en rojo desde el 85 % y abre la sección Rendimiento al pulsarlo. Debajo va el botón compacto de rendimiento (`HomeToggles` con `showNight: false` y `cardHeight` de 58 px, el mismo de Perfil y Compacto; con menos alto los perfiles desplegados quedan aplastados): muestra el perfil de energía actual y al pulsarlo despliega los perfiles para elegir uno.
- **Columna central**: `HomeMediaWide` (carátula, título, controles y barra de progreso; pide la posición a `MprisBackend` con `setWanted`) y `HomeNotifs` (contador y las dos últimas de `NotificationsBackend.list`; pulsarla abre la sección Avisos).
- **Brillo**: `HomeBrightness` va bajo los avisos en la columna central (solo si `BrightnessBackend.available`). Ya no hay cuadrícula de fichas (Modo Noche, Bluetooth, Wi-Fi, Audio, Enfoque, Energía): esas acciones están en la sección Accesos rápidos y en los botones.
- **Fila inferior**: `HomeButtons`, la misma que en Perfil y Compacto, editable por separado para barra (`Theme.dashBarHomeButtons`) en Ajustes avanzados → Dashboard. Ya no existe el botón Abrir aplicaciones ni la señal `requestLauncher`.

### Secciones ocultas por duplicado

La cabecera de iconos no repite lo que Inicio ya muestra. `DashboardSections.covered` depende del modo y del estilo de Inicio activo:

| Modo y estilo | Secciones ocultas de la cabecera |
|---|---|
| Barra, `control` | `performance`, `notifs` |
| Barra, `profile` o `compact` | `performance` |
| Píldora, `profile` o `compact` | `power`, `mpris`, `performance` |
| Inicio desactivado | ninguna |

- **Mostrar duplicados**: Ajustes avanzados → Dashboard permite volver a mostrar en la cabecera cada sección cubierta (en barra con `control`: Rendimiento y Avisos). Por defecto todas quedan ocultas, y la elección se guarda por modo **y por estilo de Inicio**, así que un estilo recién activado empieza siempre sin duplicados. Se guarda en `Theme.dashPillCoveredShownPref` / `dashBarCoveredShownPref` (`ui.toml`: `dashPillCoveredShown`, `dashBarCoveredShown`, formato `estilo:seccion,...`). `Theme.dashCoveredIds(pill)` da las cubiertas del estilo activo y `Theme.dashCoveredShown(pill)` las que se muestran; `DashboardSections.covered` es la diferencia.
- `DashboardSections.shownFor(current)` devuelve lo que la cabecera dibuja: las no cubiertas, más la sección actual aunque esté cubierta, para ver dónde se está y poder volver a Inicio.
- `DashboardHeader.items` es lo que se dibuja; `DashboardHeader.reachable` es todo lo navegable. `Dashboard.sectionOrder` usa `reachable`, así que deslizar, `Ctrl+←/→`, `PageUp/PageDown`, `Alt+1…9` y las IPC siguen llegando a las secciones ocultas.
- Si en barra `items` queda con un solo elemento, `Dashboard.headerHidden` es verdadero: `headerH` pasa a 0 y la cabecera no se muestra. Con el estilo Control ya no ocurre (quedan audio, enfoque, calendario y accesos rápidos).
- En píldora la cabecera siempre se muestra: `Dashboard.sideW` reserva a cada lado el espacio del ✕ y de `Esc`, y `navW` lo suma al ancho mínimo del panel.
- En píldora la energía sigue disponible con los botones de apagar, reiniciar, bloquear, suspender y cerrar sesión de `HomeButtons`, y con la IPC `powermenu`.

### Color

`Theme.dashTone(slot)` devuelve una paleta de 6 tonos derivada de `Theme.primary` (el mismo giro de matiz que usa Rendimiento), así que sigue al esquema de color activo. `HomeCard` tiene `tint` (borde y acentos internos) y `wash` (degradado suave de fondo; 0 = sin degradado, no se dibuja en modo cozy). Las piezas compartidas (`HomeMedia`, `HomeMediaWide`, `HomeNotifs`, `HomeBrightness`, `HomeVolume`, `HomeRing`) toman sus acentos de `tint`/`accent`, por lo que con los valores por defecto (`tint` primario, `wash` 0) se ven sin color extra. El volumen usa un `wash` bajo (0.07) para no destacar sobre el resto.

- Todos los estilos usan tonos. `HomeButtons.tinted` (activo por defecto) hace rotar los iconos de la fila de botones por la paleta.
- `profile`, `control`, `compact` y `gallery` asignan un tono por tarjeta: CPU, RAM y GPU con los slots 0, 1 y 2; reproductor, avisos, audio, brillo y fecha con los siguientes, y los iconos de la fila de botones rotan por la paleta.
- Los medidores pasan a rojo desde el 85 % sea cual sea su tono.

### Relleno al ocultar componentes

Al ocultar Música o Avisos (ver «Secciones activables») los estilos reasignan el espacio: `profile` y `gallery` reparten el ancho entre lo que queda y los anillos crecen en alto; `compact` muestra la hora grande donde estaba el reproductor; `control` hace que la tarjeta restante ocupe la columna central y, si no queda ninguna (ni brillo), la columna izquierda pasa a ocupar todo el ancho.

## Teclado

El dashboard se maneja entero con el teclado, en modo barra y en modo píldora. En barra, `DashboardPanel` reenvía las teclas de `FusedWindow` a `Dashboard.handleKey`; en píldora lo hace el `keyCatcher` de `Pill.qml`. `Esc` cierra.

### Cómo se reparte cada tecla

`Dashboard.handleKey` decide en tres pasos, en este orden:

1. **Atajos globales**, que funcionan en cualquier sección (incluso en las que usan las flechas, como vista general): `Ctrl+←/→` o `Ctrl+H/L`, `PageUp/PageDown` y `Alt+1…9`.
2. **La sección activa** (`handleKey` de su `.qml`). Si devuelve `true`, la tecla se consume.
3. **Respaldo**: lo que la sección no use cambia de sección: `←/→`, `H/L`, `Tab`/`Shift+Tab` y los números `1…9`.

Por eso en las cuadrículas y pestañas, al llegar al borde `←/→` pasa a la sección vecina sin soltar la tecla.

### En modo píldora (`backMode`)

El cambio de sección usa las mismas teclas que en barra (`←/→`, `H/L`, `Tab`, `1…9`, además de los globales) y la fila de iconos de la cabecera marca la sección actual. `Esc` cierra el panel.

### Pager (deslizar entre paneles)

En barra y en píldora el panel se pagina arrastrando horizontalmente con el ratón (o dos dedos en el
touchpad): el panel acompaña al cursor con resistencia y, al soltar pasados `swipeThreshold` px, pasa
al siguiente o anterior con la transición deslizante. En los extremos no da la vuelta (el teclado, con
`Ctrl+←/→`, `Ctrl+H/L` y `PageUp/PageDown`, sí). El arrastre solo cuenta si empieza en una zona libre:
no roba el gesto a sliders, barras de progreso ni listas.

### Globales

| Tecla | Acción |
|---|---|
| `Ctrl+←` / `Ctrl+→` (o `Ctrl+H` / `Ctrl+L`) | Sección anterior / siguiente |
| `PageUp` / `PageDown` | Sección anterior / siguiente |
| `Alt+1…9` | Ir a la sección número N |
| `←` `→` `H` `L` `Tab` `Shift+Tab` `1…9` | Lo mismo, cuando la sección no usa la tecla |
| `Esc` | Cerrar |

### Por sección

| Sección | Teclas |
|---|---|
| Energía | `←↑↓→` (o `HJKL`) mueven la selección; `Enter`/`Espacio` arma la acción y un segundo `Enter` la ejecuta (los 3 s de confirmación de siempre) |
| Reproductor | `Espacio`/`Enter` pausa o reanuda; `N` o `Shift+→` siguiente; `P` o `Shift+←` anterior; `.` y `,` adelantan o atrasan 5 s; `↑`/`↓` cambian de reproductor |
| Rendimiento | sin acciones propias |
| Audio | `←`/`→` cambian de pestaña (salida, entrada, mezclador); `↑`/`↓` suben o bajan el volumen (5 %, 10 % con `Shift`); `M` o `Espacio` silencia |
| Avisos | `C`, `Supr` o `Retroceso` limpian todo; `D` activa o desactiva No molestar |
| Enfoque | `Espacio`/`Enter` inicia o pausa el pomodoro; `S` salta de fase; `R` reinicia; `A`, `N` o `/` enfocan el campo de tareas (`Esc` lo suelta) |
| Calendario | `↑`/`↓` mes anterior / siguiente; `T`, `Inicio` o `Espacio` vuelven a hoy |
| Accesos rápidos | `←↑↓→` (o `HJKL`) mueven la selección; `Enter`/`Espacio` activa (4 columnas en píldora, 2 en barra) |

### Selección visible

Energía y Accesos rápidos usan `kbd` (la selección solo se ve tras pulsar una tecla) y `sel` (índice marcado). Mover el ratón apaga `kbd`, así el resaltado del teclado y el del ratón nunca se mezclan. La primera pulsación de `Enter` solo revela la selección, para no ejecutar una acción a ciegas.

### Cómo añadir teclado a una sección

Definir `function handleKey(key, modifiers)` en la sección y devolver `true` solo si la tecla se usó. Para cuadrículas, instanciar `DashboardNav { id: nav }` y usar `nav.move(sel, cantidad, columnas, tecla)`, que devuelve el nuevo índice o `-1` si se llegó al borde (devolver `false` en ese caso deja que `←/→` cambien de sección).


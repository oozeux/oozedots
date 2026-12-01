# APPEARANCE — Panel de estética del WM (gaps, bordes, blur, layout)

- Qué es: popup lateral que edita el objeto `appearance` de `shell.qml` con preview en vivo y commit al WM vía `WmAppearance`. Cubre sliders numéricos, toggles y layout.
- Archivos:
  - `Modules/Appearance/Appearance.qml` → popup `FusedWindow`/`FusedPanel`: `sliderSpecs` (gaps, bordes, rounding, opacidades, blur, sombra), `toggleSpecs`, chips de layout; emite `previewChanged`/`valueCommitted`/`toggleChanged`/`layoutChosen`.
  - `Modules/Appearance/AppearanceSlider.qml` → slider reutilizable (alto 64 px, handle 24 px) con arrastre, nudges de teclado, edición numérica tipada y commit diferido (350 ms). Se usa en el popup y en Ajustes avanzados → Apariencia.
- IPC (Core/Ipc/AppearanceIpc.qml, target `appearance`):

  | Función | Efecto |
  |---|---|
  | `toggle` | abre/cierra el popup |
  | `get` | devuelve JSON del objeto `appearance` |
  | `set <key> <valor>` | `layout`/`animProfile` directos; toggles con `true/1`; resto como float |

  ```bash
  quickshell ipc -p .../shell.qml call -- appearance toggle
  quickshell ipc -p .../shell.qml call -- appearance get
  quickshell ipc -p .../shell.qml call -- appearance set rounding 14
  quickshell ipc -p .../shell.qml call -- appearance set layout dwindle
  ```
- Estado y datos: el estado vive en `shell.qml` (`property var appearance`, defaults gapsIn 3, gapsOut 6, etc.). Caché en `~/.cache/oozeshell/state.toml` vía `StateStore` (`Core/StateStore.qml`); `shell.qml` la guarda con `writeAppearanceCache()` (`StateStore.setCommon("appearance", …)`). `WmAppearance` (`COMMON/WmAppearance.qml`, singleton) genera configs del WM (hypr/niri/mango) y aplica cambios live.
- Dependencias: `COMMON` (Theme, FusedWindow, FusedPanel, PanelHeader), `Services/Lang`, y `WmAppearance` + `WM` para filtrar specs por WM (`specAllowed`: `gapsIn`/opacidades no aplican en niri; blur/sombra según `WM.has()`).
- Sliders, números que "se regresan" (corregido):
  - Causas: dentro del `Flickable` de Ajustes el scroll robaba el arrastre (`onCanceled` restauraba el valor viejo mientras el WM ya tenía el de la vista previa); el área táctil con margen -8 desplazaba el valor 8 px; `dragging` podía quedar atascado y bloquear la sincronización.
  - Ahora: `preventStealing`, posición medida con `mapToItem(track)` y centrada en el handle, `dragging` ligado a `dragArea.pressed`, `onCanceled` confirma el valor actual y, tras confirmar, se ignoran valores viejos hasta que el estado externo coincide (`awaitingSync`, con respaldo de 700 ms).
- Backend de aplicación en vivo (`COMMON/WmAppearance.qml`):
  - `runLive(cmd, key)` encola comandos por clave en vez de matar y relanzar el proceso: un solo proceso a la vez, solo se conserva el último valor de cada clave y se ejecuta al terminar el anterior. Así la vista previa no pierde el último valor.
  - `writeFile` fusiona escrituras pendientes del mismo archivo autogen (la última gana, conserva el comando de recarga).
- Notas: los sliders filtrados por WM desaparecen (`visibleSliders`); los de sombra se atenúan si `shadowEnabled` es false. `animProfile` también se edita aquí aunque no es slider.
- Ajustes avanzados (`Settings/pages/AppearancePage.qml`, sección de huecos, bordes, blur y sombra): los tres interruptores van en una sola fila, los sliders usan 52 px de alto en dos columnas y los de sombra se ocultan mientras `shadowEnabled` es false (el popup los atenúa).

## Esquinas cuadradas (modo cuadrado)
- Qué es: un interruptor en Ajustes → Apariencia → Estilo de interfaz («Esquinas cuadradas») que quita toda esquina redondeada del shell. Es independiente del estilo (`uiStyle`: OozeSoft o CoOzey) y de la paleta: puede combinarse con cualquiera.
- Estado: `Theme.squaredPref` (persistido con la clave `squared` en las preferencias de Theme) y `Theme.squared` (solo lectura). Se cambia con `Theme.setSquared(on)`.
- IPC: `quickshell ipc call theme squared true|false`, `theme squaredToggle`, `theme squaredGet`.
- Cómo se aplica:
  - `Theme.rad(v)` devuelve `0` si el modo está activo y `v` si no. Todo `radius:` del código se escribe como `radius: Theme.rad(...)`; los tokens ya lo incluyen (`cardRadius`, `panelRadius`, `islandRadius`, `barRadius`, `tipRadius`, `tipFlare`, `flare`, `fusedFlare`, `screenCorner`, `frameCornerRadius`, y los `MdTokens.r*`).
  - Las curvas de unión (flares) valen 0, así que los paneles pegados a la barra se unen en ángulo recto; las esquinas de pantalla desaparecen.
  - `NotchRect` pone `n = 0` (sin muescas pixel) y `MdShape` usa la forma `block` (cuadrado puro de `MdShapes`).
  - `FusedPanel.cornerRadius` es 0 y no recupera radio por el hueco del marco.
  - Ventanas reales: `WmAppearance.squareRounding()` envía `rounding = 0` a hyprland/niri/mango al escribir el tema y en vivo; `shell.qml` lo reaplica al cambiar `Theme.squared`. El valor guardado de `appearance.rounding` no se pierde.
- Regla al escribir QML nuevo: nunca dejar `radius: <número>` suelto; usar `Theme.rad(<número>)` o un token de Theme/MdTokens.

## Gaps exteriores en el layout `scrolling` (Hyprland)
- Síntoma: con el marco de pantalla activo y el layout `scrolling`, los huecos entre el marco y las ventanas medían `gaps_out + gaps_in` a izquierda y derecha, pero solo `gaps_out` arriba y abajo (medido en captura: 9 px laterales con `gaps_in 3` / `gaps_out 6`, y 6 px arriba y abajo). En `dwindle`, `master` y `monocle` los cuatro lados coinciden.
- Causa: el layout `scrolling` reparte el espacio en columnas y suma `gaps_in` en los bordes izquierdo y derecho de cada columna. El marco (`Modules/Bar/Border.qml`) reserva siempre el mismo espacio en sus cuatro lados con `exclusiveZone`, así que la diferencia viene del WM, no del marco.
- Corrección (`COMMON/WmAppearance.qml`):
  - `usesScrollingGaps(a)`: verdadero solo en Hyprland con layout `scrolling`.
  - `hyprGapsOut(a)`: devuelve `gapsOut` tal cual en cualquier otro caso. En `scrolling` devuelve una tabla CSS-style `{ top = gapsOut, right = gapsOut - gapsIn, bottom = gapsOut, left = gapsOut - gapsIn }`, con los laterales acotados a 0 como mínimo.
  - `hyprGapsOutCmd(a)`: comando Lua `hl.config` que aplica ese valor en vivo.
- Dónde se aplica:
  - `themeText(a)` escribe `gaps_out = hyprGapsOut(a)` en `theme.lua`.
  - `applyLive("gapsOut" | "gapsIn", …)` reenvía `gaps_out` compensado, porque cambiar `gaps_in` altera la compensación.
  - `applyLayoutLive(name, current)` reaplica `gaps_out` junto con la regla de layout, y `shell.qml → setLayout` regenera `theme.lua` antes de recargar.
- Límite: si `gaps_in` es mayor que `gaps_out`, el lateral queda en 0 y la diferencia no se puede igualar del todo.
- Solo toca Hyprland. Niri y Mango no se modifican.

## Marco de pantalla: interruptor «Fundir ventanas con el marco» (eliminado)
- Se quitó de Ajustes → Avanzado → Interfaz porque no tenía efecto: en `COMMON/FusedPanel.qml`, `fuseOk` exigía `Theme.frameBorderActive` y a la vez `!frameGapMode`, y `frameGapMode` ya vale verdadero siempre que `frameBorderActive` lo es. La condición era imposible de cumplir, así que ningún popup se fundía con el marco con el interruptor en cualquier posición.
- Se eliminaron `Theme.frameFuse`, `Theme.setFrameFuse()`, su lectura y escritura en las preferencias, `FusedPanel.fuseFrame`, el `fuseFrame: false` de `FusedTip.qml` y las cadenas `advFrameFuse` de `LangEs.qml` y `LangEn.qml`. Una preferencia `frameFuse` ya guardada en `ui.toml` se ignora sin error.
- Código que queda sin uso: `fusedStart`, `fusedEnd`, `startBridge`, `endBridge`, `frameFillet` y relacionados en `FusedPanel.qml` dependen de `fuseOk`, que sigue siendo falso. Se pueden borrar en una limpieza aparte.

## Barras de título (solo Umbriel)
- Interruptor en Ajustes → Apariencia (y en el popup de apariencia): `appearance.titleBars`, apagado por defecto. Visible solo si `WM.has("titleBar")`, capacidad que tiene únicamente Umbriel; Hyprland, Niri y Mango no tienen barra de título propia.
- Encendido: `WmAppearance.umbrielRulesText` añade a `autogen/themerules.toml` una regla global `title_bar = "on"`. Va antes de `modules/rules.toml`, así que la regla de ventanas maximizadas a los bordes (`title_bar = "off"`) sigue ganando y el layout stacking conserva la suya.
- Apagado: no se escribe regla y vale `[appearance.title_bar] mode = "off"` de `modules/appearance.toml`.
- IPC: `appearance set titleBars true|false`.

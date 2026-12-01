# DOCK — barra de apps fijadas y abiertas

- Qué es: un panel por monitor (`Variants` sobre `Quickshell.screens`, namespace `quickshell-dock`) con las
  apps fijadas y las abiertas. Se pega al borde opuesto a la barra horizontal, o arriba/abajo si la barra es
  vertical (`Theme.dockEffectivePosition`). Clic activa/minimiza, clic central cierra, clic derecho abre el menú.
- Archivos:
  - `Modules/Dock/Dock.qml` → ventana, panel (`FusedPanel`), tooltip, menú y auto-hide
  - `Modules/Dock/DockBackend.qml` → singleton con las apps fijadas (`dockPins` en `StateStore`)
  - `Modules/Dock/DockMagnify.qml` → singleton con la matemática de la animación «Ampliación»
  - `Modules/Dock/DockShape.qml` → singleton con la geometría del dock según su forma
  - `Settings/pages/DockPage.qml` → ajustes (estado, posición, modo, forma, tamaño, altura, opacidad, blur)

## Ajustes (`ui.toml`)

| Clave | Propiedad en `Theme` | Rango | Efecto |
|---|---|---|---|
| `dockEnabled` | `dockEnabled` | on/off | muestra el dock (`dockUsable` también exige que no haya marco curvo) |
| `dockAutoHide` | `dockAutoHide` | on/off | oculta el dock y libera la zona reservada |
| `dockMode` | `dockMode` | `panel` / `pill` | fusionado al borde o cápsula flotante con hueco (`dockFloatGap`, 3 px) |
| `dockScale` | `dockScalePercent` | 50–150 | escala iconos, celdas y ancho |
| `dockHeight` | `dockHeightPercent` | 85–160 | grosor de la barra; **no** escala los iconos |
| `dockOpacity` / `dockBlur` | `dockOpacity` / `dockBlur` | 0–100 | fondo y desenfoque del compositor |
| `dockOutline` | `dockOutline` | on/off (apagado) | contorno del dock |
| `dockPillShape` | `dockPillShape` | `rounded` / `squared` (por defecto `rounded`) | forma del dock y de sus iconos en modo `pill` |
| `dockAnim` | `dockAnimPref` (efectivo: `dockAnimStyle`) | `base` / `magnify` / `bounce` / `wobble` | animación de los iconos |
| `dockPanelShape` | `dockPanelShape` | `rounded` / `squared` (por defecto `squared`) | forma del dock y de sus iconos en modo `panel` |

Tamaño y altura son independientes: `pillHeight = 58 × dockScale × dockHeightFactor`. Con altura 100 % el
dock queda como antes. El mínimo de 85 % garantiza que la celda (`46 × dockScale`) siempre quepa dentro de la
barra; si se baja ese mínimo, los iconos se saldrán del panel.

## Forma (subestilos)

Cada modo guarda su propia forma. `Theme.dockShape` devuelve la del modo activo y `Theme.dockRounded` indica si es `rounded`.

| Forma | Cuerpo del dock (`DockShape.bodyRadius`) | Celda de cada icono (`DockShape.cellRadius`) |
|---|---|---|
| `rounded` | cápsula: el radio es el alto del dock y `FusedPanel` lo limita a la mitad | círculo: `alto / 2` |
| `squared` | concéntrico con el icono: radio de la celda (`9 × dockScale`, mínimo 6) + margen interior | esquinas suaves: `9 × dockScale` (mínimo 6) |

- **Margen interior** (`DockShape.inset` / `sidePad`): `(pillHeight − celda) / 2`, mínimo 4 px. El dock lo usa también a los lados (`panelWidth = ancho de la fila + 2 × sidePad`), así el margen es el mismo arriba, abajo y a los lados y las esquinas del dock y de la celda quedan concéntricas.
- Los dos radios salen de `Theme.dockRounded`, así el dock y sus iconos siempre comparten criterio y no se mezclan cuerpo redondo con iconos semicuadrados.
- Ambos pasan por `Theme.rad()`: con el modo global de esquinas cuadradas siguen valiendo 0. Con Cozy las celdas no tienen radio.
- `FusedPanel` limita el radio a la mitad del alto visible, por eso `rounded` en modo `panel` no deforma la curva de unión con el borde.
- El dock activa `freeRadius` en `FusedPanel`: con el marco de pantalla en modo hueco (`frameGapMode`) el panel subía el radio al del marco y la forma `squared` no se notaba. Con `freeRadius` el radio del dock es siempre el que decide `DockShape`.
- Se cambian en Ajustes → Dock → Apariencia (filas «Estilo en modo Píldora» y «Estilo en modo Panel»). Ambas filas están disponibles siempre, para dejar configurado el modo que no está activo.

## Animación de iconos

`Theme.dockAnimStyle` es el estilo efectivo: con Cozy vale siempre `base`, aunque el elegido sea otro. Cada celda (`cell` en `Dock.qml`) lee ese valor y calcula su escala y su movimiento.

| Estilo | Qué hace | Cómo está hecho |
|---|---|---|
| `base` | Escala 1.08 y sube 2 px al pasar el cursor (comportamiento anterior). | `hotScale` + `Behavior on scale` con `OutBack`. |
| `magnify` | Ampliación estilo Apple: solo crece el icono (hasta 1.75×) según su cercanía al cursor; no hay recuadro de fondo. El dock sube de alto mientras el cursor está encima. | Ver «Ampliación» abajo. |
| `bounce` | Salto doble al hacer clic. Si la app no estaba abierta, rebota hasta que aparece su ventana (máximo 6 s). | `jumpAnim` anima `cell.jump`, que desplaza solo el icono, no el fondo de la celda. `launching` controla el bucle. |
| `wobble` | El icono se balancea (−12°, 9°, −5°, 0°) al pasar el cursor. | `wobbleAnim` anima `cell.wobble`, que gira solo el icono; se lanza en `onHotChanged`. |

- Todas las duraciones pasan por `Theme.animDuration()`, así que se respetan las animaciones desactivadas del sistema.
- `rowHover` es un `HoverHandler` sobre el `RowLayout`; su `point.position.x` está en las mismas coordenadas que `cell.x`, por eso no hace falta convertir posiciones.
- Se cambia en Ajustes → Dock → Apariencia → «Animación de iconos». La fila queda desactivada con Cozy.

## Ampliación

Los iconos ampliados salen del dock, como en el Dock de Apple. `FusedPanel` recorta y enmascara su contenido con la forma del panel (`clipArea.clip` y `contentMask`), así que un icono que sobrepasara el dock se cortaba dentro de él. Por eso con este estilo los iconos no se dibujan dentro del panel, sino en una capa propia de la ventana.

| Pieza | Dónde | Qué hace |
|---|---|---|
| `DockMagnify.influence` | `DockMagnify.qml` | Gaussiana de la distancia entre el cursor y el centro del icono (`reach` = 56 px a escala 1). Da 1 bajo el cursor y baja hacia los vecinos. |
| `DockMagnify.iconScale` | `DockMagnify.qml` | Convierte esa influencia en escala, de 1 a `peak` (1.85). |
| `DockMagnify.rise` | `DockMagnify.qml` | Cuánto sube el icono para sobresalir del dock `popOutFactor` (50 %) de su tamaño; se calcula con el alto del dock, así funciona con cualquier `dockHeight`. |
| `DockMagnify.zoneHeight` | `DockMagnify.qml` | Alto de la zona sensible sobre el dock donde asoman los iconos. |
| `popLayer` | `Dock.qml` | `Item` de la ventana, por encima del panel y sin recorte. Cada celda crea ahí su icono (`pop`) con `parent: popLayer`. |
| `cell.syncPos()` | `Dock.qml` | Calcula el centro de la celda en coordenadas de `popLayer`. Se llama al crear la celda, al moverse el panel o la fila y al empezar o terminar el hover. |
| `popZone` | `Dock.qml` | Zona transparente sobre el dock (parte de la máscara de entrada). Mantiene la ampliación y los clics mientras el cursor está sobre la parte del icono que sobresale. |

- El icono ampliado se pide a `Image` al tamaño máximo (`peak × 26 × dockScale`) y se escala hacia abajo. Así nunca se amplía una imagen pequeña y no se ve borroso.
- Con este estilo el icono del interior del panel se oculta y el recuadro de fondo de la celda también; solo queda el punto de app abierta.
- El cursor se lee con dos `HoverHandler`: `rowHover` (sobre la fila, no sobre un `Item` aparte, para que las celdas no lo tapen) y `popHover` (sobre `popZone`). Ambos escriben `win.pointerX` en coordenadas de la fila. `dockHovered` también cuenta `popHover`, para que el auto-hide no oculte el dock mientras el cursor está sobre un icono que sobresale.
- Clic izquierdo, central y derecho sobre la parte que sobresale hacen lo mismo que sobre la celda (`win.cellPress`, `win.cellClick`, `win.cellAtRowX`).
- El tooltip sube `win.tipLift` y se separa del dock para no taparse con el icono.
- La capa se desvanece con `dockPanel.progress`, así que sigue al dock cuando se oculta o aparece con el auto-hide.

## Menú contextual (clic derecho)

Acciones, en este orden: Nueva ventana (si el `.desktop` existe), Fijar / Quitar del dock, Cerrar ventanas (solo si hay ventanas abiertas) y **Ajustes del Dock**.

- «Ajustes del Dock» emite `Dock.requestSettings(screenName)`. `shell.qml` lo recibe, abre `advancedsettings` en ese monitor y fija `advancedCategory = "dock"`.
- `AdvancedSettings.initialCategory` recibe ese valor y llama a `openCategory()` al abrirse o si cambia con la ventana ya abierta (por ejemplo, abierta en otra categoría).
- `shell.qml` limpia `advancedCategory` cuando los ajustes se cierran, así que las demás vías de apertura (IPC, Dashboard) siguen empezando en la categoría por defecto.

- **Separación en modo píldora**: con el dock flotante el menú se separa 8 px del dock (`menu.floatGap`) más `Dock.tipLift` cuando la ampliación está activa, igual que el tooltip, para que los iconos ampliados no lo toquen. En modo panel sigue pegado al dock.

## Con FusedIslands

- El dock toma la curva de unión de las islas (`Theme.fusedFlare`); el radio del cuerpo lo decide la forma elegida. Con Cristal usa `Theme.glassBg` y el blur del modo Cristal.
- Con `dockOutline` usa el mismo contorno que las islas (`Theme.primary` al 85 %, grosor `Theme.fusedStroke`); sin FusedIslands conserva `Theme.edge` como color; el grosor es siempre `Theme.fusedStroke`. Ver FUSEDISLANDS.md.

## Comportamientos

- **Zona reservada**: con auto-hide apagado el dock reserva espacio (`exclusiveZone`) y las ventanas no
  quedan debajo de él, también con el marco de esquinas activo. Con auto-hide encendido la zona es `-1` y el
  dock se encima a las apps al aparecer.
- **Contorno**: `FusedPanel` lo dibuja con un `ShapePath` propio sobre `outlinePath`, la misma forma del relleno. En modo `panel` el trazo queda abierto y no recorre el lado pegado al borde de la pantalla; en modo `pill` es cerrado. Como sale de `svgPath`, sigue al dock cuando crece (más apps, `dockScale`, `dockHeight`). Con Cozy no se dibuja: Cozy ya trae su borde de tinta.
- **Modo píldora sin contorno**: la cápsula no dibuja contorno por defecto, así que con opacidad 0 % no queda ningún trazo
  visible. El estilo `cozy` sigue dibujando su borde de tinta, porque lo decide `FusedPanel`.
- **Nueva ventana** (menú contextual): usa la acción `new-window` del `.desktop` si existe (Brave, Firefox,
  Nautilus…); si no, ejecuta la entrada normal. Apps de instancia única (p. ej. Discord) solo se enfocan.

## Puntos a vigilar

- `exclusiveZone` / `reserveZone` (`Dock.qml`): la zona incluye `handleHeight + clearance − gapsOut` para dejar
  aire bajo las ventanas. Si cambias los `gapsOut` del compositor o la altura, revisa que ese aire no quede
  negativo (ya se limita con `Math.max(0, …)`) ni se duplique con el hueco del compositor.
- `newWindow()` (`Dock.qml`): depende del `id` de la acción en el `.desktop`. Es el lugar a ampliar si una app
  usa otro nombre (`new_window`, `NewWindow` ya se aceptan; variantes como `open-new-window` no).
- `implicitHeight` (`Dock.qml`): suma `pillHeight` y los márgenes de tooltip/menú. Si la altura máxima sube
  mucho, el tooltip (`maxDepth`) se recorta antes que el panel crezca; ajusta `tipAllowance` en ese caso.
- `dockUsable` (`Theme.qml`): oculta el dock con el marco curvo; no lo reutilices para decidir la zona
  reservada, que depende solo de `dockAutoHide`.
- `dockFloatGap` (`Theme.qml`): separación entre la cápsula y el borde de la pantalla en modo `pill`. Es 3 px; antes era 8 px. Alimenta `restGap` en `Dock.qml`, que a su vez mueve el panel (`faceOffset`), agranda la ventana (`implicitHeight`) y suma a la zona reservada (`exclusiveZone`), así que las ventanas también quedan 5 px más abajo.

# CLOCK — widget de reloj de escritorio

- Qué es
  - Un único tipo de widget (`clock`) con 32 estilos (14 originales + 18 de `ClockDesigns`). Cada estilo es un bloque visual dentro de `Modules/Widgets/clock/ClockWidget.qml`; solo se muestra el bloque cuyo estilo coincide con `w.sty`.
- Archivos
  - `Modules/Widgets/clock/ClockWidget.qml` → todos los bloques visuales y la lógica de hora/clima.
  - `Modules/Widgets/WidgetRegistry.qml` → entrada `clock`: lista de estilos, tamaños por estilo (`styleSizes`), valores por defecto por estilo (`styleDefaults`), opciones visibles por estilo (`styleOptions`).
  - `Modules/Widgets/WidgetConfig.qml` → aplica `styleDefaults` al crear el widget (`add`) y al cambiar de estilo (`setStyle`).
  - `Services/Lang/languages/LangEs.qml` y `LangEn.qml` → nombres `wgStyle_<estilo>` que ve el usuario en Ajustes.
- Estilos
  | estilo | familia | qué muestra |
  |---|---|---|
  | `digital` `minimal` `analog` `hybrid` `vertical` | originales | hora digital, esfera analógica, mixto y apilado |
  | `weather` `weathermini` | originales | hora + clima |
  | `serif` | serif | hora grande con AM/PM pequeño sobre la línea base, sin fondo |
  | `serifday` | serif | día de la semana en cursiva, hora grande y fecha en versalitas |
  | `serifstack` | serif | horas y minutos apilados, día + fecha + AM/PM en texto vertical lateral |
  | `serifcal` | serif | número del día enorme, con día de la semana, mes y hora al costado |
  | `serifshadow` | serif | hora serif semi-negrita, barra de acento, día y fecha, todo con sombra proyectada |
  | `pixel` | FusedIslands | tarjeta con borde de píxeles dispersos a ambos lados, destellos y cruces |
  | `floral` | FusedIslands | tarjeta redondeada con flores Sakura, línea de acento y destello |
- Estilos `pixel` y `floral`
  - `ClockWidget.qml` los delega en `FusedClock.qml` (propiedad `fusedStyle`); no usan `WidgetCard`, el marco es propio.
  - Archivos: `Modules/Widgets/clock/FusedClock.qml` y `Modules/Widgets/clock/parts/`, registrados en `Modules/Widgets/qmldir`.
  - Color por capas: `parts/Tone.js` (`palette`) convierte `Theme.primary` en siete tonos con luminosidad fija (`deep`, `shadow`, `mid`, `light`, `glow`, `spec`, `leaf`). Como la luminosidad no depende del color de origen, las flores y los marcos conservan volumen con cualquier paleta, manual o matugen. Cada pieza expone sus capas como propiedades (`Sakura`: `deepColor`, `backColor`, `backTip`, `midColor`, `tipColor`, `veinColor`, `specColor`, `coreColor`, `stamenColor`, `glowColor`) que por defecto salen de `tone` y se pueden sobrescribir una a una.
  - Piezas
    | archivo | uso |
    |---|---|
    | `Sakura` | flor en dos órdenes de pétalos (el trasero más oscuro y con sombra), pétalos con muesca, degradado raíz→punta, volumen lateral, nervaduras, brillo, centro y estambres; vaivén de ±3° con `sway` |
    | `Petal` | pétalo suelto |
    | `GlassFrame` | contorno del cristal: resplandor en tres pasadas, trazo en degradado, línea interior y destello superior |
    | `PixelEdge` | partículas laterales en tres tonos, con tamaños variados, cuadros huecos y brillo en las más cercanas; siguen el contorno chaflanado del marco (`big`, `small`, `bodyTop`, `bodyH`); el lienzo entra `ext` columnas en el cuerpo para rellenar los triángulos de los chaflanes, y solo se dibuja fuera del polígono del marco y cada fila tiene su propio alcance (ambos lados usan la misma semilla y se indexan por distancia al marco, así el derecho es el espejo exacto del izquierdo salvo por los chaflanes), así la franja es irregular y se afina hacia arriba y abajo |
    | `Sparkle` | destello de cuatro puntas con parpadeo |
  - Capas de `floral` (de atrás hacia delante): cristal con brillo y desenfoque (`WidgetBlur`), `GlassFrame`, texto con resplandor, pétalos sueltos, flores y destellos. El cristal tiñe `Theme.surfaceHigh` y `Theme.surface` con `primary`. No lleva líneas de enredadera: eran curvas sueltas que quedaban discontinuas.
  - Capas de `pixel`: el marco es el `WidgetSkin` tipo `tech` (el mismo del monitor de sistema: chaflanes, rayas en las esquinas superior-derecha e inferior-izquierda, línea interior, relleno teñido y desenfoque), texto con resplandor y `PixelEdge` a ambos lados, con un pulso lento de opacidad. `PixelEdge` ocupa un número exacto de celdas pegado al borde del cuerpo: la primera columna toca el marco y ningún píxel cae dentro del recuadro. Bajo la hora hay una barra segmentada de 24 celdas con el avance de la hora actual (`progress`), y el día lleva líneas degradadas a los lados.
  - Animaciones: vaivén de las flores, parpadeo de los destellos y pulso de los píxeles. Se apagan con `Theme.shellPerf` o con el widget oculto (`animated`).
  - Colores: solo `Theme.*`. El texto usa `Theme.text` teñido con `primary`.
  - Opciones: `seconds`, `date`, `hour24`, `fontFamily`, `background`, `bgOpacity`, `blur`. Nacen con `background: true` y `bgOpacity: 88`; tamaño 470 × 210.
  - Tipografía: `pixel` usa `Theme.pixelFamily`; `floral`, la lista serif (`serifFamily`). `fontFamily` sobrescribe ambas.
  - Coste: los `Canvas` se pintan solo al cambiar tamaño o color; la hora no los repinta.
  - No incluye el conejo del tema D.Va.
- Bloques de `ClockWidget.qml` (en orden)
  - `TimeText` → componente: hora grande + sufijo pequeño. Propiedades útiles: `family` (tipografía), `suffixTone` (color del sufijo), `ratio` (tamaño del sufijo respecto a la hora), `availW`/`maxH` (límites para autoajustar).
  - `Hand` y `AnalogFace` → manecilla y esfera, compartidas por `analog` y `hybrid`. `AnalogFace` deriva horas, minutos y segundos de `clk.date` (`hh`, `mm`, `ss`) para que las manecillas se muevan en cada tick del reloj.
  - `TextShadowFx` → componente: `MultiEffect` de sombra usado como `layer.effect` de los bloques serif. Propiedades: `dx`/`dy` (desplazamiento), `strength` (opacidad) y `spread` (difuminado). Con `darkText` cambia a un halo blanco muy tenue.
  - `WidgetCard` → fondo (se oculta con la opción `background`). En los estilos serif no llena la ventana: mide `fitW`/`fitH` (tamaño del contenido) más `padX`/`padY` y se centra, con tope en el tamaño de la ventana. El resto de estilos conserva la tarjeta a tamaño completo.
  - `SerifClock` → estilo `serif`.
  - `SerifDayClock` → estilo `serifday`.
  - `SerifStackClock` → estilo `serifstack`. El texto lateral es un `Text` rotado -90° dentro de un `Item` de ancho fijo; `fontSizeMode: Fit` lo encoge para que quepa.
  - `SerifCalendarClock` → estilo `serifcal`. La columna de la derecha toma el ancho que sobra tras el número del día.
  - `SerifShadowClock` → estilo `serifshadow`. La sombra es un `MultiEffect` aplicado como `layer.effect` al bloque completo; se desactiva con `Theme.shellPerf`. Para ajustarla: `shadowOpacity`, `shadowBlur` y los desplazamientos `shadowHorizontalOffset`/`shadowVerticalOffset`.
  - `CityBox` → editor de ciudad del clima.
- Ajuste de la tarjeta al contenido
  - Cada bloque serif expone un `id` que permite medir su contenido: `sfTime`, `sdDay`/`sdTime`/`sdDate`, `skRow`, `scRow` y `ssTime`/`ssDay`/`ssCol`. `fitW` y `fitH` eligen el que corresponde al estilo activo.
  - El contenido sigue escalando con el tamaño de la ventana (`availW`, `maxH`); la tarjeta solo se encoge alrededor de él. Si la ventana es mucho más grande que el texto, queda área transparente alrededor de la tarjeta.
  - Para más o menos aire, ajustar `padX` y `padY`.
  - `serifshadow` centra su contenido en la ventana como el resto de estilos serif (antes quedaba pegado a la izquierda).
- Estilos apilados (`vertical`, `serifstack`)
  - Horas y minutos usan el mismo tamaño de letra y la hora va siempre con dos dígitos (`hourPad`, por ejemplo `09`) para que ambas líneas queden alineadas. En `vertical` el tamaño sale de `TextMetrics` (`vtm`) y de la altura libre tras reservar AM/PM y fecha; entre las dos líneas hay una barra fina en lugar de los dos puntos.
- Formato 12/24 horas
  - `hourStr`, `minStr` y `apStr` se calculan desde `clock.date` (no con `Qt.formatTime`, donde `h` sin `AP` devuelve 24 h). Con `hour24` activo se muestra `HH:mm`; desactivado, la hora va de 1 a 12 sin cero inicial y el sufijo es `AM` o `PM`. `mainStr` y los estilos apilados (`vertical`, `serifstack`) usan estos valores.
- Actualización
  - El `SystemClock` avanza cada segundo cuando `tick` es verdadero (`seconds` activo, `analog` o `hybrid`) y cada minuto en el resto. El texto `:ss` solo aparece si la opción `seconds` está activa.
- Tamaños por defecto (serif)
  - `styleSizes` en `WidgetRegistry.qml`: `serif` 480×200, `serifday` 440×250, `serifstack` 340×225, `serifcal` 450×200, `serifshadow` 470×225. El texto escala con el tamaño de la ventana, así que estos valores fijan qué tan grande nace. Solo afectan a widgets nuevos o al cambiar de estilo; los ya guardados conservan su tamaño.
  - En `serifstack` el texto vertical (día y fecha) se encoge para caber en la altura de los números: por eso usa poco espaciado entre letras (`letterSpacing: 2`) y un separador corto.
- Fuente del reloj (serif)
  - Opción `fontFamily` (vacía = automática). En Ajustes aparece como un selector con buscador (`Settings/pages/WidgetFontPicker.qml`): cada fuente se muestra con su propio tipo, las serif sugeridas van primero y «Automática» devuelve al comportamiento por defecto.
  - `customFont` resuelve el nombre con `Theme.resolveFont`; si la fuente no existe en el equipo, `serifFamily` cae a la automática. Aplica a los cinco estilos serif.
  - La tarjeta ajustada al contenido se recalcula sola al cambiar de fuente.
- Tipografía serif
  - `serifFamily` usa `customFont` si está definida; si no, busca la primera instalada de: Playfair Display, Cormorant Garamond, Libre Baskerville, Noto Serif, DejaVu Serif; si no hay ninguna usa `serif` del sistema. Para cambiar el aspecto, instala una de esas fuentes o edita la lista en `serifFamily`.
- Legibilidad sin fondo (estilos serif)
  - Sin tarjeta el texto claro se pierde sobre wallpapers claros. Dos opciones lo resuelven; ambas solo actúan con `background` apagado (con tarjeta se ignoran).
  - `textShadow` (activa por defecto): contorno de sombra nítido sobre el texto. Aplica a `serif`, `serifday`, `serifstack` y `serifcal`. `serifshadow` ya lleva su propia sombra marcada y no muestra esta opción.
  - `darkText` (apagada por defecto): cambia el texto a tonos oscuros para wallpapers claros. Aplica a los cinco estilos serif. Los colores salen de `ink`, `inkSoft`, `accent` y `rule` en `ClockWidget.qml`; los bloques serif ya no leen `Theme.text`, `Theme.subtext` ni `Theme.primary` directamente.
  - `shadowOn` también se apaga con `Theme.shellPerf`.
- Opciones por estilo
  - `seconds` y `hour24`: aplican a todos los estilos serif (con `hour24` desactivado aparece AM/PM).
  - `date`: aplica a `serifday`, `serifstack` y `serifcal` (el día de la semana siempre se muestra).
  - `background`: los estilos serif nacen con `background: false` (texto sobre el fondo de pantalla). Se puede activar en Ajustes para dibujar la tarjeta.
  - `textShadow`: `serif`, `serifday`, `serifstack`, `serifcal`. `darkText`: los cinco estilos serif. Ambas se declaran en `defaults` y `styleOptions` de `WidgetRegistry.qml` y sus textos son `wgOpt_textShadow` y `wgOpt_darkText`.
- Valores por defecto por estilo (`styleDefaults`)
  - Al crear un widget o cambiar de estilo, las claves listadas en `styleDefaults` se reescriben con el valor del estilo nuevo. Al volver a un estilo sin entrada, esas claves regresan al valor de `defaults`.
- IPC (target `widgets`, ver WIDGETS.md)
  ```bash
  quickshell ipc -c OozeShell call widgets add clock serif
  quickshell ipc -c OozeShell call widgets add clock serifday
  quickshell ipc -c OozeShell call widgets style <id> serifstack
  quickshell ipc -c OozeShell call widgets option <id> hour24 false
  ```
- Cómo añadir otro estilo
  1. Añadirlo a `styles` y `styleSizes` en `WidgetRegistry.qml` (y a `styleDefaults`, `styleOptions` si aplica).
  2. Crear un bloque con `visible: w.sty === "<estilo>"` en `ClockWidget.qml`.
  3. Añadir `wgStyle_<estilo>` en `LangEs.qml` y `LangEn.qml`.

- Estilo `serifstack` y espacios laterales
  - Los dígitos y la etiqueta vertical tienen una proporción fija: si el widget es más ancho que su contenido, los lados quedan vacíos. `numPx` ahora se calcula con la altura de línea y el ancho medidos (`skm`), así que llena el eje que limite y no desborda. El tamaño por defecto pasó a 200 × 225.
  - `sk.numPx` → vigilar. Los coeficientes `hCoef` (−0.14 es el solape entre filas) y `labelW` (16 % de la altura) deben coincidir con `Column.spacing` y el ancho de la etiqueta; si se cambia uno, cambiar el otro.
  - Los widgets ya creados conservan su tamaño guardado: reducirlos a mano o volver a añadirlos.


- Estilos de `ClockDesigns` (`designStyle`)
  - `ClockWidget.qml` los delega con un `Loader` en `Modules/Widgets/clock/ClockDesigns.qml`; no usan `TimeText` ni `WidgetCard`.
  - Fondo: `stack`, `stacked`, `stackorbit`, `stackpills`, `thinstack`, `orbit`, `ghost`, `tilt`, `flip`, `flipdigits`, `thin`, `gradient` y `pixeldigits` dibujan una `WidgetCard` detrás (propiedad `designCard` de `ClockWidget.qml`, opción `background`). `stackcard` dibuja su propia tarjeta oscura. `drip`, `island` y `wavecard` usan `WidgetSkin` (el goteo es el marco `drip`, con gotas en el borde) y `cloud` su propia silueta.
  - Ajuste: `thinstack`, `flip`, `flipdigits`, `thin` y `gradient` escalan su contenido (`scale`) para caber siempre dentro de la tarjeta; `ghost` deja un margen interior. `stack` y `stacked` nacen en 430 × 380, `stackcard` en 360 × 300, `stackorbit` en 380 × 300, `stackpills` en 340 × 260 y `ghost` en 400 × 300. En `thin` y `gradient` la hora se centra y la fecha va fija abajo.
  - Dentro de `ClockDesigns` cada estilo es un `Loader` independiente (`V { name: ... }`): solo se instancia el activo.
  - Entradas: `variant`, `now`, `h24`, `showSeconds`, `showDate`, `family`, `customFamily`, `loc`, `showBg`, `bgAlpha`.
  - Fuente de la familia apilada (`stacked`, `stackcard`, `stackorbit`, `stackpills`): `heavy` usa `customFamily` (opción `fontFamily`) si existe; si no, la primera instalada de Fredoka, Baloo 2, Nunito y M PLUS Rounded 1c; si no hay ninguna, `family`. Todos piden peso Black; Qt toma el más cercano que la fuente ofrezca. El resto de estilos de `ClockDesigns` sigue con `family`.
  - Colores: solo `Theme.*` (`tone`, `light`, `dark`, `ink`).
  | estilo | qué muestra |
  |---|---|
  | `stack` ("Bicolor") | cuatro dígitos grandes bicolor en dos filas con separación entre filas y columnas, sombra y chip de fecha |
  | `stacked` ("Apilados") | igual que `stack` pero con dígitos en peso Black de una fuente redondeada pesada (`heavy`), encimados (14 % en columnas, 7 % en filas) y con sombra proyectada sobre todo el bloque; usa `StackDigits` con `colStep`, `rowStep`, `shift`, `fam` y `shadow` |
  | `stackcard` ("Tarjeta oscura") | tarjeta vertical oscura con borde claro y los cuatro dígitos apilados; el primer y el último dígito van atenuados, los otros dos en el color del texto; chip de fecha al costado |
  | `stackorbit` ("Apilados orbital") | dígitos apilados con un anillo elíptico inclinado −18° y dos puntos que giran despacio sobre él (animación apagada con `Theme.shellPerf`); nace sin fondo |
  | `stackpills` ("Píldoras") | horas en una píldora de color `primary` y minutos en otra más alta en tono claro, texto oscuro con `Text.Fit` y sombra; nace sin fondo |
  | `thinstack` | horas sobre minutos en trazo fino + chip vertical |
  | `orbit` | dígitos dentro de un anillo con punto de progreso (segundos o minutos) + fecha y `:ss` |
  | `ghost` | horas fantasma y minutos en contorno superpuestos (el contorno usa `Text.QtRendering` para que las esquinas de las curvas salgan limpias) |
  | `drip` | hora y fecha dentro del marco slime `drip` de `WidgetSkin`; las gotas cuelgan del marco |
  | `tilt` | dos fichas inclinadas + chip |
  | `flip` | dos tarjetas de cristal con separador y AM/PM |
  | `flipdigits` | cuatro tarjetas, un dígito cada una |
  | `thin` | hora fina con los minutos desplazados un 13 % hacia abajo, segundos suaves y fecha espaciada |
  | `gradient` | hora gruesa con degradado, minutos desplazados un 13 % hacia abajo y fecha espaciada |
  | `island` | cápsula con icono, divisor, hora y fecha (usa `WidgetSkin`); hora y fecha se encogen (`Text.Fit`) para que los segundos no se salgan |
  | `pixeldigits` | hora en fuente píxel con destellos y fecha entre líneas |
  | `cloud` | nube de una sola silueta (cuerpo en cápsula y tres bultos) con borde fino, sombra proyectada, luna y estrellas; la fecha es una pastilla sólida con sombra; de día (6–18 h) muestra un sol con rayos y sin estrellas, de noche luna y estrellas; el texto va dentro del cuerpo |
  | `wavecard` | tarjeta de cristal con ola inferior recortada con máscara a la forma de la tarjeta |
  - Opciones: `seconds` (orbit, ghost, thin, island) y `date` según `styleOptions`. Los tamaños por estilo están en `styleSizes`.
  - Coste: la hora usa `SystemClock` por minutos; pasa a segundos solo con la opción `seconds`.
  - Animaciones (se apagan con `Theme.shellPerf` o con el widget oculto, propiedad `animated`)
    - Cambio de dígito: `T { pulse: true }` hace un fundido con rebote al cambiar el texto (stack, thinstack, drip, ghost, flip, flipdigits, tilt, thin, gradient, island, pixeldigits, cloud, wavecard).
    - `orbit`: el punto avanza de forma continua (`secProgress` con `Behavior`, sin animar el salto de vuelta a 0).
    - `drip`: las gotas se alargan y se encogen en bucle; `cloud`: la nube flota y las estrellas titilan; `wavecard`: la ola se desplaza (una sola `Shape` que se traslada, sin recalcular la ruta).
  - Nitidez: el texto de `ClockDesigns` (`T`) usa `Text.QtRendering` (campo de distancia, suave a cualquier escala) por debajo de 96 px y `Text.CurveRendering` solo en tamaños grandes; el renderizado por curvas en tamaños medianos dejaba dientes de sierra. El umbral está en `renderType` de `T`.
  - Medición de glifos: `stack` usa `TextMetrics` (`Glyph`) para colocar cada dígito por su altura visual real; `ghost`, `cloud` y `pixeldigits` usan `fontSizeMode: Text.Fit`. Así nada se sale del widget con cualquier fuente.
  - `SlimeDrop.qml` ya no lo usa el reloj.

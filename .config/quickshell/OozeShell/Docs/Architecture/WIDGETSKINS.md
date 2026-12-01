# WIDGETSKINS — marcos compartidos de los widgets

- Qué es
  - `WidgetSkin` dibuja el marco de un widget. Lo usan sysinfo, mpris, visualizador y reloj para verse como una misma familia.
  - Todo sale de `Theme.*`: cambia con cualquier paleta. El borde y el relleno se calculan mezclando `primary` con `surfaceHigh` y `bg`.
- Archivos
  - `Modules/Widgets/skins/WidgetSkin.qml` → único componente (declarado en `Modules/Widgets/qmldir`).
- Marcos (`kind`)
  | kind | forma | notas |
  |---|---|---|
  | `glass` | cápsula redondeada con borde interior | `Rectangle`, el más barato |
  | `checker` | rectángulo redondeado (radio 22 % del alto) + esquina de ajedrez | el ajedrez es un `Repeater` fijo de 36 celdas cubre toda la tarjeta (tenue, más marcado en la esquina superior izquierda) y se recorta con máscara (`MultiEffect`) a su forma |
  | `tech` | octágono con chaflanes, doble contorno y franjas inclinadas | `Shape` con `PathSvg` |
  | `drip` | slime: cuerpo de gelatina con borde ondulado, brillos y gotas con cuello fino y bulbo | ruta generada en JS con semilla fija (`seed`); `dripSpec` define cada gota |
  | `cat` | cápsula con orejas | la silueta completa es una sola ruta |
- Propiedades
  - `kind`, `tone`, `alpha`, `blur`, `seed` → entrada.
  - `inner` → rectángulo donde colocar el contenido (excluye orejas y gotas). Es lo que debe usar cada widget para su layout.
  - `corner` → radio efectivo del marco; sirve para apartar controles de los extremos redondeados.
- Bloques de `WidgetSkin.qml`
  - Geometría → `ear`, `drop`, `wave`, `insetX`, `bodyY`, `bodyH`, `corner`, `inner`.
  - Colores → `fillTop`, `fillBot`, `edge`, `shine`.
  - Rutas → `techPath`, `dripPath`, `catPath`; se recalculan solo al cambiar el tamaño.
  - Blur → `WidgetBlur` sobre `inner`.
  - Glass / Checker, Silueta, Detalles tech, Brillo (drip) → las capas visibles según `kind`.
- Rendimiento
  - Sin animaciones: las rutas son estáticas y el renderer de curvas las dibuja una vez.
  - Un `WidgetSkin` por widget; no se instancia nada del marco que no corresponde al `kind`.

- Slime
  - El `drip` imita el slime de las referencias: gelatina translúcida mezclando `primary` con `bg` (más oscura abajo), borde claro (`edge`) y brillos tenues solo en las gotas (sin líneas en el borde superior).
  - El relleno es oscuro a propósito: el texto claro y las barras claras de sysinfo y mpris (propiedad `jelly`) mantienen contraste con cualquier paleta.
  - `SlimeDrop.qml` dibuja una gota suelta (raíz ancha, cuello, bulbo y brillo); la usa el reloj `drip`.

- Colores
  - `WidgetSkin` busca su `WidgetBase` (`host`) y toma `tone`, `paper` y `line` de `colorAccent`, `colorBg` y `colorBorder`. El relleno parte de `paper` (oscuro por defecto). Ver WIDGETCOLORS.md.

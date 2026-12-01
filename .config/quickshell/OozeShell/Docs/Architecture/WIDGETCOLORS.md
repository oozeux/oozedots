# WIDGETCOLORS — colores personalizables de los widgets

- Qué es
  - Cada widget puede tener cuatro colores propios. Si una opción está vacía se usa el color del tema, así que nada cambia hasta que el usuario elige uno.
  - Aplica a los tipos `clock`, `sysinfo`, `audiovisualizer`, `mpris`, `weather` y `pomodoro` (lista en `WidgetRegistry.colorTypes`).
- Opciones (guardadas en `widgets.toml`, dentro de `options`)
  | clave | qué pinta | valor vacío |
  |---|---|---|
  | `colorBg` | fondo del marco o tarjeta | `Theme.bg` |
  | `colorAccent` | acento: aros, barras, dígitos de color | `Theme.primary` |
  | `colorText` | texto principal (el secundario se deriva al 70 %) | `Theme.text` / `Theme.subtext` |
  | `colorBorder` | borde del marco y anillo degradado | `colorAccent` |
  - Formato: `#rrggbb` o `#rrggbbaa`. Un valor inválido se ignora y se usa el del tema.
- Archivos y bloques
  - `Modules/Widgets/WidgetBase.qml`
    - Bloque «Colores personalizados»: `customColor(key, fallback)` valida el texto y devuelve el color; expone `colorBg`, `colorAccent`, `colorText`, `colorSubtext`, `colorBorder`. Todo widget los hereda.
  - `Modules/Widgets/skins/WidgetSkin.qml`
    - Busca su `WidgetBase` al crearse (`host`) y deriva `tone`, `paper` (fondo) y `line` (borde).
    - Bloque «Colores»: el relleno mezcla `paper` con `tone` (14 % arriba, 4 % abajo; slime 30 % / 10 %). Antes mezclaba `surfaceHigh`, que es claro y lavaba el widget.
  - `Modules/Widgets/WidgetCard.qml` y `WidgetBorder.qml`
    - La tarjeta usa `colorBg`; el anillo degradado usa `colorBorder` mediante la propiedad `tone`.
  - `Modules/Widgets/sysinfo/*`, `mpris/MprisWidget.qml`, `audiovisualizer/*`, `clock/*`
    - Leen `colorAccent`, `colorText` y `colorSubtext` del widget en lugar de `Theme.*`.
    - `ClockDesigns.qml` recibe `tone`, `ink`, `paper` e `inkSub` desde `ClockWidget.qml`.
  - `Modules/Widgets/WidgetRegistry.qml`
    - `colorDefaults` y `colorPickers` se añaden a los tipos de `colorTypes`; `appearanceKeys` incluye las cuatro claves para que salgan en «Apariencia».
  - `Settings/pages/WidgetColorPicker.qml`
    - Botón Auto, muestras rápidas y campo hexadecimal. Emite `picked(hex)`.
  - `Settings/pages/WidgetOptionGroup.qml`
    - Si el selector de una opción es `color` dibuja `WidgetColorPicker`.
  - `Services/Lang/languages/LangEs.qml` y `LangEn.qml` → `wgOpt_colorBg`, `wgOpt_colorAccent`, `wgOpt_colorText`, `wgOpt_colorBorder`, `wgColorAuto`.
- IPC (target `widgets`)
  ```bash
  quickshell ipc -c OozeShell call widgets option <id> colorBg "#1b1d29"
  quickshell ipc -c OozeShell call widgets option <id> colorAccent "#d9c7ff"
  quickshell ipc -c OozeShell call widgets option <id> colorBg ""
  ```
- Cómo añadir los colores a otro tipo de widget
  1. Heredar de `WidgetBase` y leer `colorBg/colorAccent/colorText` en lugar de `Theme.*`.
  2. Añadir el id del tipo a `WidgetRegistry.colorTypes`.
- A vigilar
  - `weather/CityBox.qml` y `weather/WeatherBadge.qml` siguen usando `Theme.*`.
  - Un `WidgetSkin` fuera de un `WidgetBase` usa los colores del tema.


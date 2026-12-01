# PALETTES — Paletas manuales

- Qué es: paletas fijas que reemplazan a matugen (Ajustes → Configuración avanzada → Apariencia → modo Paletas).
- Archivos:
  - `COMMON/Theme.qml` → `manualPalettes` (datos), `paletteOrder` (orden mostrado), `paletteIsDark`, `applyManualPalette`.
  - `Settings/PaletteGallery.qml` → galería: vista previa en vivo, filtros Todas/Oscuras/Claras y tarjetas agrupadas por familia.
  - `Settings/SettingsSourceCards.qml` → selector de fuente de color (Automática/Matugen o Paletas fijas) en tarjetas horizontales compactas: chip de icono a la izquierda y nombre con subtítulo a la derecha.
  - `Settings/pages/AppearancePage.qml` → arma el modelo de la galería (`value/label/color/onColor/bg/surface/surfaceHigh/text/subtext/tertiary/dark/group`).
  - `Services/Lang/languages/Lang{Es,En}.qml` → claves `advPalGroup_*`, `advPalDark`, `advPalLight`.
- Grupos (`family`): `classic` (sin campo), `pastel`, `pink`, `nature`, `cozy` (solo con tema CoOzey, salvo la activa).
- Orden: dentro de cada grupo salvo `classic`, primero las claras y luego las oscuras.
- Tarjeta: fondo y texto con los colores de la propia paleta, tira de cuatro muestras (superficie, superficie alta, primario, terciario) y etiqueta Clara/Oscura; la activa lleva borde primario y check.
- Vista previa: al pasar el ratón por una tarjeta, la ventana en miniatura de la cabecera se pinta con esa paleta y muestra «Vista previa»; sin hover muestra la seleccionada. No llama a `Theme.applyManualPalette`, así que no dispara la sincronización con el sistema; solo el clic aplica.
- Añadir una paleta: agregar al FINAL de `manualPalettes` (el índice se guarda en las preferencias) con los 13 campos y `family`.
- Elegir «Paletas» no aplica ninguna: `Theme.chooseColorSource(true)` solo activa `Theme.paletteBrowse` (no se guarda) y muestra la galería sin tarjeta marcada. Los colores siguen siendo los de matugen hasta que se hace clic en una tarjeta (`AppearancePage.pickPalette` → `setManualPaletteIndex` + `setPaletteMode(true)`). Elegir «Automática» limpia `paletteBrowse` y restaura matugen.
- Vigilar: `setPaletteMode` apaga `paletteBrowse` en cada llamada, así que IPC, `enableCozy` o `setPaletteByName` siguen aplicando de inmediato. Cualquier código nuevo que use `Theme.paletteMode` para decidir qué mostrar en la UI debe considerar también `paletteBrowse` (como `AppearancePage.palettesView`); el resto (wallpapers, matugen) debe seguir leyendo solo `paletteMode`.

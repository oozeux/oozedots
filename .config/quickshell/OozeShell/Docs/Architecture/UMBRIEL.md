# UMBRIEL

Soporte del compositor Umbriel (Noctalia). Configuración en `~/.config/umbriel/`.

## Piezas

| Archivo | Rol |
|---|---|
| `COMMON/UmbrielState.qml` | Backend: `umbriel subscribe workspaces,windows,outputs,keyboard_layout,overview`. Expone monitores, clientes, workspaces, fullscreen y layout de teclado con la misma forma que `NiriState`. |
| `COMMON/WM.qml` | Detecta Umbriel por `UMBRIEL_SOCKET` o, de respaldo, por el socket `$XDG_RUNTIME_DIR/umbriel-$WAYLAND_DISPLAY.sock` ; el socket de la sesión tiene prioridad sobre variables heredadas de otros compositores (`NIRI_SOCKET`, `HYPRLAND_INSTANCE_SIGNATURE`) y enruta todo a `UmbrielState`. |
| `COMMON/WmAppearance.qml` | Escribe `autogen/theme.toml`, `themerules.toml`, `layout.toml`, `animprofile.toml`. Umbriel recarga solo al guardar. |
| `Services/Hide/HideConfig.qml` | Genera `autogen/hide.toml` con `block_capture` (solo ventanas). |
| `Modules/Keybinds/keybinds_tool.py` | `list --wm umbriel` (lectura) y marca `onlyWm` en binds exclusivos. |
| `Modules/Keybinds/Keybinds.qml` | Hoja de atajos: solo muestra los del WM activo. |

## Atajos exclusivos y notas

Cada bind de `sections` (LangEn/LangEs) lleva `wm: [...]`. Los que no cubren el WM activo se **ocultan** y pasan a la última pestaña "Solo en otros compositores", como nota (sin teclas), para saber dónde buscarlos al cambiar de compositor. Los exclusivos del WM activo muestran la etiqueta "Solo en: X".

Para marcar un bind nuevo como exclusivo: agregar `wm: ["umbriel"]` en ambos idiomas. En el editor de Ajustes, ampliar `UMBRIEL_ONLY` en `keybinds_tool.py`.

## Solo Umbriel

Fijar ventana, pestañas de columna, regiones de stacking, screencast por submap, mostrar escritorio, mover a monitor, hot corner, `window-kill`, cheatsheet nativo, mover a escritorio sin seguir.

## Listas del stream nativo

`WmStream` entrega las listas JSON como objetos tipo arreglo que no pasan `Array.isArray`. `UmbrielState.list` los convierte; usarlo siempre en lugar de `Array.isArray` al leer `ev.data`.

## Overview y hot corner

El hot corner es de Umbriel, no del shell: se desactiva en `~/.config/umbriel/config.toml` con `[hot_corners.top_left]` y `enabled = false`. El overview se abre con `Mod+Tab` y `Mod+Alt+O` (`overview-toggle`).

## Límites conocidos

- Hide no cubre layers: Umbriel no tiene regla de captura para ellas.
- El layout de teclado se lee del evento `keyboard_layout` y, de respaldo, de `umbriel keyboard-layouts`.
- Un solo `gap`: `gapsIn` se oculta, igual que en Niri.

## Marco completo: barra a ancho total

- Síntoma: con el marco en estilo «Completo» y la barra arriba, quedaba un hueco de la altura de la barra por el grosor del marco (p. ej. 32 × 11 px) en las dos esquinas superiores, donde se veía el wallpaper.
- Causa: Umbriel (wlroots) coloca una superficie de capa con zona exclusiva dentro del área libre que dejan las zonas exclusivas ya procesadas. Las franjas laterales del marco (`Border.qml`, capa Overlay) reservan `Theme.frameThickness` a izquierda y derecha, así que el fondo de la barra (`barPanel`, `ExclusionMode.Auto`) se estrechaba esa misma cantidad por lado.
- Corrección (`Bar.qml`): con `WM.barIgnoresZones` (solo Umbriel) y marco completo (`barModule.splitBarZone`), `barPanel` pasa a `ExclusionMode.Ignore` y ocupa todo el ancho. El espacio de la barra lo reserva `barReserve`, una ventana transparente de 1 px, sin máscara, en la misma capa y con `exclusiveZone: Theme.barOffset`.
- Con estilo «Esquinas», marco apagado o barra separada (flotante, islas, modular) no hay franjas y se mantiene el modo `Auto`.
- No se encontró en el código del shell ninguna corrección previa para Niri; si existe vive fuera (config del compositor). Para aplicar esto a otro WM basta añadirlo a `WM.barIgnoresZones`.

## Funciones a vigilar o modificar

Si cualquiera de estos falla por favor reportar para hacer las
correcciones.

- **`Bar.qml` → `splitBarZone` y `barReserve`**: dependen de que el compositor respete `exclusive_zone = -1` (ancho completo) y la zona de una ventana de 1 px. Si el orden de procesado cambiara en una versión nueva de Umbriel, la barra seguiría a ancho completo, pero conviene revisar que las ventanas no se superpongan a la barra. `barReserve` debe copiar los anclajes de `barPanel`; si se cambia uno hay que cambiar el otro.

- **`UmbrielState.winSize/winPos/wsOfWindow`**: leen campos del IPC con varios nombres posibles porque la forma exacta no está fijada en la documentación. Si `umbriel windows --json` muestra otros nombres, ajustar ahí. Es lo primero que se rompe tras una actualización de Umbriel.
- **`UmbrielState.applyKeyboard`**: acepta string u objeto; confirmar con `umbriel subscribe keyboard_layout`.
- **`WmAppearance.umbrielAnimDefs`**: curvas traducidas a mano desde los springs de Niri. Conviene afinarlas a gusto; las claves TOML de `[animation.*]` pueden cambiar entre versiones.
- **`WmAppearance.umbrielRulesText`**: las reglas globales (blur/opacidad) deben incluirse antes de `modules/rules.toml` en `config.toml`; si se reordena, pisan las reglas por app.
- **`UMBRIEL_ONLY` (keybinds_tool.py)**: lista de acciones exclusivas a mano; se desactualiza si se agregan acciones.
- **`coding-toggle.sh`**: depende del formato JSON de `umbriel config get --json`.
- **`modules/effects.toml`**: la ruta del preset (`/run/current-system/sw/share/umbriel/effects`) es la de NixOS; otras distros usan `/usr/share/umbriel/effects`. No está incluido por defecto: agregarlo en `[include.optional]`.

## Colores

`umbriel/matugen/umbriel-colors.toml` es la plantilla. Registrarla en `~/.config/matugen/config.toml`:

```toml
[templates.umbriel]
input_path = "~/.config/matugen/templates/umbriel-colors.toml"
output_path = "~/.config/umbriel/colors.toml"
```

## Barras de título

`WmAppearance.umbrielRulesText` escribe la regla global `title_bar = "on"` en `themerules.toml` cuando `appearance.titleBars` está activo. Capacidad `titleBar` en `WM.capTable` (solo Umbriel). Detalle en `APPEARANCE.md`.

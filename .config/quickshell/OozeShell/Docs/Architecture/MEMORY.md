# MEMORY — uso de RAM y VRAM

## Medir

`Tools/mem-report.sh [PID]` imprime Rss, Pss, Pss_Anon, Pss_File, mapeos más grandes, hilos, variables de entorno activas, ventanas layer-shell `oozeshell-*` y procesos hijos.

- **Rss** incluye librerías compartidas (Mesa, Qt, LLVM): sobreestima. Usar **Pss** como cifra real.
- **Pss_Anon** es el heap propio (QML, JS, imágenes decodificadas). Es lo que se puede reducir desde el código.
- **Pss_File** son librerías mapeadas: no depende de OozeShell.

## Palancas existentes

| Palanca | Efecto |
|---|---|
| `OOZESHELL_LAZY_WINDOWS=1` o ajuste «Paneles bajo demanda» | los popups se montan al abrir y se destruyen al cerrar (VRAM y RAM) |
| `OOZESHELL_SETTLE_MS` | espera antes de animar un popup recién montado |
| `Theme.trimMemory()` | `gc()` + `malloc_trim` (módulo nativo `MemoryTrim`) |
| `Tools/ooze-launch.sh` | arranque con `MALLOC_ARENA_MAX=2` y umbrales de trim bajos |
| `MemoryTrim.tune()` | aplica los mismos umbrales de `malloc` desde el módulo nativo al cargar `Theme`, aunque el shell se lance con `quickshell -p` a secas; `OOZE_MALLOC_TUNE=0` lo desactiva y `MALLOC_ARENA_MAX` en el entorno lo respeta |

## Dónde se va la RAM

- **Rss ≠ memoria propia.** En un `quickshell` típico de OozeShell, `RssFile` (~180 MiB) son Qt, Mesa/NVIDIA y fuentes mapeadas; solo `RssAnon` (~290 MiB) es heap del proceso.
- **Ventanas montadas.** Con «Paneles bajo demanda» apagado hay ~20 superficies layer-shell a pantalla completa vivas; cada una arrastra su escena Qt Quick, su contexto GL y el heap del driver. Es el factor más grande y se elimina con el ajuste.
- **Arenas de glibc.** Sin `MALLOC_ARENA_MAX` cada hilo puede abrir su propia arena y el heap queda fragmentado; `malloc_trim` solo recupera parte. `MemoryTrim.tune()` y `ooze-launch.sh` lo limitan.
- **Pico vs. actual.** `VmHWM` (pico) es mayor que `VmRSS` por aperturas de Walls, Launcher o ajustes; `idleTrim` devuelve ese exceso al sistema, pero no antes de 2 min.

## Imágenes

- Toda `Image` que muestre un archivo del usuario declara `sourceSize` para no decodificar la resolución original (un fondo 4K cuesta ~33 MiB).
- Las portadas de Mpris pasan por `MdCover` con `decodeSize`.
- `Modules/Dashboard/HomeGallery.qml` y `Services/Launcher/LauncherCarousel.qml` ya limitan su decodificación.

## Cambios

- `native/AnimationController/MemoryTrim.cpp`: `tune(arenaMax, mmapThreshold, trimThreshold, topPad)` sobre `mallopt`; `COMMON/Theme.qml` lo llama al cargar el módulo nativo.
- `Modules/Dashboard/HomeGallery.qml`, `Services/Launcher/LauncherCarousel.qml`: `sourceSize`.
- `shell.qml`: `idleTrim` ejecuta `Theme.trimMemory()` cada 2 min si no hay popups, notificaciones ni cambio de wallpaper en curso.
- `Tools/mem-report.sh`: diagnóstico.

## Arranque recomendado

```
OOZESHELL_SETTLE_MS=200 OOZESHELL_LAZY_WINDOWS=1 Tools/ooze-launch.sh
```

Lanzar con `quickshell -c OozeShell` directamente omite los `MALLOC_*` de `ooze-launch.sh`.

## Arranque desde el compositor

Lanzar con `quickshell -p …/shell.qml` omite `ooze-launch.sh`. Para conservar el ajuste sin recompilar el módulo nativo:

```
exec-once = env MALLOC_ARENA_MAX=2 MALLOC_MMAP_THRESHOLD_=131072 MALLOC_TRIM_THRESHOLD_=131072 OOZESHELL_SETTLE_MS=200 quickshell -p ~/.config/quickshell/OozeShell/shell.qml
```

## Cómo comprobar el efecto

```
Tools/mem-report.sh > antes.txt
Tools/mem-report.sh > despues.txt
```

Comparar `Pss_Anon`, no `Rss`, y el número de ventanas `oozeshell-*`.

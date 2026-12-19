# Modo prueba y emulación

El instalador tiene dos formas de probar sin cambiar tu equipo:

| Modo | Cómo | Qué hace | Cuándo usarlo |
| --- | --- | --- | --- |
| Vista previa | `--dry-run` | Hace las preguntas e imprime una lista del plan. No ejecuta nada. | Ver rápido qué opciones elegiste. |
| Emulación | `--emulate` | Ejecuta **todo el instalador real** en una copia aislada y, al final, informa qué cambiaría. | Saber qué paquetes, enlaces y archivos se tocarían antes de instalar. |

```bash
./install-oozedots.sh --emulate            # con preguntas
./install-oozedots.sh --emulate -y         # con las respuestas sugeridas
./oozedots instalar                        # botón «Emular» en el TUI
OOZE_EMU_KEEP=1 ./install-oozedots.sh --emulate   # conserva la copia para inspeccionarla
```

## Cómo funciona

1. Crea una carpeta temporal `oozedots-emu.XXXXXX` y la usa como `HOME`.
2. Copia el repositorio dentro (sin `.git` ni `OozeWalls`).
3. Copia tus configuraciones existentes que el instalador podría tocar (`~/.config/hypr`, `~/.zshrc`, `~/.local/bin/oozeshell`…) y reescribe los enlaces hacia `~/dotfiles` para que apunten a la copia. Así los conflictos, respaldos y «ya enlazado» se comportan igual que en la instalación real. Las carpetas de más de 100 MB (`OOZE_EMU_CAP_KB`) se sustituyen por una carpeta vacía.
4. Antepone al `PATH` un directorio de **comandos interceptados**.
5. Lanza el instalador de la copia, con el mismo preset o las mismas respuestas.
6. Compara la carpeta temporal antes y después, imprime el informe y la borra.

## Qué se intercepta y qué no

| Se intercepta (solo se registra) | Se ejecuta de verdad, pero dentro de la copia |
| --- | --- |
| `sudo` (todo), `pacman -S/-Syu`, `paru`/`yay -S`, `makepkg` | `pacman -Q`, `-Qq`, `-Si` y demás consultas |
| `systemctl enable/start…` (las consultas pasan) | `unzip`, `ln`, `mv`, `cp`, `sed -i`, `chmod`, `mkdir` |
| `git clone`, descargas con `curl`/`wget` | `git` de solo lectura, `curl` de comprobación de red |
| `cargo`, `cmake`, `ninja`, `make`, `pip`, `uv`, `npm` | escritura de `env.lua`, `.zshrc`, informes |
| `chsh`, `usermod`, `reboot`, `pkill`, `fc-cache`, `gsettings` | |

Un paquete «instalado» en la emulación se recuerda: las consultas posteriores (`pacman -Q`) responden que existe, y `paru`, `cmake` o `cargo` aparecen cuando el instalador los habría instalado.

Las funciones que descargan o compilan (`install_oozeaudio`, `install_oozewalls`, `install_oozelogin`, `build_native`) se sustituyen por una nota `[SIMULADO]` y se dan por exitosas. Qué tal compilarían de verdad **no se verifica**.

## El informe

Al final aparecen cuatro secciones:

* **Comandos interceptados:** paquetes oficiales y del AUR, servicios, repositorios, compilaciones y otros comandos.
* **Enlaces simbólicos:** nuevos, reemplazados (con o sin respaldo) y los que ya estaban bien.
* **Archivos en tu carpeta personal:** creados, modificados y respaldos.
* **Cambios dentro del repositorio:** el instalador edita `env.lua` a través del enlace de `~/.config/hypr`, así que modifica un archivo versionado y crea un `.bak` dentro del repo. Se muestra el `diff`.

El código de salida es el del instalador: si la emulación se detiene con error, la instalación real fallaría en el mismo punto.

## Límites

* No detecta fallos de red, de espacio en `/` ni errores de compilación reales.
* El espacio libre se mide en la carpeta temporal, no en tu `HOME`.
* Los mensajes del instalador muestran rutas de la copia (`/tmp/oozedots-emu.…`) en lugar de `~`.
* Solo está disponible en `install-oozedots.sh`. `update-oozedots.sh` y `uninstall-oozedots.sh` siguen usando `--dry-run`.

## Bloques de `lib/emulate.sh`

| Bloque | Funciones | Función |
| --- | --- | --- |
| entorno aislado | `emu_seed_repo`, `emu_seed_home`, `emu_copy_item`, `emu_rewrite_links`, `emu_snapshot` | Preparan la copia y toman la lista de archivos antes y después. |
| comandos interceptados | `emu_write_shim`, `emu_write_shims` | Escriben el script `_shim` y un enlace por cada comando interceptado. |
| informe de acciones | `emu_report_actions` | Agrupa el registro de comandos con `awk`. |
| informe de archivos | `emu_diff_lists`, `emu_report_links`, `emu_report_files`, `emu_report_repo` | Comparan antes y después y clasifican cada cambio. |
| punto de entrada | `emulate_run`, `emu_cleanup` | Orquestan todo y borran la copia al salir. |
| ajustes dentro del entorno aislado | `emu_hooks`, `emu_note` | Sustituyen las funciones que descargan o compilan. |

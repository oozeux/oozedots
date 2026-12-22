# Centro de control (`oozedots.sh`)

Aplicación de pantalla completa que reúne instalar, actualizar y desinstalar.
Funciona igual en terminales gráficos, por SSH y en la consola de Linux (TTY).
No reemplaza a los scripts: los lanza con las opciones que eliges.

```bash
bash ~/dotfiles/oozedots.sh              # abre en Inicio
bash ~/dotfiles/oozedots.sh instalar     # abre en una sección
bash ~/dotfiles/oozedots.sh --classic    # menú de texto simple
```

## Secciones

| Sección | Qué hace |
| --- | --- |
| Inicio | Estado de la instalación, novedades del repositorio y componentes presentes. Comprueba novedades en segundo plano con `update-oozedots.sh --check`. |
| Instalar | Formulario con perfiles (Recomendado, Mínimo, Personalizado), vista previa (`--dry-run`) y confirmación con resumen. |
| Actualizar | Buscar novedades o actualizar con `--system`, `--force` y la política de archivos. |
| Desinstalar | `--restore`, `--oozewalls`, `--keep-oozeaudio`, vista previa y confirmación (por defecto «Volver»). |
| Registros | Salida completa de cada ejecución. |
| Ayuda | Teclas y notas. |

Teclas: `↑/↓` mover, `Espacio` marcar, `Enter` elegir, `Tab` cambiar de panel,
`Esc` volver, `1-6` ir a una sección, `i`/`p` instalar/vista previa, `c` (dos
veces) cancelar, `q` salir.

## Cómo se integra con los scripts

- **Instalar:** escribe un archivo `CLAVE=valor` y llama a
  `install-oozedots.sh --preset ARCHIVO`. El instalador se salta el menú, el
  cuestionario y la confirmación; el resto de preguntas toma su respuesta
  sugerida. Las claves están en `PRESET_MAP` (oozedots.sh) y `apply_preset`
  (install-oozedots.sh); añade una opción nueva en ambos.
- **Actualizar y desinstalar:** usan sus opciones existentes con `-y`.
- **Salida:** cada tarea corre con `OOZE_UI=plain`, sin terminal, y su salida
  va a `~/.local/state/oozedots/logs/<tarea>-<fecha>.log`.
- **Progreso:** `ui_phase` y `ui_step` (lib/ui.sh) escriben líneas
  `phase|i|n|título` y `step|i|n|título` en el archivo de `OOZE_EVENTS`, que la
  aplicación lee para las barras. Sin esa variable no pasa nada.
- **sudo:** si hace falta, la aplicación pide la contraseña en un cuadro propio.
  Las tareas corren sin terminal, así que no pueden reutilizar la sesión de
  `sudo`: `tui/askpass.py` les antepone en el `PATH` un `sudo` que usa
  `SUDO_ASKPASS`, también para `paru` y `makepkg`. La contraseña se guarda en un
  archivo con permisos `600` en `$XDG_RUNTIME_DIR` (o `/tmp`) y se borra al
  terminar la tarea o cerrar la aplicación; si el proceso muere de golpe, puede
  quedar hasta que se limpie esa carpeta.
- **Catálogo:** `lib/catalog.sh` es la lista de programas compartida por el
  instalador y la aplicación.

## Límites

- Mínimo 60 columnas y 18 filas; por debajo abre el menú clásico.
- Con menos de 84 columnas el panel lateral pasa a una barra de pestañas.
- Las tareas no leen el teclado: lo que un script pregunte más allá de las
  opciones del formulario toma su respuesta sugerida.
- Cancelar envía `SIGTERM` al grupo de procesos de la tarea; un paso a medias
  puede dejar archivos parciales (los scripts son reejecutables).
- `OOZE_TUI_DEBUG=archivo` guarda los errores internos de la aplicación.

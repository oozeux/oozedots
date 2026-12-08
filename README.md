# OozeDots Beta

**OozeDots** es un escritorio listo para usar en Linux con **Hyprland** y **OozeShell**, un shell propio hecho con Quickshell y Qt6: barra, lanzador, notificaciones, bloqueo, selector de fondos, dock y más, en un mismo estilo.

Funciona en **NixOS** (objetivo principal) y **Arch Linux**.

![Escritorio](screenshots/Desktop.png)

> **Lee esto antes de empezar**
> * Son ajustes personales: tendrás que adaptar monitores, GPU (pensado para **NVIDIA**), teclado y algunas rutas.
> * Requiere **Hyprland 0.55 o superior** (`hyprland.lua`).
> * En NixOS lo más fácil es combinarlo con [nix-home](https://github.com/shizukutakahashi55-del/nix-home).
> * Instalar reemplaza tu configuración actual por enlaces a este repositorio. Se pregunta antes y se guarda respaldo, pero conviene probarlo en una instalación nueva o en otro usuario.
> * Si usas NixOS recomiendo instalar OozeWalls con los Flakes y no con el instalador. Info: [OozeWalls](https://github.com/oozeux/oozewalls)

¿Nuevo en Linux? Mira [Primeros pasos](DotDocs/Primeros-pasos.md).

---

## Capturas

| Escritorio | Launcher | Terminal |
| --- | --- | --- |
| ![Escritorio](screenshots/Desktop.png) | ![Launcher](screenshots/Launcher.png) | ![Ghostty](screenshots/Terminal.png) |

| Barra | Selector de fondos |
| --- | --- |
| ![Barra](screenshots/Bar.png) | ![Selector de fondos](screenshots/WallpaperChanger.png) |

| Widgets | wlogout |
| --- | --- |
| ![Widgets](screenshots/Widgets.png) | ![wlogout](screenshots/wlogout.png) |

---

## Instalación

Necesitas Arch o NixOS con internet y un usuario normal con `sudo`. El repositorio debe estar en `~/dotfiles`.

```bash
sudo pacman -S --needed git
git clone https://github.com/oozeux/oozedots.git ~/dotfiles
cd ~/dotfiles
chmod +x install-oozedots.sh
./install-oozedots.sh
```

En NixOS usa `nix-shell -p git` en lugar del primer comando.

* Se abre un menú con letras grandes: elige **Instalación rápida** con las flechas y Enter, o **Personalizada** para decidir cada paso. Ejecútalo como usuario normal, nunca con `sudo`; `-y` acepta todas las respuestas sugeridas sin menú; `--dry-run` solo muestra el plan, sin cambiar nada.
* Las listas de programas (terminales, desarrollo, juegos, utilidades) se marcan con `Espacio` y se confirman con `Enter`.
* Si descargaste el repositorio en otra carpeta, el instalador ofrece crear el acceso directo `~/dotfiles`.
* Si dudas en una pregunta, ve a [Instalador](DotDocs/Instalador.md).
* Al terminar, cierra sesión y elige **Hyprland**.
* `SUPER+I` muestra los atajos; `SUPER+L` elige monitor; `SUPER+G` el idioma.

Más detalle: [Dependencias](DotDocs/Dependencias.md) · [OozeShell](DotDocs/OozeShell.md) · [Temas y Waybar](DotDocs/Temas-y-Waybar.md) · [Componentes opcionales](DotDocs/Componentes-opcionales.md).

---

## Actualizar

```bash
cd ~/dotfiles
./update-oozedots.sh
```

`./update-oozedots.sh` abre un menú; `./update-oozedots.sh --check` solo informa si hay novedades. Opciones y actualización manual: [Actualización avanzada](DotDocs/Actualizacion-avanzada.md).

---

## Desinstalar

```bash
cd ~/dotfiles
./uninstall-oozedots.sh
```

Quita solo los enlaces simbólicos que apunten a `~/dotfiles`; no borra el repositorio ni los respaldos `*.bak-<fecha>`. Opciones: `--dry-run` muestra el plan sin cambiar nada, `--restore` recupera el respaldo más reciente de cada enlace, `--oozewalls` elimina también OozeWalls y `-y` no pregunta.

---

## OozeLogin

Greeter para greetd hecho con Quickshell, con ventana de configuración propia y conexión opcional con OozeShell. Funciona en NixOS y en Arch Linux desde el mismo repositorio.

Si lo quieres probar en ArchLinux revisa la instalacion desde: [OozeLogin](https://github.com/oozeux/oozelogin).

Para NixOS la instalacion ya esta dentro de los dotfiles de NixOS en [Nix-Home](https://github.com/oozeux/nix-home) de igual manera se puede instalar con flakes, ver la instalacion en [OozeLogin](https://github.com/oozeux/oozelogin).

---

## Problemas frecuentes

Primer paso: ejecutar el programa desde una terminal y leer el error.

| Problema | Solución |
| --- | --- |
| `No se encontró .../OozeShell.zip` | Pon `OozeShell.zip` en `~/dotfiles` y reejecuta. |
| Se niega a ejecutarse | Úsalo como usuario normal, sin `sudo`. |
| `Permission denied` | `chmod +x install-oozedots.sh` |
| No aparece nada tras iniciar sesión | `quickshell -c OozeShell` en una terminal y lee los errores. |
| Barra o fondo no se ven | `SUPER+L` o `oozeshell monitor set auto`. |
| Iconos o emoji como cuadros | Instala JetBrainsMono Nerd Font, Symbols Nerd Font Mono y `noto-fonts-emoji`. |
| No se listan fondos | `mkdir -p ~/Pictures/Wallpapers` y pon imágenes. |
| Hyprland ignora cambios de apariencia | `hyprctl reload` |

Lista completa: [Problemas](DotDocs/Problemas.md).

---

## Documentación

| Archivo | Contenido |
| --- | --- |
| [Primeros pasos](DotDocs/Primeros-pasos.md) | Glosario, sistemas compatibles, qué revisar. |
| [Instalador](DotDocs/Instalador.md) | Qué hace, preguntas y enlaces. |
| [Dependencias](DotDocs/Dependencias.md) | Paquetes por grupo. |
| [OozeShell](DotDocs/OozeShell.md) | Funciones, atajos e IPC. |
| [Temas y Waybar](DotDocs/Temas-y-Waybar.md) | Matugen, fondos y Waybar. |
| [Componentes opcionales](DotDocs/Componentes-opcionales.md) | Núcleo nativo, OozeWalls, Suwayomi, `git-update`. |
| [Actualización avanzada](DotDocs/Actualizacion-avanzada.md) | Opciones y método manual. |
| [Interfaz](DotDocs/Interfaz.md) | Aspecto de los scripts, TTY y `OOZE_UI`. |
| [Problemas](DotDocs/Problemas.md) | Soluciones completas. |
| [Estructura](DotDocs/Estructura.md) | Árbol del repositorio. |

---

## Licencia

Archivos de configuración personales. Úsalos, modifícalos y adáptalos como quieras.

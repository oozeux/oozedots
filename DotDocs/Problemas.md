# Problemas frecuentes

Primer paso casi siempre: ejecutar el programa desde una terminal y leer el error.

## Instalador

| Problema | Solución |
| --- | --- |
| `No se encontró .../OozeShell.zip` | Pon `OozeShell.zip` en `~/dotfiles` y reejecuta. |
| No aparece la pregunta de OozeWalls | Falta `OozeWalls.zip` en `~/dotfiles`. |
| `No se encontró la carpeta de los dotfiles` | El repositorio debe estar en `~/dotfiles`. Si ejecutas el script desde otra carpeta, acepta que cree el acceso directo `~/dotfiles`. |
| `No hay conexión a internet` | Conéctate a Wi-Fi o cable y vuelve a ejecutar; sin red fallará al descargar los programas. |
| Cuadros vacíos, símbolos raros o letras con basura en un TTY | Ejecuta con `OOZE_UI=vt` (o `OOZE_UI=ascii`). Si los acentos salen mal, activa el modo UTF-8 de la consola con `unicode_start`. Detalles en [Interfaz](Interfaz.md). |
| Quiero la salida sin colores ni menús (registro, SSH lento) | `OOZE_UI=plain` o `NO_COLOR=1`. |
| `Falta lib/ui.sh` | Los scripts necesitan la carpeta `lib/` junto a ellos. Vuelve a descargar los dotfiles (`git pull`). |
| `Poco espacio libre` | Libera espacio en tu carpeta personal; se recomiendan al menos 6 GB. |
| `Tu sistema no está soportado` | Solo Arch, CachyOS y NixOS están probados. Puedes continuar solo con los enlaces y usar `NixOSInstallation.md` para instalar las dependencias a mano. |
| `Falta 'sudo'` | Como administrador: `pacman -S sudo`, añade tu usuario al grupo `wheel` y reejecuta. |
| La contraseña no muestra nada al escribirla | Es normal en la terminal: escríbela y pulsa Enter. |
| Terminó con «CASI LISTO» | Mira el informe `~/.local/share/oozeshell/install-report-<fecha>.txt`. Reejecutar el instalador es seguro: omite lo ya instalado. |
| Se niega a ejecutarse | Úsalo como usuario normal, sin `sudo`. |
| `Permission denied` | `chmod +x install-oozedots.sh` |
| Pregunta por un archivo existente | Sí respalda y enlaza; No conserva el tuyo. |
| Las flechas no mueven el menú | Usa el número de la opción o `S`/`N`; algunas terminales envían otra secuencia para las flechas. |
| Los botones o los marcos se ven torcidos | Tu terminal no usa UTF-8: genera una locale UTF-8 y vuelve a abrir la terminal. |
| Paquetes de Arch sin instalar | Se listan al final. Busca con `pacman -Ss` o `paru -Ss`; `matugen`, `mpvpaper`, `awww` y fuentes pueden requerir AUR. |
| Aviso de `hyprland` anterior a 0.55 | Actualiza Hyprland. |
| OozeWalls no compila | `bash ~/.local/share/oozewalls/src/install.sh` y verifica `cargo --version`. |
| No se encuentra `nix-rofi` o `git-update` | Revisa que `~/.local/bin` esté en `$PATH`. `git-update` nunca se enlaza solo. |

## OozeShell

| Problema | Solución |
| --- | --- |
| No aparece nada tras iniciar sesión | Ejecuta `quickshell -c OozeShell` en una terminal y lee los errores. |
| No arranca | `which quickshell`; luego `bash Tools/check.sh` desde la carpeta de OozeShell. |
| Barra o fondo no se ven | El monitor por defecto es `DP-3`. `SUPER+L` o `oozeshell monitor set auto`; lista con `hyprctl monitors`. |
| Iconos como cuadrados vacíos | Instala JetBrainsMono Nerd Font y Symbols Nerd Font Mono. |
| Emoji como cajas | Instala `noto-fonts-emoji`. |
| Apps sin icono en Arch/CachyOS | Instala `papirus-icon-theme` y `adwaita-icon-theme`; reejecuta el instalador (configura gtk y qt6ct) y reinicia con `bash ~/.config/quickshell/OozeShell/Tools/ooze-launch.sh`. Comprueba con `python3 ~/.config/quickshell/OozeShell/Tools/icon-lookup.py --theme`. |
| OozeLogin no aparece al reiniciar | `systemctl is-enabled greetd` y `readlink /etc/systemd/system/display-manager.service`; si no apunta a greetd: `sudo systemctl enable --force greetd.service`. |
| `play-fortnite` no existe | Solo CachyOS y tras aceptar la pregunta de EAC; abre una terminal zsh nueva. Primero configura la distro con `cachyeac`. |
| La búsqueda de paquetes no hace nada | NixOS: `which nix-search`. Arch: verifica `pacman` y `paru`/`yay`. |
| No se listan fondos | `mkdir -p ~/Pictures/Wallpapers` o cambia la carpeta en **Ajustes → Wallpapers**. |
| La grabación no funciona | Verifica `wf-recorder`; errores en `~/.cache/oozeshell/rec.log`. |
| Capturas o grabaciones en la carpeta personal | `xdg-user-dirs-update` o define las carpetas en **Configuración avanzada → Capturas y grabación**. |
| Hyprland ignora cambios de apariencia | `hyprctl reload`. |
| Falla la compilación nativa (`CMakeCache.txt ... different`) | `rm -rf ~/dotfiles/.config/quickshell/OozeShell/native/AnimationController/build` y recompila. |
| Qt rechaza el núcleo nativo (NixOS) | El Qt de `native/shell.nix` debe coincidir con el de `quickshell`. |
| El tema de Vesktop no aparece | El enlace debe apuntar a `~/.config/vesktop/themes`; reejecuta el instalador. |

## Waybar y Matugen

| Problema | Solución |
| --- | --- |
| Opción Waybar desactivada | Instala `waybar`. |
| Los colores no cambian | Lee `$XDG_RUNTIME_DIR/waybar-ctl/reload.log`: «SIGUSR2 sent» = señal enviada; «no pidfile» = OozeShell no inició esa Waybar. Verifica que `matugen/scripts/reload-waybar.sh` sea ejecutable. |
| Queda una Waybar al volver a la barra de OozeShell | `pkill -x waybar` y vuelve a cambiar. Solo debe iniciarse con `waybar-launcher.sh`. |
| Un tema estático se sobrescribe | Desactiva `[templates.waybar]` en `~/.config/matugen/config.toml`. |
| Icono de notificaciones vacío | `waybar/scripts/notify-state.sh` necesita OozeShell en ejecución. |

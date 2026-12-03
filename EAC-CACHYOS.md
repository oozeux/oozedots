# Easy Anti-Cheat en CachyOS (Limine)

Guía oficial: <https://wiki.cachyos.org/configuration/easy_anti_cheat/>. Esta página resume el proceso y explica `cachyeac.sh` y `play-fortnite`.

## Antes de empezar

- CachyOS en modo UEFI con Limine, TPM 2.0 e IOMMU activados en el firmware.
- Sistema actualizado (`cachyos-settings` 1.4.4 o más).
- La clave de recuperación de BitLocker o la passphrase de LUKS, si usas TPM: cambiar las claves de Secure Boot cambia lo que mide el TPM.
- No sirve en Steam Deck. Los módulos DKMS no cargan en la entrada EAC.

## Pasos

| Paso | Qué hace | Reinicio |
| --- | --- | --- |
| 1 | Revisa UEFI, TPM, IOMMU y versión; ofrece `pacman -Syu`. | No |
| 2 | Pone el firmware en Setup Mode (se salta si ya usas Secure Boot con `sbctl`). | Al firmware |
| 3 | Ejecuta `sudo eac-setup`: enrola claves, instala `linux-cachyos-eac` y crea la entrada EAC. | No |
| 4 | Activas Secure Boot en el firmware (se salta si ya está activo). | Al firmware |
| 5 | `sudo eac-setup boot`: arranca la entrada EAC una sola vez. | A EAC |
| 6 | `sudo eac-status`: todo debe decir `[ OK ]`. | No |

## Uso

```bash
bash ~/dotfiles/cachyeac.sh        # continúa donde quedó
bash ~/dotfiles/cachyeac.sh -p2    # empieza en el paso 2
cachyeac --status                  # estado del sistema y paso guardado
cachyeac --dry-run -p1             # simula sin cambiar nada
```

El paso se guarda en `~/.local/state/cachyeac/step` antes de cada reinicio. Al volver, ejecuta el script otra vez. Los reinicios siempre se preguntan, incluso con `-y`. En fish usa `bash cachyeac.sh`.

## Jugar

```zsh
play-fortnite
```

- Arranque normal: ofrece reiniciar a la entrada EAC. Tras el reinicio, vuelve a ejecutarlo.
- Entrada EAC activa: abre el launcher. Para elegir otro: `export FORTNITE_LAUNCHER=heroic`.
- `play-fortnite --status` ejecuta `eac-status`.

El comando solo existe en CachyOS. El instalador enlaza `cachyos-eac.zsh` en `~/.config/zsh/` si respondes que sí a la pregunta de Easy Anti-Cheat, y el `.zshrc` común lo carga si existe. En otros sistemas no hay nada que cargar.

## Qué vigilar o conviene cambiar

| Dónde | Estado | Por qué |
| --- | --- | --- |
| `in_eac_boot` (`cachyeac.sh`) y `_eac_booted` (`cachyos-eac.zsh`) | Vigilar | Detectan EAC por `lockdown=integrity` y `module.sig_enforce=1` en `/proc/cmdline`. Es la misma comprobación en dos sitios: si CachyOS cambia esas opciones, cambia ambos. |
| `sbctl_keys_ready` | Vigilar | Busca el texto `sbctl is installed` en `sbctl status`. Si cambia, el script pedirá Setup Mode aunque ya uses `sbctl`. |
| `MIN_SETTINGS` | Vigilar | Copia el mínimo de la guía (1.4.4). Súbelo si la guía lo sube. |
| `_fortnite_launcher` | Conviene cambiar | Los nombres de comando (`heroic`, `epic-games-launcher-preview`, `epicgameslauncher`) son una suposición. Comprueba cuál usas y fíjalo con `FORTNITE_LAUNCHER`. |
| Reinicios | Vigilar | `reboot_firmware` y el paso 5 solo se ejecutan tras confirmar. No les pongas un valor automático. |
| `eac_opted_in` (`update-oozedots.sh`) | Vigilar | El actualizador solo repara los enlaces de EAC si ya existe alguno de los dos. Quien nunca aceptó la pregunta no recibe nada. |
| `is_cachyos` | Vigilar | Está copiada en el instalador y en el actualizador; si cambias una, cambia la otra. |

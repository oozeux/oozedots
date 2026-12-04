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
 ~/dotfiles/cachyeac.sh        # continúa donde quedó
 ~/dotfiles/cachyeac.sh -p2    # empieza en el paso 2
cachyeac --status                  # estado del sistema y paso guardado
cachyeac --dry-run -p1             # simula sin cambiar nada
```

El paso se guarda en `~/.local/state/cachyeac/step` antes de cada reinicio. Al volver, ejecuta el script otra vez. Los reinicios siempre se preguntan, incluso con `-y`. En fish usa `bash cachyeac.sh`.

## Después de configurar

`cachyeac` deja la distro configurada (kernel `linux-cachyos-eac`, claves y Secure Boot). A partir de ahí no vuelves a usarlo: `play-fortnite` es el comando de cada día y activa el modo compatible con EAC.

## Jugar

```zsh
play-fortnite
```

- Distro sin configurar: te manda a ejecutar `cachyeac` primero.
- Arranque normal: ofrece reiniciar a la entrada EAC. Tras el reinicio, vuelve a ejecutarlo.
- `play-fortnite --boot` solo activa el modo EAC, sin abrir el launcher.
- Entrada EAC activa: abre el launcher. Para elegir otro: `export FORTNITE_LAUNCHER=heroic`.
- `play-fortnite --status` ejecuta `eac-status`.

El comando solo existe en CachyOS. El instalador enlaza `cachyos-eac.zsh` en `~/.config/zsh/` si respondes que sí a la pregunta de Easy Anti-Cheat, y el `.zshrc` común lo carga si existe. En otros sistemas no hay nada que cargar.


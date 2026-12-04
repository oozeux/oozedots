#!/usr/bin/env bash

set -euo pipefail

# ── Variables ──
STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/cachyeac"
STATE_FILE="$STATE_DIR/step"
WIKI_URL="https://wiki.cachyos.org/configuration/easy_anti_cheat/"
SB_WIKI_URL="https://wiki.cachyos.org/configuration/secure_boot_setup#enabling-setup-mode-in-uefi"
EFI_GUID="8be4df61-93ca-11d2-aa0d-00e098032b8c"
MIN_SETTINGS="1.4.4"
LAST_STEP=6
DONE_STEP=7
ASSUME_YES=false
DRY_RUN=false
START=""
NEXT=""
BOOTMGR="desconocido"

STEP_NAMES=(
  ""
  "Revisión previa y actualización del sistema"
  "Poner el firmware en Setup Mode"
  "Ejecutar eac-setup"
  "Activar Secure Boot en el firmware"
  "Arrancar la entrada EAC"
  "Verificar con eac-status"
)

# ── Interfaz ──
if [ -t 1 ] && [ -z "${NO_COLOR:-}" ]; then
  C_RESET=$'\033[0m' C_BOLD=$'\033[1m' C_DIM=$'\033[2m'
  C_RED=$'\033[31m' C_GREEN=$'\033[32m' C_YELLOW=$'\033[33m' C_CYAN=$'\033[36m'
else
  C_RESET="" C_BOLD="" C_DIM="" C_RED="" C_GREEN="" C_YELLOW="" C_CYAN=""
fi

title() { printf '\n%s%s▶ PASO %s de %s · %s%s\n' "$C_BOLD" "$C_CYAN" "$1" "$LAST_STEP" "${STEP_NAMES[$1]}" "$C_RESET"; }
ok() { printf '  %s✓%s %s\n' "$C_GREEN" "$C_RESET" "$1"; }
warn() { printf '  %s!%s %s\n' "$C_YELLOW" "$C_RESET" "$1"; }
err() { printf '  %s✗%s %s\n' "$C_RED" "$C_RESET" "$1" >&2; }
info() { printf '  %si%s %s%s%s\n' "$C_CYAN" "$C_RESET" "$C_DIM" "$1" "$C_RESET"; }
more() { printf '      %s\n' "$1"; }
die() { err "$1"; exit 1; }

# ── Utilidades ──
usage() {
  cat <<EOF
Uso: ${0##*/} [opciones]

  (sin opciones)    continúa desde el paso guardado
  -p N, -pN         empieza en el paso N (1-$LAST_STEP)
  --status          muestra el estado del sistema y el paso guardado
  --list            lista los pasos
  --reset           olvida el paso guardado
  -y, --yes         responde que sí a las preguntas (los reinicios siempre se preguntan)
  -n, --dry-run     muestra lo que haría sin cambiar nada
  -h, --help        muestra esta ayuda

Guía oficial: $WIKI_URL
EOF
}

list_steps() {
  local i
  for ((i = 1; i <= LAST_STEP; i++)); do
    printf '  %s) %s\n' "$i" "${STEP_NAMES[$i]}"
  done
}

run() {
  if $DRY_RUN; then
    printf '  %s[prueba]%s %s\n' "$C_YELLOW" "$C_RESET" "$*"
  else
    "$@"
  fi
}

state_get() {
  if [ -f "$STATE_FILE" ]; then cat "$STATE_FILE"; else echo 1; fi
}

save_next() {
  if $DRY_RUN; then return 0; fi
  mkdir -p "$STATE_DIR"
  echo "$NEXT" > "$STATE_FILE"
}

ask_yes_no() {
  local title="$1" def="$2" reply hint
  if $ASSUME_YES; then
    printf '\n  %s?%s %s %s› automático: %s%s\n' "$C_CYAN" "$C_RESET" "$title" "$C_YELLOW" "$([ "$def" = y ] && echo Sí || echo No)" "$C_RESET"
    [ "$def" = "y" ]
    return
  fi
  if [ ! -t 0 ]; then return 1; fi
  if [ "$def" = "y" ]; then hint="S/n"; else hint="s/N"; fi
  printf '\n  %s?%s %s%s%s\n' "$C_CYAN" "$C_RESET" "$C_BOLD" "$title" "$C_RESET"
  while true; do
    read -r -p "    › [$hint] " reply || return 1
    case "${reply,,}" in
      "") [ "$def" = "y" ]; return ;;
      s|si|sí|y|yes) return 0 ;;
      n|no) return 1 ;;
    esac
  done
}

ask_reboot() {
  local reply
  if [ ! -t 0 ]; then return 1; fi
  printf '\n  %s?%s %s%s%s\n' "$C_CYAN" "$C_RESET" "$C_BOLD" "$1" "$C_RESET"
  while true; do
    read -r -p "    › [s/N] " reply || return 1
    case "${reply,,}" in
      s|si|sí|y|yes) return 0 ;;
      ""|n|no) return 1 ;;
    esac
  done
}

efi_byte() {
  local f="/sys/firmware/efi/efivars/$1-$EFI_GUID"
  if [ -r "$f" ]; then
    od -An -t u1 -j4 -N1 "$f" | tr -d ' '
  else
    echo "?"
  fi
}

secure_boot() { efi_byte SecureBoot; }
setup_mode() { efi_byte SetupMode; }

yn_state() {
  case "$1" in
    1) echo "activado" ;;
    0) echo "desactivado" ;;
    *) echo "desconocido" ;;
  esac
}

in_eac_boot() {
  local cmd
  cmd="$(cat /proc/cmdline)"
  case "$cmd" in
    *lockdown=integrity*module.sig_enforce=1* | *module.sig_enforce=1*lockdown=integrity*) return 0 ;;
  esac
  return 1
}

sbctl_keys_ready() {
  command -v sbctl >/dev/null 2>&1 || return 1
  [ "$(secure_boot)" = "1" ] && [ "$(setup_mode)" = "0" ] || return 1
  sudo sbctl status 2>/dev/null | grep -q "sbctl is installed"
}

detect_bootmgr() {
  if [ -f /etc/default/limine ] || [ -d /boot/limine ] || pacman -Qq limine >/dev/null 2>&1; then
    BOOTMGR="limine"
  elif command -v bootctl >/dev/null 2>&1 && bootctl is-installed >/dev/null 2>&1; then
    BOOTMGR="systemd-boot"
  elif pacman -Qq refind >/dev/null 2>&1; then
    BOOTMGR="refind"
  elif pacman -Qq grub >/dev/null 2>&1; then
    BOOTMGR="grub"
  fi
}

require_cachyos() {
  local id=""
  if [ -r /etc/os-release ]; then
    id="$(. /etc/os-release && echo "${ID:-}")"
  fi
  [ "$id" = "cachyos" ] || die "Este asistente es solo para CachyOS (se detectó: ${id:-desconocido})."
}

reboot_firmware() {
  if ! ask_reboot "¿Reiniciar ahora al firmware (UEFI)?"; then
    info "Cuando quieras:  systemctl reboot --firmware-setup"
    info "Al volver, ejecuta:  ${0##*/}   (continúa en el paso $NEXT)"
    return 10
  fi
  run systemctl reboot --firmware-setup
  return 10
}

# ── Paso 1: revisión previa ──
step_1() {
  local ver

  [ -d /sys/firmware/efi ] || die "El sistema no arrancó en modo UEFI; EAC lo exige."
  ok "Arranque en modo UEFI"

  detect_bootmgr
  ok "Gestor de arranque detectado: $BOOTMGR"
  if [ "$BOOTMGR" != "limine" ]; then
    warn "Esta guía está pensada para Limine; eac-setup también soporta systemd-boot, rEFInd y GRUB (experimental)."
  fi

  if [ -e /dev/tpmrm0 ] || [ -e /dev/tpm0 ]; then
    ok "TPM detectado"
  else
    warn "No se ve ningún TPM. Actívalo en el firmware (AMD fTPM / Intel PTT) o EAC no arrancará."
  fi

  if [ -d /sys/kernel/iommu_groups ] && [ -n "$(ls -A /sys/kernel/iommu_groups 2>/dev/null)" ]; then
    ok "IOMMU activo"
  else
    warn "IOMMU no activo. Actívalo en el firmware (AMD-Vi / IOMMU, o VT-d en Intel)."
  fi

  info "Secure Boot: $(yn_state "$(secure_boot)")  ·  Setup Mode: $(yn_state "$(setup_mode)")"

  warn "Cambiar las claves de Secure Boot cambia lo que mide el TPM."
  more "Si tienes BitLocker (Windows) o LUKS atado al TPM, pedirán su clave de recuperación."
  if ! ask_yes_no "¿Tienes a mano esas claves (o no aplican)?" y; then
    info "Reúnelas y vuelve a ejecutar:  ${0##*/} -p1"
    return 10
  fi

  if ask_yes_no "¿Actualizar el sistema ahora (sudo pacman -Syu)?" y; then
    run sudo pacman -Syu
  else
    warn "Sin actualizar, eac-setup puede faltar o ser una versión vieja."
  fi

  if $DRY_RUN; then
    info "Prueba: se omite la comprobación de cachyos-settings."
  else
    ver="$(pacman -Q cachyos-settings 2>/dev/null | awk '{print $2}' || true)"
    ver="${ver#*:}"
    ver="${ver%%-*}"
    [ -n "$ver" ] || die "cachyos-settings no está instalado."
    if [ "$(vercmp "$ver" "$MIN_SETTINGS")" -lt 0 ]; then
      die "cachyos-settings $ver es anterior a $MIN_SETTINGS. Ejecuta: sudo pacman -Syu"
    fi
    command -v eac-setup >/dev/null 2>&1 || die "Falta eac-setup. Ejecuta: sudo pacman -Syu"
    ok "cachyos-settings $ver (eac-setup disponible)"
  fi

  NEXT=2
  save_next
}

# ── Paso 2: Setup Mode ──
step_2() {
  if [ "$(setup_mode)" = "1" ]; then
    ok "El firmware ya está en Setup Mode"
    NEXT=3
    save_next
    return 0
  fi

  if sbctl_keys_ready; then
    ok "Ya usas Secure Boot con claves de sbctl: no hace falta Setup Mode"
    info "eac-setup añadirá el certificado CachyOS EAC CA sin tocar tus claves."
    NEXT=3
    save_next
    return 0
  fi

  warn "El firmware no está en Setup Mode."
  more "En el firmware (UEFI) busca Secure Boot -> Key Management y elige"
  more "«Delete/Clear all Secure Boot keys» (no «Restore factory keys»)."
  more "Deja Secure Boot DESACTIVADO. Guía: $SB_WIKI_URL"
  more "ASUS/Gigabyte: ver la nota de estas placas en la guía de EAC."

  NEXT=3
  save_next
  reboot_firmware
}

# ── Paso 3: eac-setup ──
step_3() {
  if [ "$(setup_mode)" != "1" ] && ! sbctl_keys_ready; then
    warn "El firmware no está en Setup Mode y no hay claves de sbctl activas."
    if ask_yes_no "¿Volver al paso 2?" y; then
      NEXT=2
      save_next
      return 0
    fi
    die "eac-setup se detendría aquí. Pon el firmware en Setup Mode y repite el paso 3."
  fi

  info "eac-setup pregunta antes de enrolar claves y pacman antes de instalar paquetes."
  if $DRY_RUN; then
    run sudo eac-setup
  elif ! sudo eac-setup; then
    err "eac-setup falló. Corrige lo que indica y repite:  ${0##*/} -p3"
    more "Es seguro volver a ejecutarlo: revisa lo que ya está hecho."
    return 1
  fi
  ok "eac-setup terminó"

  if [ "$(secure_boot)" = "1" ]; then
    ok "Secure Boot ya está activado"
    NEXT=5
  else
    NEXT=4
  fi
  save_next
}

# ── Paso 4: activar Secure Boot ──
step_4() {
  if [ "$(secure_boot)" = "1" ]; then
    ok "Secure Boot ya está activado"
    NEXT=5
    save_next
    return 0
  fi

  warn "Activa Secure Boot en el firmware."
  more "Si tu placa no tiene el interruptor, mira las notas de ASUS en la guía de Secure Boot."
  more "Limine sigue siendo tu gestor por defecto: el arranque normal no cambia."

  NEXT=5
  save_next
  reboot_firmware
}

# ── Paso 5: arrancar EAC ──
step_5() {
  if in_eac_boot; then
    ok "Ya estás en la entrada EAC"
    NEXT=6
    save_next
    return 0
  fi

  if [ "$(secure_boot)" != "1" ]; then
    warn "Secure Boot sigue desactivado; EAC no pasaría."
    if ask_yes_no "¿Volver al paso 4?" y; then
      NEXT=4
      save_next
      return 0
    fi
    return 10
  fi

  warn "No arranques «linux-cachyos-eac» desde el menú de Limine: no pasa las comprobaciones."
  more "Se usa 'sudo eac-setup boot', que arranca la entrada EAC una sola vez."
  more "El reinicio posterior a tu partida vuelve a Limine."

  NEXT=6
  save_next
  if ! ask_reboot "¿Reiniciar ahora a la entrada EAC?"; then
    info "Cuando quieras:  sudo eac-setup boot"
    info "Al volver, ejecuta:  ${0##*/}   (continúa en el paso 6)"
    return 10
  fi
  run sudo eac-setup boot
  return 10
}

# ── Paso 6: verificar ──
step_6() {
  if ! in_eac_boot; then
    warn "Este arranque no es el de EAC (faltan lockdown=integrity y module.sig_enforce=1)."
    more "Arranca con 'sudo eac-setup boot' y repite:  ${0##*/} -p6"
    NEXT=5
    save_next
    return 10
  fi

  if $DRY_RUN; then
    run sudo eac-status
  elif sudo eac-status; then
    ok "Todas las comprobaciones pasaron"
  else
    err "eac-status reportó fallos."
    more "Todos los casos y soluciones: $WIKI_URL#troubleshooting"
    more "MSI: revisa Image Execution Policy / Secure Boot Preset; no cambies Secure Boot Mode a Standard."
    return 1
  fi

  NEXT=$DONE_STEP
  save_next
  printf '\n%s%s✔ EAC listo.%s\n' "$C_BOLD" "$C_GREEN" "$C_RESET"
  info "La distro ya está configurada. Cada vez que quieras jugar:  play-fortnite"
  info "play-fortnite activa el modo compatible con EAC (reinicio) y abre el launcher."
  info "Los módulos DKMS no cargan en la entrada EAC; usa tu arranque normal para eso."
}

# ── Estado ──
show_status() {
  detect_bootmgr
  printf '%sEstado%s\n' "$C_BOLD" "$C_RESET"
  printf '  Paso guardado ........ %s\n' "$(state_get)"
  printf '  Gestor de arranque ... %s\n' "$BOOTMGR"
  printf '  Secure Boot .......... %s\n' "$(yn_state "$(secure_boot)")"
  printf '  Setup Mode ........... %s\n' "$(yn_state "$(setup_mode)")"
  printf '  Arranque EAC ......... %s\n' "$(in_eac_boot && echo sí || echo no)"
  if [ -e /dev/tpmrm0 ] || [ -e /dev/tpm0 ]; then
    printf '  TPM .................. detectado\n'
  else
    printf '  TPM .................. no detectado\n'
  fi
}

# ── Argumentos ──
while [ "$#" -gt 0 ]; do
  case "$1" in
    -p[0-9]*) START="${1#-p}" ;;
    -p|--step)
      [ "$#" -ge 2 ] || die "Falta el número de paso."
      START="$2"
      shift
      ;;
    --step=*) START="${1#--step=}" ;;
    --status) show_status; exit 0 ;;
    --list) list_steps; exit 0 ;;
    --reset) rm -f "$STATE_FILE"; ok "Paso guardado olvidado"; exit 0 ;;
    -y|--yes) ASSUME_YES=true ;;
    -n|--dry-run) DRY_RUN=true ;;
    -h|--help) usage; exit 0 ;;
    *) err "Opción desconocida: $1"; usage >&2; exit 1 ;;
  esac
  shift
done

# ── Principal ──
if [ "$(id -u)" -eq 0 ]; then
  die "Ejecútalo como usuario normal; sudo se pide solo donde hace falta."
fi
require_cachyos

if [ -n "$START" ]; then
  case "$START" in
    [1-6]) CUR="$START" ;;
    *) die "El paso debe ser un número del 1 al $LAST_STEP." ;;
  esac
else
  CUR="$(state_get)"
fi

if [ "$CUR" -ge "$DONE_STEP" ]; then
  ok "El asistente ya se completó."
  info "Para repetir un paso:  ${0##*/} -pN   (lista: ${0##*/} --list)"
  exit 0
fi

printf '%s%sEasy Anti-Cheat en CachyOS%s  %s(%s)%s\n' "$C_BOLD" "$C_CYAN" "$C_RESET" "$C_DIM" "$WIKI_URL" "$C_RESET"
if $DRY_RUN; then warn "MODO PRUEBA: no se ejecuta ni se guarda nada."; fi
if ! $DRY_RUN; then sudo -v || die "Falló la autenticación de sudo."; fi

while [ "$CUR" -le "$LAST_STEP" ]; do
  title "$CUR"
  rc=0
  "step_$CUR" || rc=$?
  case "$rc" in
    0) CUR="$NEXT" ;;
    10) exit 0 ;;
    *) exit "$rc" ;;
  esac
  if [ "$CUR" -ge "$DONE_STEP" ]; then break; fi
done

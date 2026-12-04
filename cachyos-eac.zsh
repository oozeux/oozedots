# ── Solo CachyOS ──
[[ -r /etc/os-release ]] || return 0
grep -qE '^ID=("?)cachyos\1$|^ID_LIKE=.*cachyos' /etc/os-release || return 0

# ── Estado de arranque EAC ──
_eac_booted() {
    local cmd
    cmd="$(< /proc/cmdline)"
    [[ "$cmd" == *lockdown=integrity* && "$cmd" == *module.sig_enforce=1* ]]
}

# ── Distro configurada para EAC ──
_eac_secure_boot() {
    local f
    for f in /sys/firmware/efi/efivars/SecureBoot-*(N); do
        [[ "$(od -An -t u1 -j4 -N1 "$f" 2>/dev/null | tr -d ' ')" == 1 ]] && return 0
    done
    return 1
}

_eac_configured() {
    (( $+commands[eac-setup] )) || return 1
    pacman -Qq linux-cachyos-eac >/dev/null 2>&1 || return 1
    _eac_secure_boot
}

# ── Launcher ──
_fortnite_launcher() {
    local c
    if [[ -n "${FORTNITE_LAUNCHER:-}" ]]; then
        print -r -- "$FORTNITE_LAUNCHER"
        return 0
    fi
    for c in heroic epic-games-launcher-preview epicgameslauncher; do
        if (( $+commands[$c] )); then
            print -r -- "$c"
            return 0
        fi
    done
    return 1
}

# ── play-fortnite ──
play-fortnite() {
    local launcher reply

    case "${1:-}" in
        -h|--help)
            print "Uso: play-fortnite [--boot | --status]"
            print "  Se usa cuando la distro ya está configurada con 'cachyeac'."
            print "  Sin EAC: ofrece reiniciar al modo compatible con EAC (sudo eac-setup boot)."
            print "  Con EAC: abre el launcher. Cambia el launcher con FORTNITE_LAUNCHER."
            print "  --boot    solo activa el modo EAC, sin abrir el launcher."
            print "  --status  ejecuta eac-status."
            return 0
            ;;
        --status)
            sudo eac-status
            return $?
            ;;
    esac

    if ! _eac_configured; then
        print -u2 "La distro todavía no está configurada para EAC."
        print -u2 "Ejecuta primero:  cachyeac   (guía los pasos y retoma tras cada reinicio)"
        return 1
    fi

    if _eac_booted; then
        if [[ "${1:-}" == --boot ]]; then
            print "󰊴 Ya estás en el modo compatible con EAC."
            return 0
        fi
        launcher="$(_fortnite_launcher)" || {
            print -u2 "No encontré un launcher. Define FORTNITE_LAUNCHER, por ejemplo: export FORTNITE_LAUNCHER=heroic"
            return 1
        }
        print "󰊴 Modo EAC activo. Abriendo: $launcher"
        ( setsid ${(z)launcher} >/dev/null 2>&1 & )
        return 0
    fi

    print "󰀦 Este arranque no es el de EAC; Fortnite no pasaría la verificación."
    print -n "¿Reiniciar ahora al modo compatible con EAC? [s/N] "
    read -r -k 1 -u 0 reply
    print
    if [[ "$reply" == [sSyY] ]]; then
        sudo eac-setup boot
    else
        print "Cuando quieras: play-fortnite --boot   (o: sudo eac-setup boot)"
    fi
}

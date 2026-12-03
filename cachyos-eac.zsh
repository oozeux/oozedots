# ── Solo CachyOS ──
[[ -r /etc/os-release ]] || return 0
grep -qx 'ID=cachyos' /etc/os-release || return 0

# ── Estado de arranque EAC ──
_eac_booted() {
    local cmd
    cmd="$(< /proc/cmdline)"
    [[ "$cmd" == *lockdown=integrity* && "$cmd" == *module.sig_enforce=1* ]]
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
            print "Uso: play-fortnite [--status]"
            print "  Sin EAC: ofrece reiniciar a la entrada EAC (sudo eac-setup boot)."
            print "  Con EAC: abre el launcher. Cambia el launcher con FORTNITE_LAUNCHER."
            return 0
            ;;
        --status)
            sudo eac-status
            return $?
            ;;
    esac

    if ! (( $+commands[eac-setup] )); then
        print -u2 "Falta eac-setup. Ejecuta: sudo pacman -Syu  y luego: cachyeac"
        return 1
    fi

    if _eac_booted; then
        launcher="$(_fortnite_launcher)" || {
            print -u2 "No encontré un launcher. Define FORTNITE_LAUNCHER, por ejemplo: export FORTNITE_LAUNCHER=heroic"
            return 1
        }
        print "󰊴 Entrada EAC activa. Abriendo: $launcher"
        ( setsid ${(z)launcher} >/dev/null 2>&1 & )
        return 0
    fi

    print "󰀦 Este arranque no es el de EAC; Fortnite no pasaría la verificación."
    print -n "¿Reiniciar ahora a la entrada EAC? [s/N] "
    read -r -k 1 -u 0 reply
    print
    if [[ "$reply" == [sSyY] ]]; then
        sudo eac-setup boot
    else
        print "Cuando quieras: sudo eac-setup boot   (luego vuelve a ejecutar play-fortnite)"
    fi
}

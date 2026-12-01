#!/usr/bin/env bash
set -u

pid="${1:-}"
if [ -z "$pid" ]; then
  for p in $(pgrep -f 'shell\.qml|quickshell|qs ' 2>/dev/null); do
    c=$(cat "/proc/$p/comm" 2>/dev/null) || continue
    case "$c" in *quickshell*|qs) ;; *) continue ;; esac
    cmd=$(tr '\0' ' ' <"/proc/$p/cmdline" 2>/dev/null)
    case "$cmd" in *" ipc "*|*" kill "*) continue ;; esac
    pid="$p"
    break
  done
fi

[ -n "$pid" ] && [ -d "/proc/$pid" ] || { echo "no se encontró el proceso de quickshell (uso: mem-report.sh [PID])"; exit 1; }

kb() { awk -v k="$1" '$1==k":" {print int($2/1024)}' "/proc/$pid/smaps_rollup"; }

echo "PID $pid  $(tr '\0' ' ' </proc/$pid/cmdline)"
echo
echo "== Resumen (MiB) =="
printf "%-22s %6s\n" "Rss (lo que ven top/btop)" "$(kb Rss)"
printf "%-22s %6s\n" "Pss (real, prorrateado)" "$(kb Pss)"
printf "%-22s %6s\n" "Pss_Anon (heap propio)" "$(kb Pss_Anon)"
printf "%-22s %6s\n" "Pss_File (libs/mmap)" "$(kb Pss_File)"
printf "%-22s %6s\n" "Pss_Shmem (buffers GPU)" "$(kb Pss_Shmem)"
printf "%-22s %6s\n" "Swap" "$(kb Swap)"
echo
echo "== Mapeos con más RSS (MiB) =="
awk '
  /^[0-9a-f]+-[0-9a-f]+ / { name = ($6 == "" ? "[anon]" : $6) }
  /^Rss:/ { rss[name] += $2 }
  END { for (n in rss) if (rss[n] >= 2048) printf "%8.1f  %s\n", rss[n]/1024, n }
' "/proc/$pid/smaps" | sort -rn | head -15
echo
echo "== Hilos y descriptores =="
echo "hilos: $(ls /proc/$pid/task | wc -l)   fds: $(ls /proc/$pid/fd 2>/dev/null | wc -l)"
echo
echo "== Variables de entorno relevantes =="
tr '\0' '\n' <"/proc/$pid/environ" 2>/dev/null | grep -E '^(MALLOC_|OOZESHELL_|QSG_|QT_QUICK|QML_)' || echo "(ninguna: el heap de glibc corre sin ajustar)"
echo
echo "== Capas Wayland de oozeshell =="
if command -v hyprctl >/dev/null 2>&1; then
  hyprctl layers 2>/dev/null | grep -c 'namespace: oozeshell' | sed 's/^/ventanas layer-shell: /'
  hyprctl layers 2>/dev/null | grep -o 'namespace: oozeshell[a-z-]*' | sort | uniq -c | sort -rn
else
  echo "(hyprctl no disponible)"
fi
echo
echo "== Procesos hijos (RSS MiB) =="
ps -o rss=,comm= --ppid "$pid" 2>/dev/null | awk '{printf "%6.1f  %s\n", $1/1024, $2}' | sort -rn | head -10

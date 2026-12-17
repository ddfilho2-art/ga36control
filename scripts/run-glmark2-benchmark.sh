#!/bin/sh
# Three-run, repeatable GLmark2 ES2 benchmark for the GA36-MB A33.
# Runs outside A33PM so the SDL window releases DRM/KMS before glmark2 starts.
set -u
LC_ALL=C
export LC_ALL

APPDIR="/home/player/.local/share/a33-performance-manager"
BIN="$APPDIR/glmark/bin/glmark2-es2-drm"
DATA="$APPDIR/glmark/share/glmark2"
HOME_DIR="${HOME:-/home/player}"
OUTDIR="$HOME_DIR/.local/share/a33-performance-manager/benchmarks"
LOCK="$APPDIR/.benchmark-running"
mkdir -p "$OUTDIR" 2>/dev/null || true

if ! mkdir "$LOCK" 2>/dev/null; then
    echo "Benchmark ja esta em execucao." > "$OUTDIR/benchmark-already-running.txt"
    "$APPDIR/launch.sh" >/dev/null 2>&1 &
    exit 0
fi

STAMP="$(date +%Y%m%d-%H%M%S 2>/dev/null || echo unknown-time)"
CLOCK_NOTE="relogio do sistema aparentemente valido"
case "$STAMP" in
    1970*|1969*|unknown-time)
        UPTIME="$(cut -d. -f1 /proc/uptime 2>/dev/null || echo desconhecido)"
        STAMP="clock-unset-uptime-$UPTIME"
        CLOCK_NOTE="relogio civil nao ajustado; identificador baseado no uptime"
        ;;
esac

SUMMARY="$OUTDIR/glmark2-$STAMP-summary.txt"
SCORES="$OUTDIR/glmark2-$STAMP-scores.tmp"
: > "$SCORES"
{
    echo "A33 PERFORMANCE MANAGER - GLMARK2 GLES2 BENCHMARK"
    echo "Identificador: $STAMP"
    echo "Relogio: $CLOCK_NOTE"
    echo "Metodo: tres execucoes completas e independentes"
    echo "Resolucao solicitada: 640x480"
    echo "Swap mode: immediate (DRM)"
    echo "GPU/driver esperado: Mesa Lima (identificacao real registrada pela saida do glmark2)"
    echo
    echo "=== SISTEMA ==="
    uname -a 2>&1
    echo "CPU governor: $(cat /sys/devices/system/cpu/cpufreq/policy0/scaling_governor 2>/dev/null || echo nao-disponivel)"
    echo "CPU freq kHz: $(cat /sys/devices/system/cpu/cpufreq/policy0/scaling_cur_freq 2>/dev/null || echo nao-disponivel)"
    for zone in /sys/class/thermal/thermal_zone*; do
        [ -r "$zone/temp" ] || continue
        echo "Temperatura $(cat "$zone/type" 2>/dev/null): $(cat "$zone/temp" 2>/dev/null)"
    done
    echo
    echo "=== GLMARK2 ==="
    if [ ! -x "$BIN" ]; then
        echo "ERRO: executavel glmark2-es2-drm nao encontrado: $BIN"
    elif [ ! -d "$DATA" ]; then
        echo "ERRO: dados do glmark2 nao encontrados: $DATA"
    else
        "$BIN" --version 2>&1 || true
        echo
        RUN=1
        while [ "$RUN" -le 3 ]; do
            LOG="$OUTDIR/glmark2-$STAMP-run$RUN.log"
            echo "--- EXECUCAO $RUN / 3 ---"
            echo "Log completo: $LOG"
            LD_LIBRARY_PATH="$APPDIR/glmark/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}" \
            LIBGL_DRIVERS_PATH="$APPDIR/glmark/dri" \
                "$BIN" --data-path "$DATA" --swap-mode immediate --size 640x480 > "$LOG" 2>&1
            RC=$?
            SCORE="$(awk '/Score:/ { value=$NF } END { if (value != "") print value }' "$LOG")"
            echo "Codigo de saida: $RC"
            if [ -n "$SCORE" ] && awk -v n="$SCORE" 'BEGIN { exit !(n ~ /^[0-9]+([.][0-9]+)?$/) }'; then
                echo "$SCORE" >> "$SCORES"
                echo "Pontuacao: $SCORE"
            else
                echo "Pontuacao: NAO OBTIDA"
                echo "Ultimas linhas do log:"
                tail -n 18 "$LOG" 2>/dev/null || true
            fi
            echo
            RUN=$((RUN + 1))
            [ "$RUN" -le 3 ] && sleep 3
        done
    fi
    echo "=== RESULTADO ESTATISTICO ==="
    awk '
        { values[NR]=$1; sum += $1 }
        END {
            if (NR == 3) {
                a=values[1]; b=values[2]; c=values[3]
                if (a>b) { t=a; a=b; b=t }
                if (b>c) { t=b; b=c; c=t }
                if (a>b) { t=a; a=b; b=t }
                printf "Execucoes validas: 3/3\nMedia: %.2f\nMediana: %.2f\n", sum/3, b
                printf "Menor: %.2f\nMaior: %.2f\n", a, c
            } else {
                printf "Execucoes validas: %d/3\n", NR
                if (NR > 0) printf "Media parcial: %.2f\n", sum/NR
                print "Baseline incompleta: nao comparar como resultado aprovado."
            }
        }
    ' "$SCORES"
    echo
    echo "=== TEMPERATURA APOS TESTE ==="
    for zone in /sys/class/thermal/thermal_zone*; do
        [ -r "$zone/temp" ] || continue
        echo "$(cat "$zone/type" 2>/dev/null): $(cat "$zone/temp" 2>/dev/null)"
    done
    echo
    echo "Os logs individuais estao na mesma pasta deste resumo."
    echo "O benchmark nao altera clock, governor, tensao, OPP ou Device Tree."
} > "$SUMMARY" 2>&1

rm -f "$SCORES"
printf '%s\n' "$SUMMARY" > "$APPDIR/last-benchmark.txt"
rmdir "$LOCK" 2>/dev/null || true
"$APPDIR/launch.sh" >/dev/null 2>&1 &
exit 0

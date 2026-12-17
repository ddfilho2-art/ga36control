#!/bin/sh
# Three-run GLES2 benchmark for the Mali-400/Lima render node using EGL surfaceless.
# No KMS connector or display engine is used by this off-screen backend.
set -u
LC_ALL=C
export LC_ALL

APPDIR="/home/player/.local/share/a33-performance-manager"
BIN="$APPDIR/glmark/bin/glmark2-es2-null"
DATA="$APPDIR/glmark/share/glmark2"
HOME_DIR="${HOME:-/home/player}"
OUTDIR="$HOME_DIR/.local/share/a33-performance-manager/benchmarks"
LOCK="$APPDIR/.benchmark-running"
SCORES=""
LOCK_HELD=0
mkdir -p "$OUTDIR" 2>/dev/null || true

finish() {
    if [ "$LOCK_HELD" -eq 1 ]; then
        [ -n "$SCORES" ] && rm -f "$SCORES"
        rm -f "$LOCK/pid"
        rmdir "$LOCK" 2>/dev/null || true
        "$APPDIR/launch.sh" >/dev/null 2>&1 &
    fi
}
trap finish EXIT
trap 'exit 129' HUP
trap 'exit 130' INT
trap 'exit 143' TERM

if ! mkdir "$LOCK" 2>/dev/null; then
    OWNER_PID="$(cat "$LOCK/pid" 2>/dev/null || true)"
    case "$OWNER_PID" in
        ''|*[!0-9]*) OWNER_PID="" ;;
    esac
    if [ -n "$OWNER_PID" ] && ! kill -0 "$OWNER_PID" 2>/dev/null; then
        rm -f "$LOCK/pid"
        rmdir "$LOCK" 2>/dev/null || true
    fi
    if ! mkdir "$LOCK" 2>/dev/null; then
        echo "Benchmark ja esta em execucao. Nenhuma segunda rodada foi iniciada." > "$OUTDIR/benchmark-already-running.txt"
        exit 0
    fi
fi
LOCK_HELD=1
echo "$$" > "$LOCK/pid"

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
GRAPHICS_INFO="$APPDIR/glmark/BUILD-INFO.txt"
MESA_VERSION="$(awk -F': ' '/^Mesa version:/ {print $2; exit}' "$GRAPHICS_INFO" 2>/dev/null)"
GLMARK_VERSION="$(awk -F': ' '/^glmark2 version:/ {print $2; exit}' "$GRAPHICS_INFO" 2>/dev/null)"
GLMARK_COMMIT="$(awk -F': ' '/^glmark2 upstream commit:/ {print $2; exit}' "$GRAPHICS_INFO" 2>/dev/null)"
GOODLUCKOS_COMMIT="$(awk -F': ' '/^GoodLuckOS commit:/ {print $2; exit}' "$GRAPHICS_INFO" 2>/dev/null)"
KERNEL_VERSION="$(uname -r 2>/dev/null || echo unknown)"
BASELINE_KEY="$(printf '%s-%s-%s-%s-%s' "${MESA_VERSION:-unknown}" "${GLMARK_VERSION:-unknown}" "${GLMARK_COMMIT:-unknown}" "$KERNEL_VERSION" "${GOODLUCKOS_COMMIT:-unknown}" | tr -c 'A-Za-z0-9._-' '_')"
BASELINE="$OUTDIR/glmark2-baseline-$BASELINE_KEY.txt"
: > "$SCORES"

snapshot_gpu() {
    for devfreq in /sys/class/devfreq/*; do
        [ -d "$devfreq" ] || continue
        echo "Devfreq: $devfreq"
        for item in governor cur_freq min_freq max_freq available_frequencies; do
            [ -r "$devfreq/$item" ] || continue
            echo "  $item: $(cat "$devfreq/$item" 2>/dev/null)"
        done
    done
}

renderer_is_lima() {
    grep -iE 'GL_RENDERER:.*(lima|mali-?4[0-9]{2})' "$1" >/dev/null 2>&1
}

{
    echo "A33 PERFORMANCE MANAGER - GLMARK2 GLES2 LIMA BENCHMARK"
    echo "Identificador: $STAMP"
    echo "Relogio: $CLOCK_NOTE"
    echo "Backend: EGL_MESA_platform_surfaceless + glmark2 null-glesv2"
    echo "Modo: off-screen FBO; sem conector KMS e sem swap de display"
    echo "Resolucao FBO solicitada: 640x480"
    echo "Rodadas: tres execucoes completas independentes"
    echo "Baseline por build Mesa/glmark2/kernel/GoodLuckOS: $BASELINE"
    if [ -r "$GRAPHICS_INFO" ]; then
        echo
        echo "=== STACK GRAFICO EMPACOTADO ==="
        cat "$GRAPHICS_INFO"
    fi
    echo
    echo "=== SISTEMA ANTES DO TESTE ==="
    uname -a 2>&1
    echo "CPU governor: $(cat /sys/devices/system/cpu/cpufreq/policy0/scaling_governor 2>/dev/null || echo nao-disponivel)"
    echo "CPU freq kHz: $(cat /sys/devices/system/cpu/cpufreq/policy0/scaling_cur_freq 2>/dev/null || echo nao-disponivel)"
    for zone in /sys/class/thermal/thermal_zone*; do
        [ -r "$zone/temp" ] || continue
        echo "Temperatura $(cat "$zone/type" 2>/dev/null): $(cat "$zone/temp" 2>/dev/null)"
    done
    snapshot_gpu
    echo
    echo "=== GLMARK2 ==="
    if [ ! -x "$BIN" ]; then
        echo "ERRO: executavel glmark2-es2-null nao encontrado: $BIN"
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
            EGL_PLATFORM=surfaceless \
            MESA_LOADER_DRIVER_OVERRIDE=lima \
            LD_LIBRARY_PATH="$APPDIR/glmark/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}" \
            LIBGL_DRIVERS_PATH="$APPDIR/glmark/dri" \
                "$BIN" --off-screen --data-path "$DATA" --size 640x480 > "$LOG" 2>&1
            RC=$?
            SCORE="$(awk '/glmark2 Score:/ { value=$NF } END { if (value != "") print value }' "$LOG")"
            RENDERER="$(sed -n 's/.*GL_RENDERER:[[:space:]]*//p' "$LOG" | head -n 1)"
            echo "Codigo de saida: $RC"
            echo "GL_RENDERER: ${RENDERER:-nao identificado}"
            if [ "$RC" -eq 0 ] && [ -n "$SCORE" ] && renderer_is_lima "$LOG" &&
               awk -v n="$SCORE" 'BEGIN { exit !(n ~ /^[0-9]+([.][0-9]+)?$/) }'; then
                echo "$SCORE" >> "$SCORES"
                echo "Pontuacao Lima validada: $SCORE"
            else
                echo "Pontuacao: REJEITADA (erro, nota ausente ou renderer diferente de Lima/Mali-4xx)"
                tail -n 24 "$LOG" 2>/dev/null || true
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
                print "Baseline incompleta: renderer Lima/Mali e tres notas validas sao obrigatorios."
            }
        }
    ' "$SCORES"
    echo
    echo "=== SISTEMA APOS O TESTE ==="
    for zone in /sys/class/thermal/thermal_zone*; do
        [ -r "$zone/temp" ] || continue
        echo "Temperatura $(cat "$zone/type" 2>/dev/null): $(cat "$zone/temp" 2>/dev/null)"
    done
    snapshot_gpu
    echo
    echo "O benchmark e off-screen e nao usa o controlador de display. Nenhuma frequencia, governor, tensao, OPP ou Device Tree foi alterada."
} > "$SUMMARY" 2>&1

if [ "$(wc -l < "$SCORES" 2>/dev/null || echo 0)" -eq 3 ]; then
    CURRENT_AVG="$(awk '{sum += $1} END {if (NR == 3) printf "%.2f", sum/3}' "$SCORES")"
    if [ ! -s "$BASELINE" ]; then
        cp "$SUMMARY" "$BASELINE"
        {
            echo
            echo "=== BASELINE ==="
            echo "Primeira execucao completa validada para esta combinacao de software; baseline: $BASELINE"
        } >> "$SUMMARY"
    else
        BASE_AVG="$(awk -F': ' '/^Media:/ {print $2; exit}' "$BASELINE")"
        if [ -n "$BASE_AVG" ] && awk -v a="$BASE_AVG" 'BEGIN {exit !(a+0 > 0)}'; then
            awk -v current="$CURRENT_AVG" -v base="$BASE_AVG" 'BEGIN {
                delta=((current-base)/base)*100
                printf "\n=== COMPARACAO COM BASELINE ===\nBaseline: %.2f\nAtual: %.2f\nVariacao: %+.2f%%\n", base, current, delta
            }' >> "$SUMMARY"
        else
            echo "Comparacao com baseline indisponivel: formato anterior nao reconhecido." >> "$SUMMARY"
        fi
    fi
else
    echo "Baseline nao criada/atualizada: sao necessarias 3/3 execucoes validas com renderer Lima/Mali." >> "$SUMMARY"
fi

printf '%s\n' "$SUMMARY" > "$APPDIR/last-benchmark.txt"
exit 0

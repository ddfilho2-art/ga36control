#!/bin/sh
# One-pass Lima GP/PP shader diagnostic on the EGL surfaceless backend.
set -u
LC_ALL=C
export LC_ALL

APPDIR="/home/player/.local/share/a33-performance-manager"
BIN="$APPDIR/glmark/bin/glmark2-es2-null"
DATA="$APPDIR/glmark/share/glmark2"
HOME_DIR="${HOME:-/home/player}"
OUTDIR="$HOME_DIR/.local/share/a33-performance-manager/shader-diagnostics"
LOCK="$APPDIR/.shader-diagnostic-running"
LOCK_HELD=0
mkdir -p "$OUTDIR" 2>/dev/null || true

finish() {
    if [ "$LOCK_HELD" -eq 1 ]; then
        rmdir "$LOCK" 2>/dev/null || true
        "$APPDIR/launch.sh" >/dev/null 2>&1 &
    fi
}
trap finish EXIT
trap 'exit 129' HUP
trap 'exit 130' INT
trap 'exit 143' TERM

if ! mkdir "$LOCK" 2>/dev/null; then
    echo "Diagnostico de shaders ja esta em execucao." > "$OUTDIR/already-running.txt"
    exit 0
fi
LOCK_HELD=1

STAMP="$(date +%Y%m%d-%H%M%S 2>/dev/null || echo unknown-time)"
case "$STAMP" in
    1970*|1969*|unknown-time)
        STAMP="clock-unset-uptime-$(cut -d. -f1 /proc/uptime 2>/dev/null || echo unknown)"
        ;;
esac
LOG="$OUTDIR/lima-shader-diagnostic-$STAMP.log"
{
    echo "A33 PERFORMANCE MANAGER - LIMA SHADER DIAGNOSTIC"
    echo "Identificador: $STAMP"
    echo "Backend: EGL_MESA_platform_surfaceless + glmark2 null-glesv2"
    echo "Flags: LIMA_DEBUG=gp,pp,shaderdb"
    echo "Aviso: flags de depuracao aumentam log e tempo; esta execucao nao e benchmark."
    echo "LIMA_PPIR_FORCE_SPILLING nao foi habilitado."
    echo
    uname -a 2>&1
    echo
    if [ ! -x "$BIN" ]; then
        echo "ERRO: glmark2-es2-null ausente: $BIN"
    elif [ ! -d "$DATA" ]; then
        echo "ERRO: dados do glmark2 ausentes: $DATA"
    else
        "$BIN" --version 2>&1 || true
        EGL_PLATFORM=surfaceless \
        MESA_LOADER_DRIVER_OVERRIDE=lima \
        LIMA_DEBUG="gp,pp,shaderdb" \
        LD_LIBRARY_PATH="$APPDIR/glmark/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}" \
        LIBGL_DRIVERS_PATH="$APPDIR/glmark/dri" \
            "$BIN" --off-screen --data-path "$DATA" --size 640x480
        echo "Codigo de saida: $?"
        grep -iE 'GL_VENDOR|GL_RENDERER|GL_VERSION|error|warning' "$LOG" | tail -n 80 || true
    fi
} > "$LOG" 2>&1

printf '%s\n' "$LOG" > "$APPDIR/last-shader-diagnostic.txt"
exit 0

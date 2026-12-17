#!/bin/sh
# Read-only diagnostic collector for the Allwinner A33 / GA36-MB.
# It does not write sysfs, change CPUFreq, alter voltage, or touch boot files.
set -u

STAMP="$(date +%Y%m%d-%H%M%S 2>/dev/null || echo unknown-time)"
CLOCK_NOTE="relogio do sistema aparentemente valido"
case "$STAMP" in
    1970*|1969*|unknown-time)
        UPTIME="$(cut -d. -f1 /proc/uptime 2>/dev/null || echo desconhecido)"
        STAMP="clock-unset-uptime-${UPTIME}"
        CLOCK_NOTE="RELOGIO DO SISTEMA NAO AJUSTADO; identificador baseado no uptime, nao em data civil"
        ;;
esac
OUT="${1:-a33-oc-report-${STAMP}.txt}"

{
    echo "A33 PERFORMANCE MANAGER - READ-ONLY DIAGNOSTIC"
    echo "Generated: $STAMP"
    echo "Clock status: $CLOCK_NOTE"
    echo
    echo "=== KERNEL / ARCHITECTURE ==="
    uname -a 2>&1
    echo
    echo "=== CPUINFO ==="
    cat /proc/cpuinfo 2>&1
    echo
    echo "=== CPUFREQ POLICIES ==="
    for policy in /sys/devices/system/cpu/cpufreq/policy*; do
        [ -d "$policy" ] || continue
        echo "-- $policy"
        for item in scaling_driver affected_cpus related_cpus scaling_governor scaling_available_governors scaling_cur_freq cpuinfo_cur_freq scaling_min_freq scaling_max_freq cpuinfo_min_freq cpuinfo_max_freq scaling_available_frequencies stats/time_in_state; do
            [ -r "$policy/$item" ] || continue
            echo "[$item]"
            cat "$policy/$item" 2>&1
        done
    done
    echo
    echo "=== CPU0 FALLBACK CPUFREQ ==="
    for item in /sys/devices/system/cpu/cpu0/cpufreq/*; do
        [ -f "$item" ] && [ -r "$item" ] || continue
        case "$item" in
            *scaling_*|*cpuinfo_*|*stats/time_in_state)
                echo "[$item]"
                cat "$item" 2>&1
                ;;
        esac
    done
    echo
    echo "=== GPU DEVFREQ (READ-ONLY) ==="
    for devfreq in /sys/class/devfreq/*; do
        [ -d "$devfreq" ] || continue
        echo "-- $devfreq"
        for item in name governor cur_freq min_freq max_freq available_frequencies available_governors polling_interval target_freq trans_stat total_time busy_time; do
            [ -r "$devfreq/$item" ] || continue
            echo "[$item]"
            cat "$devfreq/$item" 2>&1
        done
        [ -r "$devfreq/device/uevent" ] && { echo "[device/uevent]"; cat "$devfreq/device/uevent"; }
    done
    echo
    echo "=== DRM / GPU DEVICE ==="
    for item in /sys/kernel/debug/dri/0/name /sys/class/drm/card0/device/uevent /sys/class/drm/card0/device/driver/module /sys/kernel/debug/clk/clk_summary; do
        [ -r "$item" ] || continue
        echo "[$item]"
        cat "$item" 2>&1
    done
    echo
    echo "=== DEVICE TREE GPU / OPP / REGULATOR / CLOCK PROPERTIES (HEX) ==="
    DT_ROOT="/sys/firmware/devicetree/base"
    if [ -d "$DT_ROOT" ] && command -v find >/dev/null 2>&1 && command -v od >/dev/null 2>&1; then
        find "$DT_ROOT" -type f \( \
            -path '*/gpu*/*' -o -path '*/opp*/*' -o -path '*/regulator*/*' -o \
            -name operating-points-v2 -o -name opp-hz -o -name opp-microvolt -o \
            -name mali-supply -o -name gpu-supply -o -name vdd-supply -o \
            -name clock-names -o -name clocks -o -name assigned-clocks -o \
            -name assigned-clock-rates \) -print 2>/dev/null | while IFS= read -r property; do
                echo "-- $property"
                od -An -v -tx1 -N128 "$property" 2>/dev/null || true
            done
    else
        echo "find/od ou Device Tree indisponivel"
    fi
    echo
    echo "=== BENCHMARK TOOL AVAILABILITY ==="
    for tool in glmark2-es2-drm glmark2-es2 glmark2; do
        command -v "$tool" 2>/dev/null || true
    done
    APPDIR="/home/player/.local/share/a33-performance-manager"
    [ -x "$APPDIR/glmark/bin/glmark2-es2-null" ] && echo "$APPDIR/glmark/bin/glmark2-es2-null (EGL surfaceless, bundled)"
    [ -x "$APPDIR/glmark/bin/glmark2-es2-drm" ] && echo "$APPDIR/glmark/bin/glmark2-es2-drm (display/KMS backend, not used for Lima score)"
    echo
    echo "=== THERMAL ZONES ==="
    for zone in /sys/class/thermal/thermal_zone*; do
        [ -d "$zone" ] || continue
        echo "-- $zone"
        for item in type temp mode policy; do
            [ -r "$zone/$item" ] || continue
            echo "[$item]"
            cat "$zone/$item" 2>&1
        done
    done
    echo
    echo "=== REGULATORS (IF EXPOSED) ==="
    for regulator in /sys/class/regulator/regulator*; do
        [ -d "$regulator" ] || continue
        echo "-- $regulator"
        for item in name regulator_name min_microvolt max_microvolt microvolts state status; do
            [ -r "$regulator/$item" ] || continue
            echo "[$item]"
            cat "$regulator/$item" 2>&1
        done
    done
    echo
    echo "=== DEVICE TREE MODEL / COMPATIBLE ==="
    for item in /sys/firmware/devicetree/base/model /sys/firmware/devicetree/base/compatible; do
        [ -r "$item" ] || continue
        echo "[$item]"
        tr '\000' '\n' < "$item" 2>/dev/null
    done
    echo
    echo "=== RELEVANT KERNEL MESSAGES (READ-ONLY) ==="
    if command -v dmesg >/dev/null 2>&1; then
        dmesg 2>&1 | grep -iE 'cpufreq|devfreq|lima|mali|opp|thermal|regulator|sun8i|a33|ccu|gpu|cpu.*clock' || true
    else
        echo "dmesg unavailable"
    fi
    echo
    echo "=== END OF REPORT ==="
} > "$OUT" 2>&1

echo "Relatorio salvo em: $OUT"
echo "Este script apenas le /proc e /sys; nao altera frequencia, tensao ou boot."

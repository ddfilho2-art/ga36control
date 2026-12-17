#!/bin/sh
set -eux

ROOT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
MANAGER=${1:-"$ROOT_DIR/home/.local/bin/gpu-profile-manager"}
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT HUP INT TERM

export HOME="$TMP/home"
export GA36_GPU_STATE_DIR="$TMP/state"
export GA36_GPU_PREFIX="$TMP/prefix"
export GA36_GPU_BOOT_MARKER="$TMP/boot-marker"

mkdir -p "$HOME" \
    "$GA36_GPU_PREFIX/usr/lib/gbm" \
    "$GA36_GPU_PREFIX/usr/lib/dri" \
    "$GA36_GPU_PREFIX/usr/bin"
printf 'fixture\n' > "$GA36_GPU_PREFIX/usr/lib/libEGL.so.1.0.0"
printf 'fixture\n' > "$GA36_GPU_PREFIX/usr/lib/libGLESv2.so.2.0.0"
printf 'fixture\n' > "$GA36_GPU_PREFIX/usr/lib/libgallium-26.2.8.so"
printf 'fixture\n' > "$GA36_GPU_PREFIX/usr/lib/libgbm.so.1.0.0"
printf 'fixture\n' > "$GA36_GPU_PREFIX/usr/lib/gbm/dri_gbm.so"
printf 'fixture\n' > "$GA36_GPU_PREFIX/usr/lib/dri/lima_dri.so"
printf 'fixture\n' > "$GA36_GPU_PREFIX/usr/lib/dri/swrast_dri.so"

cat > "$GA36_GPU_PREFIX/usr/bin/egl-gles-probe" <<'PROBE'
#!/bin/sh
case "${FAKE_PROBE_MODE:-pass}:$*" in
    fail-all:*) exit 1 ;;
    fail-llvmpipe:*llvmpipe*) exit 1 ;;
    *) exit 0 ;;
esac
PROBE
chmod 0755 "$GA36_GPU_PREFIX/usr/bin/egl-gles-probe"

manager() {
    sh "$MANAGER" "$@"
}

manager_with_probe_mode() {
    mode=$1
    shift
    env FAKE_PROBE_MODE="$mode" sh "$MANAGER" "$@"
}

status=$(manager status)
echo "$status" | grep -qx 'available_lima=1'
echo "$status" | grep -qx 'available_softpipe=1'
echo "$status" | grep -qx 'available_llvmpipe=0'
echo "$status" | grep -qx 'available_softpipe-llvm=0'
echo "$status" | grep -qx 'available_system-default=1'

if manager select llvmpipe >/dev/null 2>&1; then
    echo "FAIL: llvmpipe was selectable without its feature marker" >&2
    exit 1
fi
if manager select invalid-profile >/dev/null 2>&1; then
    echo "FAIL: unknown profile was accepted" >&2
    exit 1
fi

# A normal Softpipe selection must persist and activate at the next login.
manager select softpipe >/dev/null
manager session-env > "$TMP/softpipe.env"
grep -q '^export GALLIUM_DRIVER=softpipe$' "$TMP/softpipe.env"
status=$(manager status)
echo "$status" | grep -qx 'selected=softpipe'
echo "$status" | grep -qx 'active=softpipe'
echo "$status" | grep -qx 'pending_reboot=0'

# The explicit Softpipe+LLVM option must be gated by its build marker and
# export the Mesa debug switch only after a successful preflight.
mkdir -p "$GA36_GPU_PREFIX/usr/share/goodluckos-gpu/features"
: > "$GA36_GPU_PREFIX/usr/share/goodluckos-gpu/features/softpipe-llvm"
manager select softpipe-llvm >/dev/null
rm -f "$GA36_GPU_BOOT_MARKER"
manager session-env > "$TMP/softpipe-llvm.env"
grep -q '^export SOFTPIPE_DEBUG=use_llvm$' "$TMP/softpipe-llvm.env"
status=$(manager status)
echo "$status" | grep -qx 'active=softpipe-llvm'

# Return last_good to standard Softpipe and verify an LLVMpipe preflight
# failure rolls back to that known-good profile.
manager select softpipe >/dev/null
rm -f "$GA36_GPU_BOOT_MARKER"
manager session-env > "$TMP/softpipe-again.env"
: > "$GA36_GPU_PREFIX/usr/share/goodluckos-gpu/features/llvmpipe"
manager select llvmpipe >/dev/null
rm -f "$GA36_GPU_BOOT_MARKER"
manager_with_probe_mode fail-llvmpipe session-env > "$TMP/fallback-softpipe.env"
status=$(manager status)
echo "$status" | grep -qx 'selected=softpipe'
echo "$status" | grep -qx 'active=softpipe'
echo "$status" | grep -q '^last_error=preflight failed for llvmpipe$'
grep -q 'FALLBACK_PROFILE=softpipe' "$GA36_GPU_STATE_DIR/reports/gpu-profile-preflight.log"

# If both the experimental profile and last-known-good profile fail, and
# Lima cannot be opened on the test host, the manager must clear all overrides.
manager select llvmpipe >/dev/null
rm -f "$GA36_GPU_BOOT_MARKER"
manager_with_probe_mode fail-all session-env > "$TMP/recovery.env"
status=$(manager status)
echo "$status" | grep -qx 'selected=system-default'
echo "$status" | grep -qx 'active=system-default'
echo "$status" | grep -qx 'pending_reboot=0'
if grep -q '^export LD_LIBRARY_PATH=' "$TMP/recovery.env"; then
    echo "FAIL: system-default recovery leaked the Mesa overlay library path" >&2
    exit 1
fi
if grep -q 'GALLIUM_DRIVER=' "$TMP/recovery.env"; then
    echo "FAIL: system-default recovery retained a forced Gallium renderer" >&2
    exit 1
fi
grep -q 'FALLBACK_PROFILE=system-default' "$GA36_GPU_STATE_DIR/reports/gpu-profile-preflight.log"

# Configuration is written atomically with owner-only permissions.
mode=$(stat -c '%a' "$GA36_GPU_STATE_DIR/gpu-profile.conf")
[ "$mode" = "600" ]

echo "PASS: profile gating, selection, Softpipe+LLVM environment, preflight, fallback and safe system-default recovery"

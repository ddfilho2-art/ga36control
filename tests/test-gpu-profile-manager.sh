#!/bin/sh
set -eu

MANAGER=${1:-home/.local/bin/gpu-profile-manager}
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT HUP INT TERM
export HOME="$TMP/home"
export GA36_GPU_STATE_DIR="$TMP/state"
export GA36_GPU_PREFIX="$TMP/prefix"
export GA36_GPU_BOOT_MARKER="$TMP/boot-marker"
mkdir -p "$HOME" "$GA36_GPU_PREFIX/usr/lib/gbm" "$GA36_GPU_PREFIX/usr/lib/dri" "$GA36_GPU_PREFIX/usr/bin"
: > "$GA36_GPU_PREFIX/usr/lib/libgallium-26.2.8.so"
: > "$GA36_GPU_PREFIX/usr/lib/dri/lima_dri.so"
: > "$GA36_GPU_PREFIX/usr/lib/dri/swrast_dri.so"

cat > "$GA36_GPU_PREFIX/usr/bin/egl-gles-probe" <<'PROBE'
#!/bin/sh
case "${FAKE_PROBE_MODE:-pass}:$*" in
    fail-all:*) exit 1 ;;
    fail-llvmpipe:*llvmpipe*) exit 1 ;;
    *) exit 0 ;;
esac
PROBE
chmod 0755 "$GA36_GPU_PREFIX/usr/bin/egl-gles-probe"
chmod 0755 "$MANAGER"

status=$("$MANAGER" status)
echo "$status" | grep -qx 'available_lima=1'
echo "$status" | grep -qx 'available_softpipe=1'
echo "$status" | grep -qx 'available_llvmpipe=0'
echo "$status" | grep -qx 'available_softpipe-llvm=0'
if "$MANAGER" select llvmpipe >/dev/null 2>&1; then
    echo "FAIL: llvmpipe was selectable without its feature marker" >&2
    exit 1
fi

"$MANAGER" select softpipe >/dev/null
"$MANAGER" session-env > "$TMP/session.env"
grep -q '^export GALLIUM_DRIVER=softpipe$' "$TMP/session.env"
status=$("$MANAGER" status)
echo "$status" | grep -qx 'selected=softpipe'
echo "$status" | grep -qx 'active=softpipe'
echo "$status" | grep -qx 'pending_reboot=0'

mkdir -p "$GA36_GPU_PREFIX/usr/share/goodluckos-gpu/features"
: > "$GA36_GPU_PREFIX/usr/share/goodluckos-gpu/features/llvmpipe"
"$MANAGER" select llvmpipe >/dev/null
rm -f "$GA36_GPU_BOOT_MARKER"
FAKE_PROBE_MODE=fail-llvmpipe "$MANAGER" session-env > "$TMP/fallback.env"
status=$("$MANAGER" status)
echo "$status" | grep -qx 'selected=softpipe'
echo "$status" | grep -qx 'active=softpipe'
echo "$status" | grep -q '^last_error=preflight failed for llvmpipe$'
grep -q 'FALLBACK_PROFILE=softpipe' "$GA36_GPU_STATE_DIR/reports/gpu-profile-preflight.log"

mkdir -p "$GA36_GPU_PREFIX/usr/share/goodluckos-gpu/features"
: > "$GA36_GPU_PREFIX/usr/share/goodluckos-gpu/features/softpipe-llvm"
"$MANAGER" select softpipe-llvm >/dev/null
rm -f "$GA36_GPU_BOOT_MARKER"
"$MANAGER" session-env > "$TMP/softpipe-llvm.env"
grep -q '^export SOFTPIPE_DEBUG=use_llvm
rm -f "$GA36_GPU_BOOT_MARKER"
FAKE_PROBE_MODE=fail-all "$MANAGER" session-env > "$TMP/recovery.env"
status=$("$MANAGER" status)
echo "$status" | grep -qx 'selected=system-default'
echo "$status" | grep -qx 'active=system-default'
echo "$status" | grep -qx 'pending_reboot=0'
if grep -q '^export LD_LIBRARY_PATH=' "$TMP/recovery.env"; then
    echo "FAIL: system-default recovery leaked the Mesa overlay library path" >&2
    exit 1
fi
grep -q 'FALLBACK_PROFILE=system-default' "$GA36_GPU_STATE_DIR/reports/gpu-profile-preflight.log"

echo "PASS: profile availability, selection, Softpipe LLVM flag, boot activation, fallback and system-default recovery"
 "$TMP/softpipe-llvm.env"
status=$("$MANAGER" status)
echo "$status" | grep -qx 'active=softpipe-llvm'

"$MANAGER" select llvmpipe >/dev/null
rm -f "$GA36_GPU_BOOT_MARKER"
FAKE_PROBE_MODE=fail-all "$MANAGER" session-env > "$TMP/recovery.env"
status=$("$MANAGER" status)
echo "$status" | grep -qx 'selected=system-default'
echo "$status" | grep -qx 'active=system-default'
echo "$status" | grep -qx 'pending_reboot=0'
if grep -q '^export LD_LIBRARY_PATH=' "$TMP/recovery.env"; then
    echo "FAIL: system-default recovery leaked the Mesa overlay library path" >&2
    exit 1
fi
grep -q 'FALLBACK_PROFILE=system-default' "$GA36_GPU_STATE_DIR/reports/gpu-profile-preflight.log"

echo "PASS: profile availability, selection, boot activation, fallback and system-default recovery"

#!/bin/sh
set -eux

ROOT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT HUP INT TERM
export HOME="$TMP/home"
mkdir -p "$HOME/.local/bin" "$HOME/.local/share/ga36-control-center"

# The installer must require a manager but must not need root privileges.
cat > "$HOME/.local/bin/gpu-profile-manager" <<'MANAGER'
#!/bin/sh
[ "${1:-}" = session-env ] || exit 2
printf 'export GA36_HOOK_TEST=loaded\n'
MANAGER
chmod 0755 "$HOME/.local/bin/gpu-profile-manager"

cp "$ROOT_DIR/home/.local/share/ga36-control-center/gpu-profile-login.sh" \
   "$HOME/.local/share/ga36-control-center/gpu-profile-login.sh"
cp "$ROOT_DIR/home/.local/bin/install-gpu-profile-hook.sh" \
   "$HOME/.local/bin/install-gpu-profile-hook.sh"
cp "$ROOT_DIR/home/.local/bin/uninstall-gpu-profile-hook.sh" \
   "$HOME/.local/bin/uninstall-gpu-profile-hook.sh"

# Preserve the user's original profile byte-for-byte outside the managed block.
printf '# user-owned profile\nexport USER_PROFILE_SENTINEL=preserve-me\n' > "$HOME/.profile"
cp "$HOME/.profile" "$TMP/original-profile"

sh "$HOME/.local/bin/install-gpu-profile-hook.sh"
cmp "$TMP/original-profile" "$HOME/.profile.gpu-driver-manager.bak"
grep -qF '# BEGIN GA36 GPU DRIVER MANAGER' "$HOME/.profile"
grep -qF '# END GA36 GPU DRIVER MANAGER' "$HOME/.profile"

# Installation is idempotent and must not duplicate the block.
sh "$HOME/.local/bin/install-gpu-profile-hook.sh"
[ "$(grep -cF '# BEGIN GA36 GPU DRIVER MANAGER' "$HOME/.profile")" -eq 1 ]
[ "$(grep -cF '# END GA36 GPU DRIVER MANAGER' "$HOME/.profile")" -eq 1 ]

# The login hook must evaluate the environment emitted by the manager.
sh -c '. "$HOME/.local/share/ga36-control-center/gpu-profile-login.sh"; [ "$GA36_HOOK_TEST" = loaded ]'

# Uninstall removes only the managed block and preserves the original profile.
sh "$HOME/.local/bin/uninstall-gpu-profile-hook.sh"
cmp "$TMP/original-profile" "$HOME/.profile"
cmp "$TMP/original-profile" "$HOME/.profile.gpu-driver-manager.bak"

# Also test clean installation when the user had no profile yet.
rm -f "$HOME/.profile"
sh "$HOME/.local/bin/install-gpu-profile-hook.sh"
grep -qF '# BEGIN GA36 GPU DRIVER MANAGER' "$HOME/.profile"
sh "$HOME/.local/bin/uninstall-gpu-profile-hook.sh"
[ -f "$HOME/.profile" ]
[ ! -s "$HOME/.profile" ]

# A damaged marker pair must never cause the uninstaller to delete unrelated
# lines from the user's profile, and the installer must refuse to append a
# second managed block over an inconsistent one.
printf 'USER_CONTENT_BEFORE\\n# BEGIN GA36 GPU DRIVER MANAGER\\nKEEP_THIS_LINE\\n' > "$HOME/.profile"
cp "$HOME/.profile" "$TMP/corrupt-profile"
if sh "$HOME/.local/bin/uninstall-gpu-profile-hook.sh"; then
    echo "FAIL: uninstaller accepted an incomplete marker pair" >&2
    exit 1
fi
cmp "$TMP/corrupt-profile" "$HOME/.profile"
if sh "$HOME/.local/bin/install-gpu-profile-hook.sh"; then
    echo "FAIL: installer accepted an incomplete marker pair" >&2
    exit 1
fi
cmp "$TMP/corrupt-profile" "$HOME/.profile"

echo "PASS: hook lifecycle, profile preservation and malformed-marker safety"

#!/bin/sh
set -eu
PROFILE="$HOME/.profile"
[ -f "$PROFILE" ] || { echo "Nenhum ~/.profile encontrado."; exit 0; }
awk '
    $0 == "# BEGIN GA36 GPU DRIVER MANAGER" { skip=1; next }
    $0 == "# END GA36 GPU DRIVER MANAGER" { skip=0; next }
    !skip { print }
' "$PROFILE" > "$PROFILE.tmp.$$"
chmod 644 "$PROFILE.tmp.$$"
mv -f "$PROFILE.tmp.$$" "$PROFILE"
echo "Hook GA36 removido de ~/.profile. O backup, se existente, foi preservado."

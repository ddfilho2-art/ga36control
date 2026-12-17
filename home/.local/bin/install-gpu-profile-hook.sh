#!/bin/sh
set -eu
PROFILE="$HOME/.profile"
HOOK_LINE='[ -r "$HOME/.local/share/ga36-control-center/gpu-profile-login.sh" ] && . "$HOME/.local/share/ga36-control-center/gpu-profile-login.sh"'
BEGIN='# BEGIN GA36 GPU DRIVER MANAGER'
END='# END GA36 GPU DRIVER MANAGER'

[ -x "$HOME/.local/bin/gpu-profile-manager" ] || { echo "gpu-profile-manager nao encontrado em ~/.local/bin" >&2; exit 1; }
if [ -f "$PROFILE" ] && grep -qF "$BEGIN" "$PROFILE"; then
    echo "Hook GA36 ja instalado em ~/.profile"
    exit 0
fi
if [ -f "$PROFILE" ] && [ ! -f "$PROFILE.gpu-driver-manager.bak" ]; then
    cp -p "$PROFILE" "$PROFILE.gpu-driver-manager.bak"
fi
{
    if [ -f "$PROFILE" ]; then
        cat "$PROFILE"
        if [ -s "$PROFILE" ]; then
            last_byte=$(tail -c 1 "$PROFILE" | od -An -t x1 | tr -d ' \n')
            [ "$last_byte" = "0a" ] || printf '\n'
        fi
    fi
    printf '%s\n%s\n%s\n' "$BEGIN" "$HOOK_LINE" "$END"
} > "$PROFILE.tmp.$"
chmod 644 "$PROFILE.tmp.$$"
mv -f "$PROFILE.tmp.$$" "$PROFILE"
echo "Hook instalado em ~/.profile. Sera carregado em novas sessoes de login."

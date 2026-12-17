#!/bin/sh
set -eu
PROFILE="$HOME/.profile"
HOOK_LINE='[ -r "$HOME/.local/share/ga36-control-center/gpu-profile-login.sh" ] && . "$HOME/.local/share/ga36-control-center/gpu-profile-login.sh"'
BEGIN='# BEGIN GA36 GPU DRIVER MANAGER'
END='# END GA36 GPU DRIVER MANAGER'

[ -x "$HOME/.local/bin/gpu-profile-manager" ] || { echo "gpu-profile-manager nao encontrado em ~/.local/bin" >&2; exit 1; }
if [ -f "$PROFILE" ]; then
    begin_count=$(grep -cF "$BEGIN" "$PROFILE" || true)
    end_count=$(grep -cF "$END" "$PROFILE" || true)
    if [ "$begin_count" -gt 0 ] || [ "$end_count" -gt 0 ]; then
        [ "$begin_count" -eq 1 ] && [ "$end_count" -eq 1 ] || {
            echo "Marcadores do hook GA36 inconsistentes; ~/.profile nao foi alterado." >&2
            exit 1
        }
        awk -v begin="$BEGIN" -v end="$END" '
            $0 == begin { if (seen_begin || seen_end) exit 2; seen_begin=1 }
            $0 == end   { if (!seen_begin || seen_end) exit 2; seen_end=1 }
            END { if (!seen_begin || !seen_end || seen_begin && !seen_end) exit 2 }
        ' "$PROFILE" || {
            echo "Ordem dos marcadores do hook GA36 invalida; ~/.profile nao foi alterado." >&2
            exit 1
        }
        echo "Hook GA36 ja instalado em ~/.profile"
        exit 0
    fi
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

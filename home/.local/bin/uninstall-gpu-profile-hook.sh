#!/bin/sh
set -eu

PROFILE="$HOME/.profile"
BEGIN='# BEGIN GA36 GPU DRIVER MANAGER'
END='# END GA36 GPU DRIVER MANAGER'

[ -f "$PROFILE" ] || { echo "Nenhum ~/.profile encontrado."; exit 0; }

begin_count=$(grep -cF "$BEGIN" "$PROFILE" || true)
end_count=$(grep -cF "$END" "$PROFILE" || true)

if [ "$begin_count" -eq 0 ] && [ "$end_count" -eq 0 ]; then
    echo "Nenhum hook GA36 encontrado; ~/.profile nao foi alterado."
    exit 0
fi

[ "$begin_count" -eq 1 ] && [ "$end_count" -eq 1 ] || {
    echo "Marcadores do hook GA36 inconsistentes; ~/.profile nao foi alterado." >&2
    exit 1
}

tmp="$PROFILE.tmp.$$"
if ! awk -v begin="$BEGIN" -v end="$END" '
    $0 == begin {
        if (inside || finished) exit 2
        inside=1
        found_begin=1
        next
    }
    $0 == end {
        if (!inside || finished) exit 2
        inside=0
        finished=1
        found_end=1
        next
    }
    !inside { print }
    END {
        if (!found_begin || !found_end || inside) exit 2
    }
' "$PROFILE" > "$tmp"; then
    rm -f "$tmp"
    echo "Bloco do hook GA36 malformado; ~/.profile nao foi alterado." >&2
    exit 1
fi

chmod 644 "$tmp"
mv -f "$tmp" "$PROFILE"
echo "Hook GA36 removido de ~/.profile. O backup, se existente, foi preservado."

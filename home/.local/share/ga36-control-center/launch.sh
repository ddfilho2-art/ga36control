#!/bin/sh
APPDIR="/home/player/.local/share/ga36-control-center"
# Install the reversible login hook once; the selected GPU profile is applied on the next boot.
if [ -x /home/player/.local/bin/install-gpu-profile-hook.sh ]; then
    /home/player/.local/bin/install-gpu-profile-hook.sh >/dev/null 2>&1 || true
fi
if [ -f "$APPDIR/lib/libimgui.so" ]; then
    LD_LIBRARY_PATH="$APPDIR/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
    export LD_LIBRARY_PATH
fi
exec "$APPDIR/ga36-control-center" "$@"

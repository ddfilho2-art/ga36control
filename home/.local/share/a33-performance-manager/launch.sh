#!/bin/sh
APPDIR="/home/player/.local/share/a33-performance-manager"
if [ -f "$APPDIR/lib/libimgui.so" ]; then
    LD_LIBRARY_PATH="$APPDIR/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
    export LD_LIBRARY_PATH
fi
exec "$APPDIR/a33-performance-manager" "$@"

# GA36 GPU profile hook — loaded by BusyBox ash login shells.
if [ -x "$HOME/.local/bin/gpu-profile-manager" ]; then
    eval "$("$HOME/.local/bin/gpu-profile-manager" session-env 2>/dev/null)"
fi

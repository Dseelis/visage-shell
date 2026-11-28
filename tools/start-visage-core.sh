#!/usr/bin/bash
set -euo pipefail
[[ -n "${NIRI_SOCKET:-}" && -n "${WAYLAND_DISPLAY:-}" ]] || exit 0
systemctl --user daemon-reload
systemctl --user reset-failed visage-core.service 2>/dev/null || true
systemctl --user import-environment NIRI_SOCKET WAYLAND_DISPLAY
if [[ -n "${NIRI_CONFIG:-}" ]]; then
    systemctl --user import-environment NIRI_CONFIG
else
    systemctl --user unset-environment NIRI_CONFIG
fi
if systemctl --user is-active --quiet visage-core.service && [[ ! -S "$XDG_RUNTIME_DIR/visage-core.sock" || -n "$(find "${BASH_SOURCE[0]%/*}" -maxdepth 1 -name "*.py" -newer "$XDG_RUNTIME_DIR/visage-core.sock" -print -quit)" ]]; then
    systemctl --user restart visage-core.service
else
    systemctl --user start visage-core.service
fi

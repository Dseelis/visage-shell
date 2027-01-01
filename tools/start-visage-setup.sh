#!/usr/bin/env bash
set -euo pipefail

if (( EUID == 0 )) || [[ -z "${WAYLAND_DISPLAY:-}" || ! -S "${NIRI_SOCKET:-}" ]]; then
    case "${LC_ALL:-${LC_MESSAGES:-${LANGUAGE:-${LANG:-en}}}}" in
        ru|ru[-_.@:]*) printf '%s\n' 'Запустите мастер Visage от обычного пользователя в сеансе Niri.' ;;
        uk|uk[-_.@:]*) printf '%s\n' 'Запустіть майстер Visage від звичайного користувача в сеансі Niri.' ;;
        *) printf '%s\n' 'Visage First Setup requires a running Niri session as the desktop user.' ;;
    esac >&2
    exit 1
fi

script="$(readlink -f -- "${BASH_SOURCE[0]}")"
exec quickshell --no-duplicate --path "${script%/tools/*}/first-setup.qml"

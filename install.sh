#!/usr/bin/env bash
set -euo pipefail

installer_locale="${LC_ALL:-${LC_MESSAGES:-${LANGUAGE:-${LANG:-en}}}}"

message() {
    case "$installer_locale" in
        ru|ru[-_.@:]*) printf '%s' "$2" ;;
        uk|uk[-_.@:]*) printf '%s' "$3" ;;
        *) printf '%s' "$1" ;;
    esac
}

source_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
if ! command -v go >/dev/null; then
    for arg in "$@"; do
        case "$arg" in
            -h|--help)
                message 'Usage: ' 'Использование: ' 'Використання: '
                printf '%s\n' './install.sh [--profile recommended|full|custom] [--components LIST] [--dry-run] [--doctor] [--yes] [--keep-niri] [--skip-sddm]'
                exit 0 ;;
            --dry-run|--doctor)
                { message 'Go is required to build the installer. No packages were installed.' \
                    'Для сборки установщика нужен Go. Пакеты не установлены.' \
                    'Для збирання установника потрібен Go. Пакунки не встановлено.'; printf '\n'; } >&2
                exit 1 ;;
        esac
    done
    if (( EUID == 0 )) || ! grep -Eq '^ID="?cachyos"?$' /etc/os-release; then
        { message 'Run this installer as your desktop user on CachyOS.' \
            'Запустите установщик от обычного пользователя в CachyOS.' \
            'Запустіть установник від звичайного користувача в CachyOS.'; printf '\n'; } >&2
        exit 1
    fi
    message 'Install Go to build the Visage installer? [y/N] ' \
        'Установить Go для сборки установщика Visage? [д/Н] ' \
        'Встановити Go для збирання установника Visage? [т/Н] '
    read -r answer
    case "$answer" in y|Y|yes|YES|д|Д|да|Да|ДА|т|Т|так|Так|ТАК) sudo pacman -S --needed go ;; *) exit 1 ;; esac
fi
build="$(mktemp -d)"
trap 'rm -rf -- "$build"' EXIT
(cd -- "$source_dir/installer" && GOWORK=off go build -o "$build/visage-installer" .)
"$build/visage-installer" --source "$source_dir" "$@"

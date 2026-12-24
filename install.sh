#!/usr/bin/env bash
set -euo pipefail

case "${LC_ALL:-${LC_MESSAGES:-${LANGUAGE:-${LANG:-}}}}" in
    uk|uk[-_.@:]*) ui_lang=uk ;;
    ru|ru[-_.@:]*) ui_lang=ru ;;
    *) ui_lang=en ;;
esac

message() {
    local english="$1" ukrainian_text="$2" russian_text="$3"
    shift 3
    case "$ui_lang" in
        uk) printf "$ukrainian_text" "$@" ;;
        ru) printf "$russian_text" "$@" ;;
        *) printf "$english" "$@" ;;
    esac
}

usage() {
    if [[ "$ui_lang" == uk ]]; then
        cat <<'HELP'
Використання: ./install.sh [--skip-sddm] [--keep-niri]

Встановлює конфігурацію Visage Shell із цього каталогу. Резервні копії
замінених файлів зберігаються в каталозі стану користувача.
Якщо встановлено SDDM, типовою темою стане Pixel Sakura.

  --skip-sddm   Пропустити налаштування SDDM.
  --keep-niri   Зберегти наявний config.kdl і додати файли Visage для Niri.
HELP
        return
    fi
    if [[ "$ui_lang" == ru ]]; then
        cat <<'HELP'
Использование: ./install.sh [--skip-sddm] [--keep-niri]

Устанавливает конфигурацию Visage Shell из этого каталога. Резервные копии
заменяемых файлов сохраняются в каталоге состояния пользователя.
Если установлен SDDM, темой по умолчанию станет Pixel Sakura.

  --skip-sddm   Пропустить настройку SDDM.
  --keep-niri   Сохранить текущий config.kdl и добавить только файлы Visage для Niri.
HELP
        return
    fi
    cat <<'HELP'
Usage: ./install.sh [--skip-sddm] [--keep-niri]

Install the Visage Shell dotfiles from this checkout. Existing files that
would be replaced are backed up under the user's XDG state directory.
By default, configure Pixel Sakura if SDDM is installed.

  --skip-sddm   Leave SDDM configuration alone.
  --keep-niri   Keep your Niri config.kdl. Install the Visage fragments only.
HELP
}

install_sddm=true
keep_niri=false
for option in "$@"; do
    case "$option" in
        --skip-sddm) install_sddm=false ;;
        --keep-niri) keep_niri=true ;;
        --help|-h) usage; exit 0 ;;
        *) message 'Unknown option: %s\n' 'Невідомий параметр: %s\n' 'Неизвестный параметр: %s\n' "$option" >&2; exit 2 ;;
    esac
done

if (( EUID == 0 )); then
    message 'Run ./install.sh as your desktop user. SDDM requests sudo separately.\n' 'Запустіть ./install.sh від імені звичайного користувача. Для SDDM скрипт окремо запросить дозвіл через sudo.\n' 'Запустите ./install.sh от имени обычного пользователя. Для SDDM скрипт отдельно запросит sudo.\n' >&2
    exit 1
fi

for command in niri quickshell python3; do
    if ! command -v "$command" >/dev/null; then
        message 'Required command missing: %s\n' 'Потрібну команду не знайдено: %s\n' 'Не найдена обязательная команда: %s\n' "$command" >&2
        exit 1
    fi
done

source_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
config_dir="${XDG_CONFIG_HOME:-$HOME/.config}"
data_dir="${XDG_DATA_HOME:-$HOME/.local/share}"
applications_dir="$data_dir/applications"
niri_dir="$config_dir/niri"
backup_root="${XDG_STATE_HOME:-$HOME/.local/state}/visage-shell/backups"
backup_dir=''
stage="$(mktemp -d)"
trap 'rm -rf -- "$stage"' EXIT

for source in "$source_dir"/system/niri/*.kdl; do
    name="${source##*/}"
    if [[ "$name" != config.kdl && -f "$niri_dir/$name" ]]; then
        cp -- "$niri_dir/$name" "$stage/$name"
    else
        cp -- "$source" "$stage/$name"
    fi
done

if ! "$keep_niri" || [[ ! -f "$niri_dir/config.kdl" ]]; then
    niri validate --config "$stage/config.kdl"
fi

save_backup() {
    local path="$1" name="$2"
    if [[ -e "$path" || -L "$path" ]]; then
        if [[ -z "$backup_dir" ]]; then
            mkdir -p -- "$backup_root"
            backup_dir="$(mktemp -d "$backup_root/install.XXXXXX")"
            message 'Backups: %s\n' 'Резервні копії: %s\n' 'Резервные копии: %s\n' "$backup_dir"
        fi
        mv -- "$path" "$backup_dir/$name"
    fi
}

install_link() {
    local path="$1" target="$2" name="$3"
    if [[ -e "$path" ]] && [[ "$path" -ef "$target" ]]; then
        return
    fi
    save_backup "$path" "$name"
    ln -s -- "$target" "$path"
}

install_file() {
    local source="$1" path="$2" name="$3"
    if [[ -f "$path" ]] && cmp -s -- "$source" "$path"; then
        return
    fi
    save_backup "$path" "$name"
    install -m 0644 -- "$source" "$path"
}

if [[ "$source_dir/" == "$config_dir/quickshell/"* && "$source_dir" != "$config_dir/quickshell" ]]; then
    message 'Move the checkout outside %s before installing.\n' 'Перед встановленням перемістіть каталог проєкту за межі %s.\n' 'Перед установкой переместите каталог проекта за пределы %s.\n' "$config_dir/quickshell" >&2
    exit 1
fi

mkdir -p -- "$niri_dir" "$config_dir/systemd/user" "$HOME/.local/libexec" "$applications_dir"
install_link "$config_dir/quickshell" "$source_dir" quickshell
install_link "$HOME/.local/libexec/visage-core" "$source_dir/tools/visage-core.py" visage-core
install_file "$source_dir/system/user/visage-core.service" "$config_dir/systemd/user/visage-core.service" visage-core.service
install_file "$source_dir/system/user/visage-store.desktop" "$applications_dir/visage-store.desktop" visage-store.desktop

if command -v systemctl >/dev/null; then
    if [[ -n "${NIRI_SOCKET:-}" && -n "${WAYLAND_DISPLAY:-}" ]]; then
        if bash "$source_dir/tools/start-visage-core.sh"; then
            message 'Visage Core service started.\n' 'Службу Visage Core запущено.\n' 'Служба Visage Core запущена.\n'
        else
            message 'Could not start Visage Core now; it will retry when Niri launches the shell.\n' 'Не вдалося запустити Visage Core зараз; служба запуститься під час старту оболонки в Niri.\n' 'Не удалось запустить Visage Core сейчас; служба запустится при старте оболочки в Niri.\n' >&2
        fi
    else
        systemctl --user daemon-reload >/dev/null 2>&1 || true
    fi
fi

for source in "$stage"/*.kdl; do
    name="${source##*/}"
    if [[ "$name" != config.kdl && ! -e "$niri_dir/$name" && ! -L "$niri_dir/$name" ]]; then
        install_file "$source" "$niri_dir/$name" "$name"
    fi
done

if ! "$keep_niri" || [[ ! -f "$niri_dir/config.kdl" ]]; then
    install_file "$stage/config.kdl" "$niri_dir/config.kdl" niri-config.kdl
else
    message 'Kept your Niri config.kdl. See docs/SETUP.md for the include and keybinding setup.\n' 'Ваш config.kdl збережено. Підключення та сполучення клавіш описано в docs/SETUP.md.\n' 'Ваш config.kdl сохранён. Подключение и сочетания клавиш описаны в docs/SETUP.md.\n'
fi

message 'Visage Shell installed. Log in to Niri to launch the shell and run setup.\n' 'Visage Shell встановлено. Увійдіть у сеанс Niri, щоб запустити оболонку й майстер налаштування.\n' 'Visage Shell установлена. Войдите в сессию Niri, чтобы запустить оболочку и мастер настройки.\n'

missing_optional=()
for tool in wpctl nmcli bluetoothctl wl-paste swaylock swayidle powerprofilesctl; do
    if ! command -v "$tool" >/dev/null; then
        missing_optional+=("$tool")
    fi
done
if (( ${#missing_optional[@]} > 0 )); then
    message 'Optional tools not found: %s\n' 'Необов’язкові утиліти не знайдено: %s\n' 'Необязательные утилиты не найдены: %s\n' "${missing_optional[*]}"
fi

if "$install_sddm" && command -v sddm >/dev/null; then
    message 'Setting Pixel Sakura as the default SDDM theme.\n' 'Встановлюємо Pixel Sakura як типову тему SDDM.\n' 'Устанавливаем Pixel Sakura как тему SDDM по умолчанию.\n'
    python3 "$source_dir/tools/sddm-theme.py" install-default
fi

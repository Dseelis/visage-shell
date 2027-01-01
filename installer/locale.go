package main

import (
	"os"
	"strings"
)

type translation struct{ ru, uk string }

var uiLanguage = detectLanguage()

func detectLanguage() string {
	for _, key := range []string{"LC_ALL", "LC_MESSAGES", "LANGUAGE", "LANG"} {
		value := strings.ToLower(strings.TrimSpace(os.Getenv(key)))
		if value == "" {
			continue
		}
		if index := strings.IndexAny(value, "_-.@:"); index >= 0 {
			value = value[:index]
		}
		if value == "ru" || value == "uk" {
			return value
		}
		return "en"
	}
	return "en"
}

func tr(source string) string {
	switch uiLanguage {
	case "ru":
		if value := installerText[source].ru; value != "" {
			return value
		}
	case "uk":
		if value := installerText[source].uk; value != "" {
			return value
		}
	}
	return source
}

func status(available bool) string {
	if available {
		return tr("yes")
	}
	return tr("no")
}

var installerText = map[string]translation{
	"Recommended":                            {"Рекомендуемый", "Рекомендований"},
	"Full":                                   {"Полный", "Повний"},
	"Custom":                                 {"Выбор компонентов", "Вибір компонентів"},
	"Profile [1]: ":                          {"Профиль [1]: ", "Профіль [1]: "},
	"Components (space-separated): ":         {"Компоненты через пробел: ", "Компоненти через пробіл: "},
	"unknown choice: %s":                     {"Неизвестный вариант: %s", "Невідомий варіант: %s"},
	"unknown component %q":                   {"Неизвестный компонент %q", "Невідомий компонент %q"},
	"unknown profile %q":                     {"Неизвестный профиль %q", "Невідомий профіль %q"},
	"Distribution":                           {"Дистрибутив", "Дистрибутив"},
	"System":                                 {"Система", "Система"},
	"Source":                                 {"Исходники", "Сирці"},
	"Target":                                 {"Каталог установки", "Каталог встановлення"},
	"Packages to install":                    {"Пакеты для установки", "Пакунки для встановлення"},
	"Mode: update existing installation":     {"Режим: обновление установленной оболочки", "Режим: оновлення встановленої оболонки"},
	"Start installation? [y/N] ":             {"Начать установку? [д/Н] ", "Почати встановлення? [т/Н] "},
	"First Setup logs":                       {"Журнал первого запуска", "Журнал першого запуску"},
	"Installer log":                          {"Журнал установщика", "Журнал встановлення"},
	"yes":                                    {"да", "так"},
	"no":                                     {"нет", "ні"},
	"Visage Shell source directory":          {"каталог с исходниками Visage Shell", "каталог із сирцями Visage Shell"},
	"recommended, full, or custom":           {"профиль recommended, full или custom", "профіль recommended, full або custom"},
	"comma-separated custom components":      {"компоненты профиля custom через запятую", "компоненти профілю custom через кому"},
	"show changes without installing":        {"показать изменения без установки", "показати зміни без встановлення"},
	"keep config.kdl unchanged if it exists": {"сохранить существующий config.kdl", "залишити наявний config.kdl"},
	"leave SDDM unchanged":                   {"не изменять SDDM", "не змінювати SDDM"},
	"approve the displayed installation plan":                              {"подтвердить показанный план установки", "підтвердити показаний план встановлення"},
	"show environment and service diagnostics":                             {"показать диагностику окружения и служб", "показати діагностику середовища та служб"},
	"run as your desktop user":                                             {"Запустите установщик от своего пользователя", "Запустіть установник від свого користувача"},
	"check Visage source: %w":                                              {"Не удалось открыть исходники Visage: %w", "Не вдалося відкрити сирці Visage: %w"},
	"sudo is required to install packages":                                 {"Для установки пакетов нужен sudo", "Для встановлення пакунків потрібен sudo"},
	"this installer currently supports CachyOS":                            {"Установщик поддерживает CachyOS", "Установник підтримує CachyOS"},
	"query package database: %w":                                           {"Не удалось прочитать базу пакетов: %w", "Не вдалося прочитати базу пакунків: %w"},
	"QML validation: %w":                                                   {"Ошибка проверки QML: %w", "Помилка перевірки QML: %w"},
	"unsupported file: %s":                                                 {"Неподдерживаемый файл: %s", "Непідтримуваний файл: %s"},
	"Desktop integration: audio, Wi-Fi, clipboard, fonts and locking":      {"Звук, Wi-Fi, буфер обмена, шрифты и блокировка", "Звук, Wi-Fi, буфер обміну, шрифти та блокування"},
	"Bluetooth integration":                                                {"Поддержка Bluetooth", "Підтримка Bluetooth"},
	"Additional icon themes":                                               {"Дополнительные темы значков", "Додаткові теми піктограм"},
	"SDDM login screen with Pixel Sakura":                                  {"Экран входа SDDM с темой Pixel Sakura", "Екран входу SDDM з темою Pixel Sakura"},
	"Build the optional native wallpaper picker":                           {"Сборка дополнительного выбора обоев", "Збирання додаткового засобу вибору шпалер"},
	"Dependencies":                                                         {"Зависимости", "Залежності"},
	"Build Visage from source":                                             {"Сборка Visage из исходников", "Збирання Visage із сирців"},
	"Validate Niri configuration":                                          {"Проверка конфигурации Niri", "Перевірка конфігурації Niri"},
	"Back up existing settings":                                            {"Резервное копирование настроек", "Резервне копіювання налаштувань"},
	"Backup":                                                               {"Резервная копия", "Резервна копія"},
	"Install configuration and launchers":                                  {"Установка конфигурации и команд запуска", "Встановлення конфігурації та команд запуску"},
	"Session integration":                                                  {"Интеграция с сеансом", "Інтеграція із сеансом"},
	"Visage installed, but SDDM could not be configured: %w":               {"Visage установлен, но настроить SDDM не удалось: %w", "Visage встановлено, але налаштувати SDDM не вдалося: %w"},
	"Visage Core will retry on the next Niri login:":                       {"Visage Core повторит запуск при следующем входе в Niri:", "Visage Core повторить запуск під час наступного входу до Niri:"},
	"Restart Quickshell or log in again to load this release.":             {"Перезапустите Quickshell или войдите в сеанс заново, чтобы загрузить эту версию.", "Перезапустіть Quickshell або увійдіть у сеанс знову, щоб завантажити цю версію."},
	"First Setup opens automatically the next time Visage starts in Niri.": {"При первом запуске Visage в Niri откроется мастер настройки.", "Під час першого запуску Visage у Niri відкриється майстер налаштування."},
}

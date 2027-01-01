.pragma library

// Page IDs are part of the shell IPC. Source files are restricted to built-in pages.
const categories = [
    ["overview", "Обзор"],
    ["system", "Система"],
    ["devices", "Устройства"],
    ["connectivity", "Подключения"],
    ["appearance", "Оформление"],
    ["desktop", "Рабочий стол"],
    ["windows", "Окна"],
    ["applications", "Приложения"],
    ["notifications", "Уведомления"],
    ["clipboard", "Буфер обмена"],
    ["store", "Visage Store"],
    ["updates", "Обновления"],
    ["about", "О системе"]
];

const pages = [
    {id: "overview", group: "overview", title: "Обзор", file: "OverviewPage.qml", words: "status hardware battery состояние железо"},
    {id: "display", group: "system", title: "Экран", file: "DisplayPage.qml", words: "brightness night light яркость ночной свет яскравість", reset: ["display"]},
    {id: "monitors", group: "system", title: "Мониторы", file: "MonitorsPage.qml", words: "display output resolution refresh scale rotation монитор разрешение частота масштаб"},
    {id: "audio", group: "system", title: "Звук", file: "AudioPage.qml", words: "volume microphone output mute pipewire notification sound громкость микрофон гучність уведомления сповіщення", reset: ["notifications.sound", "notifications.soundName"]},
    {id: "wellbeing", group: "system", title: "Цифровое благополучие", file: "WellbeingPage.qml", words: "screen time digital wellbeing история экран приложения"},
    {id: "power", group: "system", title: "Электропитание", file: "PowerPage.qml", words: "profile lid sleep power battery charge threshold capacity крышка сон заряд батарея аккумулятор живлення", reset: ["power"]},
    {id: "mouse", group: "devices", title: "Мышь", file: "MousePage.qml", words: "pointer acceleration scroll указатель ускорение прокрутка"},
    {id: "keyboard", group: "devices", title: "Клавиатура", file: "KeyboardPage.qml", words: "layout backlight numlock repeat раскладка подсветка клавіатура"},
    {id: "touchpad", group: "devices", title: "Тачпад", file: "TouchpadPage.qml", words: "tap gesture natural scroll тачпад жесты натискання"},
    {id: "shortcuts", group: "devices", title: "Горячие клавиши", file: "ShortcutsPage.qml", words: "shortcut binding command сочетание клавиши клавіші"},
    {id: "network", group: "connectivity", title: "Сеть", file: "NetworkPage.qml", words: "wifi ethernet ssid LAN internet сеть интернет мережа"},
    {id: "bluetooth", group: "connectivity", title: "Bluetooth", file: "BluetoothPage.qml", words: "adapter pair headphones сопряжение навушники"},
    {id: "appearance", group: "appearance", title: "Тема и акцент", file: "AppearancePage.qml", words: "theme accent style visage light dark automatic font language animation motion kitty prism gtk libadwaita qt qt6ct qbittorrent анимации цвет стиль шрифт язык мова", reset: ["theme", "interface", "motion"]},
    {id: "surfaces", group: "appearance", title: "Поверхности", file: "SurfacesPage.qml", words: "glass opacity transparency стекло прозрачность непрозрачность фон", reset: ["visual.opacity", "visual.blur"]},
    {id: "cursor", group: "appearance", title: "Курсор", file: "CursorPage.qml", words: "cursor pointer bibata modern ice aur указатель вказівник"},
    {id: "wallpaper", group: "appearance", title: "Обои", file: "WallpaperPage.qml", words: "wallpaper background фон изображение шпалери", reset: ["wallpaper"]},
    {id: "typography", group: "appearance", title: "Типографика", file: "TypographyPage.qml", words: "text font scale border radius opacity шрифт текст радиус масштаб", reset: ["typography", "visual.radius", "visual.borderWidth"]},
    {id: "panel", group: "desktop", title: "Панель и трей", file: "WindowsBarPage.qml", words: "panel bar tray indicator widget часы трей панель", properties: {section: "panel"}, reset: ["bar"]},
    {id: "dock", group: "desktop", title: "Док", file: "DockPage.qml", words: "dock pinned launcher док расположение панель значки", reset: ["bar.dockEnabled", "bar.dockSize", "bar.dockSide", "bar.dockAlignment"]},
    {id: "controls", group: "desktop", title: "Центр управления", file: "ControlsPage.qml", words: "controls drawer quick settings media notifications calendar центр управления быстрые настройки плеер уведомления", reset: ["controls"]},
    {id: "directories", group: "desktop", title: "Каталоги", file: "DirectoriesPage.qml", words: "folders directory wallpaper screenshot pictures каталоги папки обои скриншоты шпалери знімки"},
    {id: "launcher", group: "desktop", title: "Лаунчер", file: "LauncherPage.qml", words: "launcher pinned recent keyboard запуск закрепы", reset: ["launcher"]},
    {id: "widgets", group: "desktop", title: "Виджеты", file: "WidgetsPage.qml", words: "widget calendar media monitor календарь медиаплеер"},
    {id: "lock", group: "desktop", title: "Экран блокировки", file: "LockPage.qml", words: "lock idle блокировка простой", reset: ["idle.lock", "idle.displayOff", "idle.suspend"]},
    {id: "screensaver", group: "desktop", title: "Экран ожидания", file: "ScreensaverPage.qml", words: "screensaver idle ascii art standby заставка ожидание простой арт анімація", reset: ["idle.screensaver", "idle.effect", "idle.palette", "idle.art"]},
    {id: "windows", group: "windows", title: "Окна и рабочие столы", file: "WindowsBarPage.qml", words: "niri window workspaces gaps shadow border rule отступ обводка рабочие столы", properties: {section: "windows"}},
    {id: "applications", group: "applications", title: "Приложения по умолчанию", file: "DefaultsPage.qml", words: "browser terminal file manager mime editor браузер терминал редактор"},
    {id: "autostart", group: "applications", title: "Автозапуск", file: "AutostartPage.qml", words: "autostart systemd startup desktop автозагрузка"},
    {id: "notifications", group: "notifications", title: "Уведомления", file: "NotificationsPage.qml", words: "notification history dnd не беспокоить история сповіщення", reset: ["notifications"]},
    {id: "clipboard", group: "clipboard", title: "Буфер обмена", file: "ClipboardPage.qml", words: "clipboard history copy paste privacy копировать вставить приватность", reset: ["clipboard"]},
    {id: "store", group: "store", title: "Visage Store", file: "StorePage.qml", words: "магазин темы скачивание fastfetch sddm login download terminal presets plugin extension permission расширения плагины разрешения"},
    {id: "updates", group: "updates", title: "Обновления", file: "UpdatesPage.qml", words: "github release backup rollback обновление резервная копия"},
    {id: "fastfetch", group: "about", title: "Fastfetch", file: "FastfetchPage.qml", words: "terminal info logo modules neofetch терминал логотип система"},
    {id: "about", group: "about", title: "О системе", file: "AboutPage.qml", words: "version diagnostics hardware версия диагностика"}
];

const pageIcons = {
    overview: "overview", display: "sun", monitors: "system", audio: "audio", wellbeing: "clock",
    power: "power", mouse: "devices", keyboard: "devices", touchpad: "devices",
    shortcuts: "devices", network: "connectivity", bluetooth: "bluetooth",
    appearance: "appearance", surfaces: "windows", cursor: "pin", wallpaper: "wallpaper",
    typography: "edit", panel: "desktop", dock: "applications", controls: "controls", directories: "clipboard",
    launcher: "applications", widgets: "overview", lock: "pin", screensaver: "moon",
    windows: "windows", applications: "applications", autostart: "clock",
    notifications: "notifications", clipboard: "clipboard", store: "store",
    updates: "updates", fastfetch: "system", about: "about"
};


const categoryIcons = {
    overview: "overview", system: "system", devices: "devices", connectivity: "connectivity",
    appearance: "appearance", desktop: "desktop", windows: "windows", applications: "applications",
    notifications: "notifications", clipboard: "clipboard", store: "store",
    updates: "updates", about: "about"
};

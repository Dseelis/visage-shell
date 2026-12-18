import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Networking
import Quickshell.Services.Pipewire
import qs.components
import qs.core.config
import qs.core.services
import qs.core.theme
import qs.core.utils
import qs.core.compositor
import "ui"
import "../settings/pages" as SettingsPages

Variants {
    id: bars
    signal settingsRequested(string page)
    signal overlayRequested(string name, string output)
    signal wifiPasswordRequested(var accessPoint, string output)
    model: Quickshell.screens

    PanelWindow {
        id: bar

        required property var modelData
        screen: modelData

        readonly property bool atBottom: Config.appearance.get("bar.side", "top") === "bottom"
        readonly property bool automatic: Config.appearance.get("bar.autoHide", false)
        readonly property bool expanded: !automatic || panelHover.hovered || activePopups.length > 0
        property var activePopups: []
        function setPopup(owner, visible) {
            const next = activePopups.filter(item => item !== owner);
            activePopups = visible ? next.concat(owner) : next;
        }
        readonly property bool edgeFlow: Config.appearance.get("bar.edgeFlow", false)
        readonly property int configuredMargin: Config.appearance.get("bar.margin", 0)
        readonly property int widthPercent: Config.appearance.get("bar.width", 100)
        readonly property string shape: Config.appearance.get("bar.shape", "islands")
        readonly property int cornerRadius: Config.appearance.get("bar.radius", Theme.radius.lg)
        visible: !Config.appearance.get("bar.hiddenMonitors", []).includes(modelData.name)

        anchors { top: !bar.atBottom; bottom: bar.atBottom; left: true; right: true }
        margins { top: bar.atBottom || bar.automatic || bar.edgeFlow ? 0 : bar.configuredMargin
            bottom: !bar.atBottom || bar.automatic || bar.edgeFlow ? 0 : bar.configuredMargin
            left: bar.configuredMargin; right: bar.configuredMargin }
        exclusionMode: automatic ? ExclusionMode.Ignore : ExclusionMode.Auto
        implicitHeight: expanded ? Config.appearance.get("bar.height", 40) : 3
        mask: Region { item: barBody }
        color: "transparent"

        readonly property var screenWorkspaces: Compositor.workspacesForOutput(modelData.name)

        function itemsFor(zone) {
            const items = Config.barItems.filter(item => Config.barZone(item) === zone);
            if (zone === Config.appearance.get("bar.lyricsZone", "left") && BarLyricsService.enabled)
                items.push("lyrics");
            if (zone === "center" && Config.appearance.get("bar.cpuCatEnabled", false))
                items.push("cpuCat");
            return items;
        }

        SystemClock {
            id: clock
            precision: SystemClock.Minutes
        }

        readonly property var entries: ({
            workspaces: compWorkspaces, windowTitle: compWindowTitle, battery: compBattery,
            clock: compClock, tray: compTray, media: compMedia, systemMonitor: compSystemMonitor,
            codex: compCodex, claude: compClaude, screenshot: compScreenshot,
            wifi: compWifi, bluetooth: compBluetooth, date: compDate,
            brightness: compBrightness, volume: compVolume, controls: compControls, launcher: compLauncher,
            lyrics: compLyrics, cpuCat: compCpuCat
        })

        Item {
            id: barBody
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.round(parent.width * bar.widthPercent / 100)
            height: parent.height
            readonly property int inset: bar.edgeFlow || bar.shape === "islands" ? 0
                : Theme.spacing.sm + (bar.shape === "flare" ? background.curve : 0)
            HoverHandler { id: panelHover }

            TapHandler {
                property var previousPopup: null
                acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                onPressedChanged: {
                    if (pressed)
                        previousPopup = PopupCoordinator.current;
                }
                onTapped: {
                    // Leave a popup opened by this tap in place.
                    const previous = previousPopup;
                    Qt.callLater(() => {
                        if (PopupCoordinator.current === previous)
                            PopupCoordinator.close();
                    });
                }
            }

            PanelBackground {
                id: background
                anchors.fill: parent
                visible: bar.shape !== "islands" && (!bar.edgeFlow || !bar.expanded)
                style: bar.shape
                cornerRadius: bar.cornerRadius
                atBottom: bar.atBottom
            }

            RowLayout {
                visible: bar.expanded
                anchors.fill: parent
                anchors.leftMargin: barBody.inset
                anchors.rightMargin: barBody.inset
                spacing: bar.edgeFlow ? 10 : Theme.spacing.xs

                Repeater {
                    model: ["left", "center", "right"]
                    Item {
                        id: zone
                        required property string modelData
                        readonly property bool center: modelData === "center"
                        readonly property int middleWidth: center ? Math.min(group.implicitWidth, Math.floor(parent.width * 0.58)) : 0
                        Layout.fillHeight: true
                        Layout.fillWidth: !center
                        Layout.minimumWidth: 0
                        Layout.preferredWidth: center ? middleWidth : 1
                        Layout.maximumWidth: center ? middleWidth : Number.POSITIVE_INFINITY
                        clip: true

                        Rectangle {
                            id: group
                            implicitWidth: section.implicitWidth + 2 * section.padding
                            width: Math.min(zone.width, implicitWidth)
                            height: bar.edgeFlow ? zone.height : Math.max(1, zone.height - 6)
                            anchors.verticalCenter: parent.verticalCenter
                            x: zone.modelData === "left" ? 0 : zone.width - width
                            radius: Math.min(height / 2, bar.cornerRadius)
                            color: bar.edgeFlow ? "transparent"
                                : bar.shape === "islands" ? Theme.surface : zone.center ? Theme.surfaceVariant : "transparent"
                            border.width: bar.shape === "islands" && !bar.edgeFlow ? Theme.borderWidth : 0
                            border.color: Theme.border
                            visible: section.items.length > 0
                            clip: true

                            Loader {
                                anchors.fill: parent
                                active: bar.edgeFlow
                                sourceComponent: PanelDrop {
                                    atBottom: bar.atBottom
                                    flushLeft: zone.modelData === "left" && !bar.configuredMargin && bar.widthPercent === 100
                                    flushRight: zone.modelData === "right" && !bar.configuredMargin && bar.widthPercent === 100
                                }
                            }

                            PanelItems {
                                id: section
                                readonly property int padding: bar.edgeFlow ? 12 : bar.shape === "islands" || zone.center ? 5 : 0
                                items: bar.expanded ? bar.itemsFor(zone.modelData) : []
                                components: bar.entries
                                anchors.verticalCenter: parent.verticalCenter
                                x: zone.modelData === "right" ? parent.width - width - padding : padding
                                width: zone.modelData === "left" ? Math.min(implicitWidth, Math.max(0, parent.width - 2 * padding)) : implicitWidth
                                height: parent.height
                                stretchTitle: zone.modelData === "left"
                                spacing: Theme.spacing.xs
                            }
                        }
                    }
                }
            }
        }

        Component {
            id: compLyrics
            BarLyrics {
                id: lyrics
                atBottom: bar.atBottom
                maximumWidth: Math.min(260, Math.round(barBody.width * 0.17))
                onSettingsRequested: bars.settingsRequested("extensions")
                onPopupOpenChanged: bar.setPopup(lyrics, popupOpen)
                Component.onDestruction: bar.setPopup(lyrics, false)
            }
        }

        Component {
            id: compCpuCat
            CpuCat {
                id: cat
                atBottom: bar.atBottom
                onPopupOpenChanged: bar.setPopup(cat, popupOpen)
                Component.onDestruction: bar.setPopup(cat, false)
            }
        }

        Component {
            id: compLauncher
            TonalButton {
                symbol: "applications"
                implicitHeight: 28
                Accessible.name: Language.text("Приложения")
                onClicked: bars.overlayRequested("launcher", bar.modelData.name)
            }
        }

        Component {
            id: compControls
            TonalButton {
                symbol: Theme.amaterasu ? "" : "settings"
                text: Theme.amaterasu ? "天照" : ""
                font.family: Theme.amaterasu ? "Noto Sans CJK JP" : Theme.fontFamily
                quiet: Theme.amaterasu
                implicitHeight: 26
                Accessible.name: Language.text("Быстрые настройки")
                onClicked: bars.overlayRequested("controls", bar.modelData.name)
            }
        }

        Component {
            id: compWorkspaces
            WorkspaceStrip { workspaces: bar.screenWorkspaces }
        }

        Component {
            id: compBrightness
            LevelIndicator {
                label: Language.text("Яркость встроенного экрана")
                symbol: "sun"
                percent: ScreenBrightness.percent
                error: ScreenBrightness.error
                onAdjust: steps => {
                    if (steps > 0 || percent > 1)
                        ScreenBrightness.setPercent(percent + steps * 5);
                }
            }
        }

        Component {
            id: compVolume
            LevelIndicator {
                id: volumeIndicator
                readonly property var sink: Pipewire.defaultAudioSink
                readonly property var audio: sink?.audio

                label: Language.text("Громкость")
                symbol: audio?.muted || percent === 0 ? "mute" : "audio"
                percent: Pipewire.ready && audio ? audio.muted ? 0 : Math.round(audio.volume * 100) : -1
                Accessible.role: Accessible.Button
                Accessible.description: Language.text("Устройство вывода")
                Accessible.onPressAction: mixer.toggle()

                TapHandler { onTapped: mixer.toggle() }

                VolumeMixer {
                    id: mixer
                    button: volumeIndicator
                    atBottom: bar.atBottom
                    onEqualizerRequested: bars.settingsRequested("audio-equalizer")
                    onBluetoothRequested: bars.settingsRequested("bluetooth")
                    onVisibleChanged: bar.setPopup(mixer, visible)
                    Component.onDestruction: bar.setPopup(mixer, false)
                }

                PwObjectTracker { objects: volumeIndicator.sink ? [volumeIndicator.sink] : [] }

                onAdjust: steps => {
                    if (!audio)
                        return;
                    const current = audio.volume;
                    const next = current + steps * 0.05;
                    audio.volume = Math.max(0, Math.min(Math.max(1, current), next));
                    if (steps > 0 && audio.muted)
                        audio.muted = false;
                }
            }
        }

        Component {
            id: compWindowTitle
            Text {
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
                text: Compositor.focusedWindow ? Compositor.focusedWindow.title : ""
                color: Theme.textSecondary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize.md
                font.weight: Theme.fontWeight.medium
            }
        }

        Component {
            id: compBattery
            BatteryButton {
                id: batteryButton
                atBottom: bar.atBottom
                onPopupOpenChanged: bar.setPopup(batteryButton, popupOpen)
                Component.onDestruction: bar.setPopup(batteryButton, false)
            }
        }

        Component {
            id: compCodex
            AssistantUsageButton {
                id: codexButton
                provider: "codex"
                atBottom: bar.atBottom
                onPopupOpenChanged: bar.setPopup(codexButton, popupOpen)
                Component.onDestruction: bar.setPopup(codexButton, false)
            }
        }

        Component {
            id: compClaude
            AssistantUsageButton {
                id: claudeButton
                provider: "claude"
                atBottom: bar.atBottom
                onPopupOpenChanged: bar.setPopup(claudeButton, popupOpen)
                Component.onDestruction: bar.setPopup(claudeButton, false)
            }
        }

        Component {
            id: compScreenshot
            Button {
                id: screenshotButton
                implicitWidth: 32
                implicitHeight: 28
                padding: 0
                hoverEnabled: true
                Accessible.name: Language.text("Снимок области экрана")
                onClicked: {
                    PopupCoordinator.close();
                    Compositor.screenshotRegion();
                }
                contentItem: Item {
                    ShellIcon {
                        anchors.centerIn: parent
                        name: "screenshot"
                        size: 18
                        color: screenshotButton.hovered ? Theme.onAccentContainer : Theme.textPrimary
                    }
                }
                background: Rectangle {
                    radius: Theme.radius.full
                    color: screenshotButton.hovered ? Theme.accentContainer : Theme.surfaceVariant
                }
            }
        }

        Component {
            id: compWifi
            WirelessButton {
                id: wifiButton
                symbol: "connectivity"
                radioName: "Wi-Fi"
                atBottom: bar.atBottom
                radioOn: Networking.wifiEnabled
                canToggle: Networking.wifiHardwareEnabled
                panel: SettingsPages.NetworkPage { compact: true }
                onPasswordRequested: accessPoint => bars.wifiPasswordRequested(accessPoint, bar.modelData.name)
                onPopupOpenChanged: bar.setPopup(wifiButton, popupOpen)
                Component.onDestruction: bar.setPopup(wifiButton, false)
                onToggleRequested: Networking.wifiEnabled = !Networking.wifiEnabled
            }
        }

        Component {
            id: compBluetooth
            WirelessButton {
                id: bluetoothButton
                readonly property var adapter: Bluetooth.defaultAdapter
                symbol: "bluetooth"
                radioName: "Bluetooth"
                atBottom: bar.atBottom
                radioOn: adapter?.enabled ?? false
                canToggle: !!adapter
                panel: SettingsPages.BluetoothPage { compact: true }
                onPopupOpenChanged: bar.setPopup(bluetoothButton, popupOpen)
                Component.onDestruction: bar.setPopup(bluetoothButton, false)
                onToggleRequested: adapter.enabled = !adapter.enabled
            }
        }

        Component {
            id: compTray
            Tray {
                id: trayItem
                window: bar
                onPopupOpenChanged: bar.setPopup(trayItem, popupOpen)
                Component.onDestruction: bar.setPopup(trayItem, false)
            }
        }

        Component {
            id: compSystemMonitor
            SystemMonitor {}
        }

        Component {
            id: compMedia
            MediaWidget {}
        }

        Component {
            id: compClock
            CalendarButton {
                id: calendarButton
                onSettingsRequested: bars.settingsRequested("")
                now: clock.date
                atBottom: bar.atBottom
                mode: Config.splitClock ? "time" : "combined"
                onPopupOpenChanged: bar.setPopup(calendarButton, popupOpen)
                Component.onDestruction: bar.setPopup(calendarButton, false)
            }
        }

        Component {
            id: compDate
            CalendarButton {
                id: dateButton
                now: clock.date
                atBottom: bar.atBottom
                mode: "date"
                onSettingsRequested: bars.settingsRequested("")
                onPopupOpenChanged: bar.setPopup(dateButton, popupOpen)
                Component.onDestruction: bar.setPopup(dateButton, false)
            }
        }
    }
}

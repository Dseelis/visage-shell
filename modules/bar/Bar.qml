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
import "../../core/config/BarAppearance.js" as BarAppearance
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
        readonly property bool noPills: Theme.barStyle !== "pills"
        readonly property bool cleanBar: Theme.barStyle === "clean"
        readonly property int configuredMargin: Config.appearance.get("bar.margin", 0)
        readonly property int widthPercent: Config.appearance.get("bar.width", 100)
        readonly property string shape: BarAppearance.shape(Config.appearance.get("bar", {}))
        readonly property int backgroundOpacity: Config.appearance.get("bar.opacity", 95)
        readonly property color bodyColor: BarAppearance.color(Theme.surface, backgroundOpacity)
        readonly property color groupColor: BarAppearance.color(Theme.surfaceVariant, backgroundOpacity)
        readonly property bool hug: !edgeFlow && shape === "hug"
        readonly property bool floating: !edgeFlow && shape === "float"
        readonly property bool iiStyle: hug || floating
        readonly property int barHeight: Config.appearance.get("bar.height", 40)
        readonly property int groupPaddingV: edgeFlow ? 0 : barHeight <= 28 ? 1 : barHeight <= 34 ? 2 : 3
        readonly property int groupHeight: edgeFlow ? barHeight : Math.max(18, barHeight - 2 * groupPaddingV)
        readonly property int itemHeight: Math.max(16, Math.min(44, edgeFlow ? barHeight - 10 : groupHeight - (barHeight <= 30 ? 4 : 6)))
        readonly property real barScale: Math.max(0.7, Math.min(1.25, itemHeight / 28))
        readonly property int iconSize: Math.max(12, Math.round(16 * barScale))
        readonly property int fontSize: Math.max(10, Math.round(13 * barScale))
        readonly property int smallFontSize: Math.max(9, Math.round(12 * barScale))
        readonly property int itemPadding: Math.max(5, Math.round(9 * barScale))
        readonly property bool showSeparators: Config.appearance.get("bar.separators", false)
        readonly property int cornerRadius: Config.appearance.get("bar.radius", Theme.radius.lg)
        readonly property int hugCornerSize: hug && expanded ? Math.max(8, Math.min(cornerRadius, 28)) : 0
        readonly property int floatGap: floating && !configuredMargin ? 8 : configuredMargin
        readonly property int edgeMargin: automatic || edgeFlow || hug ? 0 : floatGap
        visible: !Config.appearance.get("bar.hiddenMonitors", []).includes(modelData.name)

        anchors { top: !bar.atBottom; bottom: bar.atBottom; left: true; right: true }
        margins { top: bar.atBottom ? 0 : bar.edgeMargin
            bottom: !bar.atBottom ? 0 : bar.edgeMargin
            left: bar.hug ? 0 : bar.floatGap; right: bar.hug ? 0 : bar.floatGap }
        exclusionMode: ExclusionMode.Ignore
        exclusiveZone: bar.automatic ? 0 : bar.barHeight + bar.edgeMargin
        implicitHeight: expanded ? bar.barHeight + bar.hugCornerSize : 3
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
            anchors.top: bar.atBottom ? undefined : parent.top
            anchors.bottom: bar.atBottom ? parent.bottom : undefined
            width: bar.hug ? parent.width : Math.round(parent.width * bar.widthPercent / 100)
            height: bar.expanded ? bar.barHeight : parent.height
            readonly property int inset: bar.iiStyle ? Theme.spacing.sm
                : bar.edgeFlow || bar.shape === "islands" ? 0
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
                visible: !bar.cleanBar && bar.shape !== "islands" && (!bar.edgeFlow || !bar.expanded)
                style: bar.shape
                fillColor: bar.bodyColor
                highlightColor: bar.groupColor
                cornerRadius: bar.cornerRadius
                atBottom: bar.atBottom
            }

            RowLayout {
                visible: bar.expanded
                anchors.fill: parent
                anchors.leftMargin: barBody.inset
                anchors.rightMargin: barBody.inset
                spacing: bar.edgeFlow ? 10 : bar.iiStyle ? 6 : Theme.spacing.xs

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
                            height: bar.groupHeight
                            anchors.verticalCenter: parent.verticalCenter
                            x: zone.modelData === "left" ? 0 : zone.width - width
                            radius: Math.min(height / 2, bar.iiStyle ? Math.max(8, bar.cornerRadius) : bar.cornerRadius)
                            color: bar.noPills || bar.edgeFlow ? "transparent"
                                : bar.shape === "islands" ? bar.bodyColor
                                : bar.iiStyle || zone.center ? bar.groupColor : "transparent"
                            gradient: !bar.noPills && !bar.edgeFlow && bar.shape === "islands" ? islandFill : null
                            Gradient {
                                id: islandFill
                                GradientStop { position: 0; color: bar.groupColor }
                                GradientStop { position: 1; color: bar.bodyColor }
                            }
                            border.width: !bar.noPills && bar.shape === "islands" && !bar.edgeFlow ? Theme.borderWidth : 0
                            border.color: Theme.border
                            visible: section.items.length > 0
                            clip: true
                            Behavior on color { ColorAnimation { duration: Theme.duration.normal } }
                            Behavior on radius {
                                NumberAnimation {
                                    duration: Theme.duration.normal
                                    easing.type: Easing.BezierSpline
                                    easing.bezierCurve: Theme.expressiveBezier
                                }
                            }

                            Loader {
                                anchors.fill: parent
                                active: bar.edgeFlow && !bar.noPills
                                sourceComponent: PanelDrop {
                                    atBottom: bar.atBottom
                                    fillColor: bar.bodyColor
                                    flushLeft: zone.modelData === "left" && !bar.configuredMargin && bar.widthPercent === 100
                                    flushRight: zone.modelData === "right" && !bar.configuredMargin && bar.widthPercent === 100
                                }
                            }

                            PanelItems {
                                id: section
                                readonly property int padding: bar.edgeFlow ? 12 : bar.iiStyle ? (bar.barHeight <= 30 ? 5 : 8) : bar.shape === "islands" || zone.center ? (bar.barHeight <= 30 ? 3 : 5) : 0
                                items: bar.expanded ? bar.itemsFor(zone.modelData) : []
                                components: bar.entries
                                anchors.verticalCenter: parent.verticalCenter
                                x: zone.modelData === "right" ? parent.width - width - padding : padding
                                width: zone.modelData === "left" ? Math.min(implicitWidth, Math.max(0, parent.width - 2 * padding)) : implicitWidth
                                height: parent.height
                                stretchTitle: zone.modelData === "left"
                                showSeparators: bar.showSeparators
                                separatorHeight: Math.max(10, Math.round(bar.itemHeight * 0.56))
                                spacing: bar.showSeparators ? (bar.barHeight <= 30 ? 4 : 6) : (bar.barHeight <= 30 ? 3 : Theme.spacing.xs)
                            }
                        }
                    }
                }
            }
        }

        Loader {
            id: hugCorners
            anchors.left: barBody.left
            anchors.right: barBody.right
            anchors.top: bar.atBottom ? undefined : barBody.bottom
            anchors.bottom: bar.atBottom ? barBody.top : undefined
            height: bar.hugCornerSize
            active: bar.hug && bar.expanded && bar.hugCornerSize > 0
            sourceComponent: Item {
                RoundCorner {
                    anchors.left: parent.left
                    anchors.top: bar.atBottom ? undefined : parent.top
                    anchors.bottom: bar.atBottom ? parent.bottom : undefined
                    implicitSize: bar.hugCornerSize
                    color: bar.bodyColor
                    corner: bar.atBottom ? RoundCorner.Corner.BottomLeft : RoundCorner.Corner.TopLeft
                }
                RoundCorner {
                    anchors.right: parent.right
                    anchors.top: bar.atBottom ? undefined : parent.top
                    anchors.bottom: bar.atBottom ? parent.bottom : undefined
                    implicitSize: bar.hugCornerSize
                    color: bar.bodyColor
                    corner: bar.atBottom ? RoundCorner.Corner.BottomRight : RoundCorner.Corner.TopRight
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
                itemHeight: bar.itemHeight
                onPopupOpenChanged: bar.setPopup(cat, popupOpen)
                Component.onDestruction: bar.setPopup(cat, false)
            }
        }

        Component {
            id: compLauncher
            TonalButton {
                symbol: "applications"
                quiet: !Theme.barItemPills
                iconSize: bar.iconSize
                implicitHeight: bar.itemHeight
                leftPadding: Math.max(5, Math.round(bar.itemPadding * 0.8))
                rightPadding: leftPadding
                Accessible.name: Language.text("Приложения")
                onClicked: bars.overlayRequested("launcher", bar.modelData.name)
            }
        }

        Component {
            id: compControls
            TonalButton {
                symbol: "controls"
                filled: true
                iconSize: bar.iconSize
                implicitHeight: bar.itemHeight
                leftPadding: Math.max(7, bar.itemPadding)
                rightPadding: leftPadding
                Accessible.name: Language.text("Центр управления")
                ToolTip.text: Language.text("Центр управления")
                TapHandler {
                    acceptedButtons: Qt.RightButton
                    onTapped: bars.settingsRequested("panel")
                }
                ToolTip.visible: hovered
                ToolTip.delay: 500
                onClicked: bars.overlayRequested("controls", bar.modelData.name)
            }
        }

        Component {
            id: compWorkspaces
            WorkspaceStrip {
                workspaces: bar.screenWorkspaces
                itemHeight: Math.min(bar.groupHeight - 2, bar.itemHeight + (bar.barHeight <= 30 ? 0 : 2))
                fontSize: bar.smallFontSize
            }
        }

        Component {
            id: compBrightness
            LevelIndicator {
                label: Language.text("Яркость встроенного экрана")
                symbol: "sun"
                itemHeight: bar.itemHeight
                iconSize: bar.iconSize
                fontSize: bar.smallFontSize
                horizontalPadding: Math.max(5, Math.round(bar.itemPadding * 0.78))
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
                itemHeight: bar.itemHeight
                iconSize: bar.iconSize
                fontSize: bar.smallFontSize
                horizontalPadding: Math.max(5, Math.round(bar.itemPadding * 0.78))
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
                font.pixelSize: bar.fontSize
                font.weight: Theme.fontWeight.medium
            }
        }

        Component {
            id: compBattery
            BatteryButton {
                id: batteryButton
                atBottom: bar.atBottom
                itemHeight: bar.itemHeight
                iconSize: Math.max(12, Math.round(18 * bar.barScale))
                fontSize: bar.smallFontSize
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
                itemHeight: bar.itemHeight
                fontSize: bar.smallFontSize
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
                itemHeight: bar.itemHeight
                fontSize: bar.smallFontSize
                onPopupOpenChanged: bar.setPopup(claudeButton, popupOpen)
                Component.onDestruction: bar.setPopup(claudeButton, false)
            }
        }

        Component {
            id: compScreenshot
            Button {
                id: screenshotButton
                implicitWidth: Math.max(22, bar.itemHeight + 4)
                implicitHeight: bar.itemHeight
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
                        size: bar.iconSize
                        color: screenshotButton.hovered ? Theme.onAccentContainer : Theme.textPrimary
                    }
                }
                background: Rectangle {
                    radius: Theme.radius.full
                    color: screenshotButton.hovered ? Theme.accentContainer : (Theme.barItemPills ? Theme.surfaceVariant : "transparent")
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
                itemHeight: bar.itemHeight
                iconSize: Math.max(12, Math.round(17 * bar.barScale))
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
                itemHeight: bar.itemHeight
                iconSize: Math.max(12, Math.round(17 * bar.barScale))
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
                itemHeight: Math.min(bar.groupHeight - 2, bar.itemHeight + (bar.barHeight <= 30 ? 0 : 2))
                iconSize: Math.max(12, Math.round(18 * bar.barScale))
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
                itemHeight: bar.itemHeight
                iconSize: Math.max(11, Math.round(15 * bar.barScale))
                fontSize: bar.fontSize
                dateFontSize: bar.smallFontSize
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
                itemHeight: bar.itemHeight
                iconSize: Math.max(11, Math.round(15 * bar.barScale))
                fontSize: bar.fontSize
                dateFontSize: bar.smallFontSize
                mode: "date"
                onSettingsRequested: bars.settingsRequested("")
                onPopupOpenChanged: bar.setPopup(dateButton, popupOpen)
                Component.onDestruction: bar.setPopup(dateButton, false)
            }
        }
    }
}

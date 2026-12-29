import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import qs.components
import qs.core.config
import qs.core.theme
import qs.core.utils
import "../ui"

ColumnLayout {
    id: root
    spacing: Theme.spacing.md
    property var system: null
    property string error: ""
    property bool foreground: false
    readonly property string profileName: Config.appearance.get("theme.amaterasu.name", "") || system?.hostname || "Visage Shell"
    readonly property string heroPath: Config.appearance.get("theme.amaterasu.hero", "")
    signal openPage(string page)
    Component.onCompleted: job.start(["system"])
    DesktopSettingsJob {
        id: job
        onSucceeded: result => root.system = result
        onFailed: message => root.error = message
    }
    SystemClock { id: clock; precision: SystemClock.Minutes }

    Rectangle {
        id: heroCard
        Layout.fillWidth: true
        implicitHeight: Math.max(Theme.amaterasu ? 228 : 148, heading.implicitHeight + 44)
        radius: Theme.radius.xl
        color: Theme.amaterasu ? "#241A19" : Theme.accentContainer
        clip: true

        Rectangle {
            id: heroMask
            anchors.fill: parent
            radius: heroCard.radius
            color: "black"
            layer.enabled: true
            visible: false
        }

        Item {
            id: heroMedia
            anchors.fill: parent
            visible: Theme.amaterasu
            layer.enabled: true
            layer.effect: MultiEffect {
                maskEnabled: true
                maskSource: heroMask
            }

            Image {
                anchors.fill: parent
                source: Theme.amaterasu ? "file://" + Quickshell.shellPath("assets/amaterasu.webp") : ""
                visible: customHero.status !== Image.Ready
                asynchronous: true
                fillMode: Image.PreserveAspectCrop
                horizontalAlignment: Image.AlignRight
            }

            Image {
                id: customHero
                anchors.fill: parent
                visible: status === Image.Ready
                source: {
                    if (!Theme.amaterasu || !root.heroPath)
                        return "";
                    const path = root.heroPath.startsWith("~/") ? Quickshell.env("HOME") + root.heroPath.slice(1) : root.heroPath;
                    return "file://" + path.split("/").map(encodeURIComponent).join("/");
                }
                asynchronous: true
                fillMode: Image.PreserveAspectCrop
                horizontalAlignment: Image.AlignRight
            }

            Rectangle {
                anchors.fill: parent
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0; color: "#ED1B1313" }
                    GradientStop { position: 0.53; color: "#B21B1313" }
                    GradientStop { position: 0.83; color: "#001B1313" }
                }
            }
        }

        RowLayout {
            anchors.fill: parent
            anchors.margins: Theme.spacing.xl
            ColumnLayout {
                id: heading
                Layout.fillWidth: true
                spacing: 3
                SettingText {
                    text: Theme.amaterasu ? root.profileName : "Visage Shell"
                    color: Theme.amaterasu ? "#F5E2C9" : Theme.onAccentContainer
                    font.family: Theme.headingFamily
                    font.pixelSize: Theme.fontSize.xxl * (Theme.amaterasu ? 2.2 : 1.4)
                    font.weight: Font.Medium
                    maximumLineCount: 1
                    elide: Text.ElideRight
                }
                SettingText {
                    text: ["v1.1 MARS", root.system?.os].filter(Boolean).join("   ·   ")
                    color: Theme.amaterasu ? "#E0BCAB" : Theme.onAccentContainer
                    font.family: Theme.amaterasu ? Theme.fontMono : Theme.fontFamily
                }
            }
            DialClock {
                visible: root.width > 370 && !Theme.amaterasu
                now: clock.date
                Layout.preferredWidth: 100
                Layout.preferredHeight: 100
            }
        }

        Rectangle {
            anchors.fill: parent
            visible: Theme.amaterasu
            radius: Theme.radius.xl
            color: "transparent"
            border.width: Theme.borderWidth
            border.color: "#91644F"
        }
    }

    Loader {
        Layout.fillWidth: true
        visible: active
        active: Theme.amaterasu && root.foreground
            && Config.appearance.get("theme.amaterasu.overviewVitals", true)
        sourceComponent: VitalsPanel {}
    }

    GridLayout {
        Layout.fillWidth: true
        columns: root.width > 400 ? 2 : 1
        columnSpacing: 6
        rowSpacing: 6
        Repeater {
            model: [
                { id: "monitors", icon: "system", title: Language.text("Мониторы") },
                { id: "audio", icon: "audio", title: Language.text("Звук") },
                { id: "network", icon: "connectivity", title: Language.text("Сеть") },
                { id: "appearance", icon: "appearance", title: Language.text("Оформление") }
            ]
            SettingButton {
                required property var modelData
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                implicitHeight: 56
                cornerRadius: Theme.radius.md
                symbol: modelData.icon
                textAlignment: Text.AlignLeft
                text: modelData.title
                onClicked: root.openPage(modelData.id)
            }
        }
    }

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: device.implicitHeight + 32
        radius: Theme.radius.lg
        color: Theme.surfaceVariant
        ColumnLayout {
            id: device
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 16 }
            spacing: 8
            SettingText {
                text: root.system?.device || root.error
                visible: !!text
                color: root.error ? Theme.error : Theme.textPrimary
                font.weight: Font.DemiBold
            }
            BatteryStatus { Layout.fillWidth: true }
        }
    }
}

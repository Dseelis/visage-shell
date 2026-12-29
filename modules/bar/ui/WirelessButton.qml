import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Controls.Material as MaterialStyle
import QtQuick.Layouts
import Quickshell
import qs.components
import qs.core.config
import qs.core.theme

Button {
    id: root
    required property string symbol
    required property string radioName
    required property bool radioOn
    required property Component panel
    property bool atBottom: false
    property bool canToggle: true
    property int itemHeight: 28
    property int iconSize: 17
    readonly property bool popupOpen: popup.visible
    signal toggleRequested()
    signal passwordRequested(var accessPoint)

    implicitWidth: Math.max(22, itemHeight + 4)
    implicitHeight: itemHeight
    padding: 0
    hoverEnabled: true
    Accessible.name: radioName
    Accessible.description: Language.text(radioOn ? "Включено" : "Выключено")
    onClicked: popup.toggle()

    TapHandler {
        acceptedButtons: Qt.RightButton
        enabled: root.canToggle
        onTapped: root.toggleRequested()
    }

    Connections {
        target: body.item
        ignoreUnknownSignals: true
        function onPasswordRequested(accessPoint) {
            popup.hidePopup();
            root.passwordRequested(accessPoint);
        }
    }

    background: Rectangle {
        radius: Theme.radius.full
        color: root.hovered || root.popupOpen ? Theme.accentContainer : Theme.surfaceVariant
        Behavior on color { ColorAnimation { duration: Theme.duration.fast } }
    }

    contentItem: Item {
        ShellIcon {
            anchors.centerIn: parent
            name: root.symbol
            size: root.iconSize
            color: root.radioOn ? Theme.primary : Theme.textTertiary
        }
        ShellIcon {
            anchors.centerIn: parent
            name: "slash"
            size: root.iconSize
            visible: !root.radioOn
            color: Theme.textSecondary
        }
    }

    BarPopup {
        id: popup
        animatedContent: card
        target: root
        atBottom: root.atBottom
        popupWidth: 330
        popupHeight: heading.implicitHeight + scroll.Layout.preferredHeight + 3 * Theme.spacing.md
        onVisibleChanged: if (visible) card.forceActiveFocus()

        Rectangle {
            id: card
            anchors.fill: parent
            MaterialStyle.Material.theme: Theme.isDark ? MaterialStyle.Material.Dark : MaterialStyle.Material.Light
            MaterialStyle.Material.accent: Theme.primary
            color: Theme.surface
            radius: Theme.radius.xl
            border.color: Theme.borderSubtle
            Keys.onEscapePressed: popup.visible = false

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: Theme.spacing.md
                spacing: Theme.spacing.md

                RowLayout {
                    id: heading
                    Layout.fillWidth: true
                    ShellIcon { name: root.symbol; color: Theme.primary }
                    Text {
                        Layout.fillWidth: true
                        text: root.radioName
                        color: Theme.textPrimary
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize.lg
                        font.weight: Font.DemiBold
                    }
                    Switch {
                        checked: root.radioOn
                        enabled: root.canToggle
                        Accessible.name: root.radioName
                        onToggled: root.toggleRequested()
                    }
                }

                ScrollView {
                    id: scroll
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.preferredHeight: Math.min(360, Math.max(52, body.item?.implicitHeight ?? 52))
                    contentWidth: availableWidth
                    ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
                    clip: true

                    Loader {
                        id: body
                        width: scroll.availableWidth
                        active: popup.visible
                        sourceComponent: root.panel
                    }
                }
            }
        }
    }
}

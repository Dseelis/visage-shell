import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import qs.components
import Quickshell
import qs.core.config
import qs.core.theme

Button {
    id: root
    readonly property bool popupOpen: calendar.visible

    required property date now
    property bool atBottom: false
    property string mode: "combined"
    readonly property bool showTime: mode !== "date"
    readonly property bool showDate: mode !== "time"
    signal settingsRequested()
    readonly property var calendarLocale: Qt.locale(Language.code)

    text: root.now.toLocaleString(root.calendarLocale, showDate && showTime ? "ddd d MMM  ·  HH:mm"
        : showDate ? "ddd d MMM" : "HH:mm")
    Accessible.description: Language.text("Календарь")
    implicitHeight: 28
    horizontalPadding: 10
    onClicked: {
        if (!calendar.visible)
            panel.month = new Date(now.getFullYear(), now.getMonth(), 1);
        calendar.toggle();
    }

    contentItem: RowLayout {
        spacing: 8
        ShellIcon { visible: root.showTime && !Theme.amaterasu; name: "clock"; size: 15; color: Theme.textSecondary }
        Text {
            visible: root.showTime
            text: root.now.toLocaleTimeString(root.calendarLocale, "HH:mm")
            color: Theme.textPrimary
            font.family: Theme.amaterasu ? Theme.fontMono : Theme.fontFamily
            font.pixelSize: Theme.fontSize.md
            font.weight: Font.DemiBold
        }
        Rectangle { visible: root.showDate && root.showTime; implicitWidth: 1; implicitHeight: 12; color: Theme.borderStrong }
        Text {
            visible: root.showDate
            text: root.now.toLocaleDateString(root.calendarLocale, "ddd d MMM")
            color: Theme.textSecondary
            font.family: Theme.amaterasu ? Theme.fontMono : Theme.fontFamily
            font.pixelSize: Theme.fontSize.sm
        }
    }

    background: Rectangle {
        radius: Theme.radius.full
        color: calendar.visible || root.hovered ? Theme.accentContainer
            : Theme.amaterasu ? "transparent" : Theme.surfaceVariant
    }

    BarPopup {
        id: calendar
        animatedContent: panel
        target: root
        atBottom: root.atBottom
        popupWidth: panel.implicitWidth
        popupHeight: panel.implicitHeight
        visible: false

        CalendarPanel {
            id: panel
            anchors.fill: parent
            now: root.now
            controlsActive: calendar.visible
            onDismissed: calendar.visible = false
            onSettingsRequested: {
                calendar.visible = false;
                root.settingsRequested();
            }
        }
    }
}

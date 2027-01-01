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
    property int itemHeight: 28
    property int iconSize: 15
    property int fontSize: Theme.fontSize.md
    property int dateFontSize: Theme.fontSize.sm
    readonly property bool showTime: mode !== "date"
    readonly property bool showDate: mode !== "time"
    signal settingsRequested()
    readonly property var calendarLocale: Qt.locale(Language.code)

    text: root.now.toLocaleString(root.calendarLocale, showDate && showTime ? "ddd d MMM  ·  HH:mm"
        : showDate ? "ddd d MMM" : "HH:mm")
    Accessible.description: Language.text("Календарь")
    implicitHeight: itemHeight
    horizontalPadding: Math.max(6, Math.round(itemHeight * 0.34))
    verticalPadding: 0
    onClicked: {
        if (!calendar.visible)
            panel.month = new Date(now.getFullYear(), now.getMonth(), 1);
        calendar.toggle();
    }

    contentItem: RowLayout {
        spacing: root.itemHeight <= 22 ? 5 : 8
        ShellIcon { visible: root.showTime && !Theme.visageStyle; name: "clock"; size: root.iconSize; color: Theme.textSecondary }
        Text {
            visible: root.showTime
            text: root.now.toLocaleTimeString(root.calendarLocale, "HH:mm")
            color: Theme.textPrimary
            font.family: Theme.visageStyle ? Theme.fontMono : Theme.fontFamily
            font.pixelSize: root.fontSize
            font.weight: Font.DemiBold
        }
        Rectangle { visible: root.showDate && root.showTime; implicitWidth: 1; implicitHeight: Math.max(8, Math.round(root.itemHeight * 0.43)); color: Theme.borderStrong }
        Text {
            visible: root.showDate
            text: root.now.toLocaleDateString(root.calendarLocale, "ddd d MMM")
            color: Theme.textSecondary
            font.family: Theme.visageStyle ? Theme.fontMono : Theme.fontFamily
            font.pixelSize: root.dateFontSize
        }
    }

    background: Rectangle {
        radius: Theme.radius.full
        color: calendar.visible || root.hovered ? Theme.accentContainer
            : Theme.barItemPills ? Theme.surfaceVariant : "transparent"
        Behavior on color { ColorAnimation { duration: Theme.duration.fast } }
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

import QtQuick
import qs.core.config
import qs.core.theme

Rectangle {
    id: root

    required property var workspace
    signal focusRequested
    readonly property bool useKanji: Config.appearance.get("bar.workspaceKanji", false)
    readonly property string workspaceLabel: {
        const name = workspace.name ?? "";
        const managed = /^visage-(\d+)$/.exec(name);
        if (name && !managed)
            return name;
        const number = managed ? managed[1] : String(workspace.idx);
        return useKanji ? kanjiNumber(number) : number;
    }

    function kanjiNumber(value) {
        const number = Number(value);
        if (!Number.isInteger(number) || number < 0 || number > 9999)
            return value;
        const digits = "零一二三四五六七八九";
        if (number < 10)
            return digits[number];

        let result = "";
        for (const [place, unit] of [[1000, "千"], [100, "百"], [10, "十"], [1, ""]]) {
            const digit = Math.floor(number / place) % 10;
            if (digit > 0)
                result += (digit === 1 && place > 1 ? "" : digits[digit]) + unit;
        }
        return result;
    }

    implicitWidth: workspace.is_active ? Math.max(38, label.implicitWidth + Theme.spacing.lg) : Math.max(22, label.implicitWidth + Theme.spacing.md)
    implicitHeight: 26
    Accessible.role: Accessible.Button
    Accessible.name: workspaceLabel
    Accessible.onPressAction: root.focusRequested()
    radius: Theme.radius.full

    color: workspace.is_active ? Theme.primary : mouse.containsMouse ? Theme.interactiveHover : "transparent"
    border.width: workspace.is_focused && !workspace.is_active ? Theme.borderWidth : 0
    border.color: Theme.accent

    Behavior on implicitWidth {
        NumberAnimation {
            duration: Theme.duration.fast
            easing.type: Theme.easing
        }
    }
    Behavior on color {
        ColorAnimation {
            duration: Theme.duration.fast
            easing.type: Theme.easing
        }
    }

    Text {
        id: label
        anchors.centerIn: parent
        text: root.workspaceLabel
        color: root.workspace.is_active ? Theme.onPrimary : root.workspace.is_urgent ? Theme.error : Theme.textSecondary
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSize.sm
        font.weight: root.workspace.is_active ? Theme.fontWeight.bold : Theme.fontWeight.medium
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.focusRequested()
    }
}

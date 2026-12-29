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

    property int itemHeight: 26
    property int fontSize: Theme.fontSize.sm
    implicitWidth: workspace.is_active
        ? Math.max(Math.round(itemHeight * 1.45), label.implicitWidth + Math.round(Theme.spacing.lg * Math.min(1, itemHeight / 26)))
        : Math.max(Math.round(itemHeight * 0.85), label.implicitWidth + Math.round(Theme.spacing.md * Math.min(1, itemHeight / 26)))
    implicitHeight: itemHeight
    Accessible.role: Accessible.Button
    Accessible.name: workspaceLabel
    Accessible.onPressAction: root.focusRequested()
    radius: Theme.radius.full

    color: workspace.is_active ? Theme.primary : mouse.containsMouse ? Theme.interactiveHover : "transparent"
    border.width: workspace.is_focused && !workspace.is_active ? Theme.borderWidth : 0
    border.color: Theme.accent

    Behavior on implicitWidth {
        NumberAnimation {
            duration: Theme.duration.normal
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theme.expressiveBezier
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
        font.pixelSize: root.fontSize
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

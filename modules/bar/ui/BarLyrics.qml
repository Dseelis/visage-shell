import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.components
import qs.core.config
import qs.core.services
import qs.core.theme

Rectangle {
    id: root

    required property bool atBottom
    required property int maximumWidth
    signal settingsRequested()
    readonly property bool hasItems: BarLyricsService.lines.some(line => !!line.text) && maximumWidth >= 70
    readonly property bool popupOpen: menu.visible
    readonly property var player: BarLyricsService.player
    readonly property var line: BarLyricsService.current
    readonly property string lyrics: line?.text || "…"
    readonly property string sung: {
        if (!line?.words.length)
            return lyrics;
        let prefix = "";
        for (const [time, word] of line.words) {
            if (time > BarLyricsService.position)
                break;
            prefix += word;
        }
        return prefix;
    }
    property real scrollX: 0

    implicitHeight: 28
    implicitWidth: Math.min(maximumWidth, 30 + Math.ceil(BarLyricsService.lines.reduce(
        (longest, line) => Math.max(longest, metrics.advanceWidth(line.text)), metrics.advanceWidth("…"))))
    radius: Theme.amaterasu ? 5 : Theme.radius.full
    color: hit.containsMouse || menu.visible ? Theme.interactiveHover : "transparent"

    Accessible.role: Accessible.Button
    Accessible.name: Language.text("Лирика в баре")
    Accessible.description: lyrics
    Accessible.onPressAction: root.settingsRequested()

    FontMetrics {
        id: metrics
        font: lineText.font
    }

    Text {
        id: note
        anchors { left: parent.left; leftMargin: 7; verticalCenter: parent.verticalCenter }
        text: "♫"
        color: Theme.primary
        font.pixelSize: Theme.fontSize.md
    }

    Item {
        id: viewport
        anchors { left: note.right; right: parent.right; verticalCenter: parent.verticalCenter }
        anchors.leftMargin: 5
        anchors.rightMargin: 6
        height: lineText.implicitHeight
        clip: true
        readonly property real overflow: Math.max(0, lineText.implicitWidth - width)

        onOverflowChanged: Qt.callLater(root.restartGlide)

        Text {
            id: lineText
            x: -root.scrollX
            text: root.lyrics
            color: root.line?.words.length ? Theme.textSecondary : Theme.textPrimary
            textFormat: Text.PlainText
            font.family: Theme.amaterasu ? Theme.fontMono : Theme.fontFamily
            font.pixelSize: Theme.fontSize.sm
            font.weight: Font.Medium
        }

        Item {
            x: lineText.x
            height: parent.height
            width: root.sung === root.lyrics ? lineText.implicitWidth : Math.ceil(metrics.advanceWidth(root.sung))
            visible: !!root.line?.words.length
            clip: true
            Text {
                text: lineText.text
                font: lineText.font
                textFormat: Text.PlainText
                color: Theme.primary
            }
        }
    }

    function restartGlide() {
        glide.stop();
        scrollX = 0;
        if (Theme.fullMotion && viewport.overflow > 1)
            glide.start();
    }

    onLyricsChanged: Qt.callLater(root.restartGlide)
    onHasItemsChanged: {
        if (!hasItems)
            menu?.hidePopup();
    }
    Component.onCompleted: Qt.callLater(root.restartGlide)

    SequentialAnimation {
        id: glide
        PauseAnimation { duration: 700 }
        NumberAnimation {
            target: root
            property: "scrollX"
            to: viewport.overflow
            duration: Math.max(350, Math.round(viewport.overflow * 24))
        }
    }

    MouseArea {
        id: hit
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onClicked: event => {
            if (event.button === Qt.LeftButton)
                root.settingsRequested();
            else if (event.button === Qt.RightButton)
                menu.toggle();
            else if (root.player?.canTogglePlaying)
                root.player.togglePlaying();
        }
    }

    BarPopup {
        id: menu
        animatedContent: surface
        target: root
        atBottom: root.atBottom
        alignLeft: true
        gap: 6
        popupWidth: Math.max(172, actions.implicitWidth + 16)
        popupHeight: actions.implicitHeight + 16

        Rectangle {
            id: surface
            anchors.fill: parent
            color: Theme.surface
            radius: Theme.radius.md
            border.color: Theme.border
            border.width: Theme.borderWidth
            focus: true
            Keys.onEscapePressed: menu.hidePopup()

            ColumnLayout {
                id: actions
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 8 }
                TonalButton {
                    Layout.fillWidth: true
                    text: Language.text("Предыдущий трек")
                    enabled: !!root.player?.canGoPrevious
                    onClicked: {
                        menu.hidePopup();
                        root.player?.previous();
                    }
                }
                TonalButton {
                    Layout.fillWidth: true
                    text: Language.text(root.player?.isPlaying ? "Пауза" : "Воспроизвести")
                    enabled: !!root.player?.canTogglePlaying
                    onClicked: {
                        menu.hidePopup();
                        root.player?.togglePlaying();
                    }
                }
                TonalButton {
                    Layout.fillWidth: true
                    text: Language.text("Следующий трек")
                    enabled: !!root.player?.canGoNext
                    onClicked: {
                        menu.hidePopup();
                        root.player?.next();
                    }
                }
            }
        }
    }
}

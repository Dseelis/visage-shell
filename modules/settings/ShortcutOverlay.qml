import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.components
import qs.core.config
import qs.core.theme
import "ui"

OverlayWindow {
    id: root

    property var shortcuts: []
    property bool failed: false

    function displayKey(key) {
        return key.replace(/Backslash$/i, "\\");
    }

    Process {
        command: ["/usr/bin/python3", Quickshell.shellDir + "/tools/niri-shortcuts.py"]
        running: true
        stdout: StdioCollector { id: result }
        onExited: code => {
            try {
                if (code !== 0)
                    throw new Error();
                root.shortcuts = JSON.parse(result.text);
            } catch (error) {
                root.failed = true;
            }
        }
    }

    Rectangle {
        anchors.centerIn: parent
        width: Math.min(710, (root.screen?.width ?? 760) - 36)
        height: Math.min(620, (root.screen?.height ?? 660) - 48)
        radius: Theme.radius.xl
        color: Theme.surface
        border.color: Theme.borderSubtle

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Theme.spacing.lg
            spacing: Theme.spacing.md

            RowLayout {
                Layout.fillWidth: true
                Text {
                    Layout.fillWidth: true
                    text: Language.text("Сочетания клавиш")
                    color: Theme.textPrimary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize.xl
                    font.weight: Font.DemiBold
                }
                TonalButton {
                    symbol: "close"
                    quiet: true
                    Accessible.name: Language.text("Закрыть")
                    onClicked: root.closeRequested()
                }
            }

            VisageTextField {
                id: search
                Layout.fillWidth: true
                focus: true
                placeholderText: Language.text("Поиск")
            }

            Text {
                visible: root.failed
                text: Language.text("Не удалось прочитать сочетания клавиш")
                color: Theme.error
                font.family: Theme.fontFamily
            }

            ListView {
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: 3
                model: root.shortcuts.filter(item => [item.key, root.displayKey(item.key), item.title, item.action]
                    .some(value => value.toLowerCase().includes(search.text.trim().toLowerCase())))
                ScrollBar.vertical: ScrollBar {}

                delegate: Rectangle {
                    id: row
                    required property var modelData
                    required property int index
                    width: ListView.view.width
                    height: Math.max(34, details.implicitHeight + 12)
                    radius: Theme.radius.md
                    color: index % 2 ? "transparent" : Theme.surfaceVariant

                    RowLayout {
                        id: details
                        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 10 }
                        spacing: 12
                        Text {
                            Layout.preferredWidth: Math.min(row.width * 0.34, 200)
                            text: root.displayKey(row.modelData.key)
                            color: Theme.primary
                            textFormat: Text.PlainText
                            font.family: Theme.fontMono
                            font.pixelSize: Theme.fontSize.sm
                            wrapMode: Text.WrapAnywhere
                        }
                        Text {
                            Layout.fillWidth: true
                            text: row.modelData.title
                            color: Theme.textPrimary
                            textFormat: Text.PlainText
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize.md
                            wrapMode: Text.Wrap
                        }
                    }
                }
            }
        }
    }
}

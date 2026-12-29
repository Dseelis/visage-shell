import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.components
import qs.core.config
import qs.core.theme

Button {
    id: root

    required property string provider
    property bool atBottom: false
    property int itemHeight: 28
    property int fontSize: Theme.fontSize.sm
    readonly property bool popupOpen: popup.visible
    property var usage: null
    property bool readError: false
    readonly property string providerName: provider === "codex" ? "Codex" : "Claude"
    readonly property var shortLimit: !readError ? usage?.limits?.[0] : null

    text: providerName + " · " + (shortLimit ? number(Math.round(shortLimit.remaining)) + "%" : "—")
    Accessible.description: Language.text("Расход токенов")
    implicitHeight: itemHeight
    horizontalPadding: Math.max(6, Math.round(itemHeight * 0.34))
    verticalPadding: 0
    hoverEnabled: true
    onClicked: popup.toggle()

    function number(value) {
        return Number(value).toLocaleString(Qt.locale(Language.code), "f", 0);
    }

    function windowLabel(minutes) {
        if (minutes >= 43200)
            return Language.text("30 дней");
        if (minutes === 10080)
            return Language.text("7 дней");
        return Math.round(minutes / 60) + Language.text(" ч");
    }

    function refresh() {
        if (!reader.running)
            reader.running = true;
    }

    contentItem: Text {
        text: root.text
        color: root.hovered || root.popupOpen ? Theme.onAccentContainer : Theme.textPrimary
        font.family: Theme.fontFamily
        font.pixelSize: root.fontSize
        font.weight: Font.Medium
        verticalAlignment: Text.AlignVCenter
    }

    background: Rectangle {
        radius: Theme.radius.full
        color: root.hovered || root.popupOpen ? Theme.accentContainer : Theme.surfaceVariant
    }

    Process {
        id: reader
        command: ["/usr/bin/python3", Quickshell.shellDir + "/tools/assistant-usage.py", root.provider]
        stdout: StdioCollector { id: output }
        onExited: code => {
            try {
                if (code !== 0)
                    throw new Error();
                root.usage = JSON.parse(output.text);
                root.readError = false;
            } catch (error) {
                root.readError = true;
            }
        }
    }

    Component.onCompleted: refresh()
    Timer {
        interval: popup.visible ? 30000 : 60000
        repeat: true
        running: true
        onTriggered: root.refresh()
    }

    BarPopup {
        id: popup
        animatedContent: card
        target: root
        atBottom: root.atBottom
        popupWidth: 304
        popupHeight: card.implicitHeight
        visible: false
        onVisibleChanged: {
            if (visible) {
                card.forceActiveFocus();
                root.refresh();
            }
        }

        Rectangle {
            id: card
            anchors.fill: parent
            implicitHeight: details.implicitHeight + 2 * Theme.spacing.lg
            radius: Theme.radius.xl
            color: Theme.surface
            border.width: Theme.borderWidth
            border.color: Theme.borderSubtle
            Keys.onEscapePressed: popup.visible = false

            ColumnLayout {
                id: details
                anchors { top: parent.top; left: parent.left; right: parent.right; margins: Theme.spacing.lg }
                spacing: Theme.spacing.sm

                Text {
                    text: root.providerName + " · " + Language.text("Токены за сегодня")
                    color: Theme.textPrimary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize.md
                    font.weight: Font.DemiBold
                }

                Text {
                    Layout.fillWidth: true
                    visible: root.readError || !root.usage?.available
                    text: root.readError ? Language.text("Не удалось прочитать расход токенов")
                        : !root.usage ? Language.text("Загрузка…")
                        : Language.text("В локальных сессиях за сегодня нет данных")
                    color: root.readError ? Theme.error : Theme.textSecondary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize.sm
                    wrapMode: Text.WordWrap
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    visible: !!root.usage?.available
                    spacing: Theme.spacing.sm

                    Text {
                        text: root.number(root.usage?.tokens ?? 0)
                        color: Theme.textPrimary
                        font.family: Theme.fontMono
                        font.pixelSize: Theme.fontSize.xxl
                        font.weight: Font.DemiBold
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 9
                        radius: Theme.radius.full
                        color: Theme.surfaceVariant

                        Row {
                            anchors.fill: parent
                            Repeater {
                                model: [
                                    { value: root.usage?.input ?? 0, color: Theme.primary },
                                    { value: root.usage?.cached ?? 0, color: Theme.accent },
                                    { value: root.usage?.output ?? 0, color: Theme.success }
                                ]
                                Rectangle {
                                    required property var modelData
                                    width: parent.width * modelData.value / Math.max(1, root.usage?.tokens ?? 0)
                                    height: parent.height
                                    color: modelData.color
                                }
                            }
                        }
                    }

                    Repeater {
                        model: [
                            { label: Language.text("Вход"), value: root.usage?.input ?? 0, color: Theme.primary },
                            { label: Language.text("Из кэша"), value: root.usage?.cached ?? 0, color: Theme.accent },
                            { label: Language.text("Выход"), value: root.usage?.output ?? 0, color: Theme.success }
                        ]
                        RowLayout {
                            required property var modelData
                            Layout.fillWidth: true
                            Rectangle { implicitWidth: 7; implicitHeight: 7; radius: 4; color: modelData.color }
                            Text {
                                Layout.fillWidth: true
                                text: modelData.label
                                color: Theme.textSecondary
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSize.sm
                            }
                            Text {
                                text: root.number(modelData.value)
                                color: Theme.textPrimary
                                font.family: Theme.fontMono
                                font.pixelSize: Theme.fontSize.sm
                            }
                        }
                    }
                }

                Repeater {
                    model: root.usage?.limits ?? []
                    ColumnLayout {
                        required property var modelData
                        Layout.fillWidth: true

                        Text {
                            text: root.windowLabel(modelData.minutes) + " · " + Language.text("Осталось") + " "
                                + root.number(Math.round(modelData.remaining)) + "%"
                            color: Theme.textSecondary
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize.sm
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: 6
                            radius: Theme.radius.full
                            color: Theme.surfaceVariant
                            Rectangle {
                                width: parent.width * modelData.remaining / 100
                                height: parent.height
                                radius: Math.min(height, width) / 2
                                color: modelData.remaining <= 10 ? Theme.warning : Theme.primary
                            }
                        }
                    }
                }
                Text {
                    visible: !!root.usage && !root.usage.limits.length
                    text: Language.text("Нет данных о лимитах")
                    color: Theme.textTertiary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize.sm
                }
            }
        }
    }
}

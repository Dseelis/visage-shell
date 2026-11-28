import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Material
import "../ui"
import qs.core.utils
import qs.core.config
import qs.core.theme
import qs.core.compositor

ColumnLayout {
    id: root
    spacing: Theme.spacing.lg
    property string section: "all"

    readonly property var windowRules: Config.appearance.get("windows.rules", [])

    property string ruleError: ""

    DesktopSettingsJob {
        id: rulesJob
        script: ""
        onSucceeded: () => root.ruleError = ""
        onFailed: message => root.ruleError = message
    }

    function setAppWidth(appId, prop) {
        const id = String(appId).trim();
        if (!id)
            return;
        const copy = windowRules.slice().filter(r => r.appId !== id);
        copy.push({ appId: id, proportion: prop });
        rulesJob.start(["window-rules", JSON.stringify(copy)]);
    }

    function removeAppRule(appId) {
        const copy = windowRules.slice().filter(r => r.appId !== appId);
        rulesJob.start(["window-rules", JSON.stringify(copy)]);
    }

    SettingText { visible: root.section !== "panel" && !!root.ruleError; text: root.ruleError; color: Theme.error }

    PanelOptions { Layout.fillWidth: true; visible: root.section !== "windows" }

    // 2. Ширина окна для каждого приложения
    Rectangle {
        visible: root.section !== "panel"
        Layout.fillWidth: true
        implicitHeight: winCol.implicitHeight + Theme.spacing.lg * 2
        radius: Theme.radius.md
        color: Theme.surfaceVariant
        border.width: Theme.borderWidth
        border.color: Theme.borderSubtle

        ColumnLayout {
            id: winCol
            anchors {
                top: parent.top
                left: parent.left
                right: parent.right
                margins: Theme.spacing.lg
            }
            spacing: Theme.spacing.md

            Text {
                text: Language.text("Ширина окна по умолчанию для приложений")
                color: Theme.textPrimary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize.md
                font.weight: Theme.fontWeight.medium
            }

            // Добавление правила
            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spacing.sm

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 36
                    radius: Theme.radius.sm
                    color: Theme.surface
                    border.width: Theme.borderWidth
                    border.color: appIdInput.activeFocus ? Theme.borderFocus : Theme.borderSubtle

                    TextInput {
                        id: appIdInput
                        anchors.fill: parent
                        anchors.leftMargin: Theme.spacing.md
                        anchors.rightMargin: Theme.spacing.md
                        verticalAlignment: TextInput.AlignVCenter
                        color: Theme.textPrimary
                        font.family: Theme.fontMono
                        font.pixelSize: Theme.fontSize.sm
                        clip: true

                        Text {
                            anchors.fill: parent
                            verticalAlignment: TextInput.AlignVCenter
                            text: Language.text("app-id (напр. zen, Alacritty)")
                            color: Theme.textTertiary
                            font.family: Theme.fontMono
                            font.pixelSize: Theme.fontSize.sm
                            visible: appIdInput.text.length === 0
                        }
                    }
                }

                Repeater {
                    model: [
                        { label: "50%", val: 0.5 },
                        { label: "66%", val: 0.66 },
                        { label: "100%", val: 1.0 }
                    ]
                    delegate: Rectangle {
                        required property var modelData
                        implicitWidth: 48
                        implicitHeight: 36
                        radius: Theme.radius.full
                        color: addWMouse.containsMouse ? Theme.accentHover : Theme.accent

                        Text {
                            anchors.centerIn: parent
                            text: modelData.label
                            color: Theme.onAccent
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize.xs
                            font.weight: Theme.fontWeight.medium
                        }
                        MouseArea {
                            id: addWMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                root.setAppWidth(appIdInput.text, modelData.val);
                                appIdInput.text = "";
                            }
                        }
                    }
                }
            }

            // Быстрый выбор из открытых окон
            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spacing.xs
                visible: Compositor.windows.length > 0

                Text {
                    text: Language.text("Открытые:")
                    color: Theme.textTertiary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize.xs
                }

                Repeater {
                    model: {
                        const seen = {};
                        const list = [];
                        for (const w of Compositor.windows) {
                            if (w.app_id && !seen[w.app_id] && list.length < 4) {
                                seen[w.app_id] = true;
                                list.push(w.app_id);
                            }
                        }
                        return list;
                    }
                    delegate: Rectangle {
                        required property string modelData
                        implicitWidth: chipTxt.implicitWidth + Theme.spacing.md
                        implicitHeight: 24
                        radius: Theme.radius.full
                        color: chipMouse.containsMouse ? Theme.interactiveHover : Theme.surface
                        border.width: Theme.borderWidth
                        border.color: Theme.borderSubtle

                        Text {
                            id: chipTxt
                            anchors.centerIn: parent
                            text: modelData
                            color: Theme.textSecondary
                            font.family: Theme.fontMono
                            font.pixelSize: Theme.fontSize.xs
                        }
                        MouseArea {
                            id: chipMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: appIdInput.text = modelData
                        }
                    }
                }
            }

            // Существующие правила
            Repeater {
                model: root.windowRules
                delegate: Rectangle {
                    required property var modelData

                    Layout.fillWidth: true
                    implicitHeight: 40
                    radius: Theme.radius.sm
                    color: Theme.surface
                    border.width: Theme.borderWidth
                    border.color: Theme.borderSubtle

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Theme.spacing.md
                        anchors.rightMargin: Theme.spacing.sm
                        spacing: Theme.spacing.sm

                        Text {
                            Layout.fillWidth: true
                            text: modelData.appId
                            color: Theme.textPrimary
                            font.family: Theme.fontMono
                            font.pixelSize: Theme.fontSize.sm
                            elide: Text.ElideRight
                        }

                        Repeater {
                            model: [0.33, 0.5, 0.66, 0.75, 1.0]
                            delegate: Rectangle {
                                required property real modelData
                                readonly property bool active: Math.abs(parent.parent.modelData.proportion - modelData) < 0.02

                                implicitWidth: 42
                                implicitHeight: 26
                                radius: Theme.radius.full
                                color: active ? Theme.accentContainer : Theme.surfaceVariant
                                border.width: Theme.borderWidth
                                border.color: active ? Theme.accent : Theme.borderSubtle

                                Text {
                                    anchors.centerIn: parent
                                    text: Math.round(modelData * 100) + "%"
                                    color: active ? Theme.onAccentContainer : Theme.textSecondary
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSize.xs
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.setAppWidth(parent.parent.parent.modelData.appId, modelData)
                                }
                            }
                        }

                        Rectangle {
                            implicitWidth: 26
                            implicitHeight: 26
                            radius: Theme.radius.full
                            color: delMouse.containsMouse ? Qt.rgba(Theme.error.r, Theme.error.g, Theme.error.b, 0.16) : "transparent"
                            Text { anchors.centerIn: parent; text: "✕"; color: Theme.error; font.pixelSize: 11 }
                            MouseArea {
                                id: delMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.removeAppRule(parent.parent.modelData.appId)
                            }
                        }
                    }
                }
            }
        }
    }
}

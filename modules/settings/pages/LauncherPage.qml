import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.core.config
import qs.core.theme
import "../ui"

ColumnLayout {
    id: root
    spacing: Theme.spacing.md

    readonly property var pinned: Config.appearance.get("launcher.pinned", [])
    readonly property var availableApps: DesktopEntries.applications.values.filter(
        app => !app.noDisplay && !root.pinned.includes(app.id))

    function iconForId(appId) {
        const entry = DesktopEntries.byId(appId);
        if (entry?.icon) {
            const ic = String(entry.icon);
            return ic.startsWith("/") ? "file://" + ic : Quickshell.iconPath(ic, true);
        }
        return Quickshell.iconPath("application-x-executable", true);
    }

    function movePinned(index, delta) {
        const next = index + delta;
        if (next < 0 || next >= pinned.length)
            return;
        const copy = pinned.slice();
        const item = copy.splice(index, 1)[0];
        copy.splice(next, 0, item);
        Config.appearance.set("launcher.pinned", copy);
    }

    // Card: Add pinned app
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: addRow.implicitHeight + Theme.spacing.lg * 2
        radius: Theme.radius.lg
        color: Theme.surfaceVariant
        border.width: Theme.borderWidth
        border.color: Theme.borderSubtle

        ColumnLayout {
            id: addRow
            anchors { top: parent.top; left: parent.left; right: parent.right; margins: Theme.spacing.lg }
            spacing: Theme.spacing.sm

            Text {
                text: Language.text("Закрепить приложение")
                color: Theme.textPrimary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize.md
                font.weight: Font.DemiBold
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spacing.sm

                VisageComboBox {
                    id: picker
                    Layout.fillWidth: true
                    model: root.availableApps
                    textRole: "name"
                }

                SettingButton {
                    text: Language.text("Закрепить")
                    filled: true
                    enabled: picker.currentIndex >= 0 && picker.model.length > 0
                    onClicked: Config.appearance.set("launcher.pinned", root.pinned.concat(picker.model[picker.currentIndex].id))
                }
            }
        }
    }

    // Card: Pinned apps list with icons and reordering
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: listCol.implicitHeight + Theme.spacing.lg * 2
        radius: Theme.radius.lg
        color: Theme.surfaceVariant
        border.width: Theme.borderWidth
        border.color: Theme.borderSubtle

        ColumnLayout {
            id: listCol
            anchors { top: parent.top; left: parent.left; right: parent.right; margins: Theme.spacing.lg }
            spacing: Theme.spacing.sm

            Text {
                text: Language.text("Закреплённые приложения") + (root.pinned.length > 0 ? " · " + root.pinned.length : "")
                color: Theme.textPrimary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize.md
                font.weight: Font.DemiBold
            }

            SettingText {
                visible: root.pinned.length === 0
                text: Language.text("Нет закреплённых приложений.")
            }

            Repeater {
                model: root.pinned

                Rectangle {
                    id: row
                    required property string modelData
                    required property int index

                    Layout.fillWidth: true
                    implicitHeight: innerRow.implicitHeight + 16
                    radius: Theme.radius.md
                    color: Theme.surface
                    border.width: Theme.borderWidth
                    border.color: Theme.borderSubtle

                    RowLayout {
                        id: innerRow
                        anchors { verticalCenter: parent.verticalCenter; left: parent.left; right: parent.right; margins: 10 }
                        spacing: Theme.spacing.sm

                        IconImage {
                            Layout.preferredWidth: 28
                            Layout.preferredHeight: 28
                            source: root.iconForId(row.modelData)
                            smooth: true
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 1

                            Text {
                                Layout.fillWidth: true
                                text: DesktopEntries.byId(row.modelData)?.name || row.modelData
                                color: Theme.textPrimary
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSize.sm
                                font.weight: Font.Medium
                                elide: Text.ElideRight
                            }

                            Text {
                                Layout.fillWidth: true
                                text: row.modelData
                                color: Theme.textTertiary
                                font.family: Theme.fontMono
                                font.pixelSize: Theme.fontSize.xs
                                elide: Text.ElideRight
                            }
                        }

                        SettingButton {
                            text: "↑"
                            enabled: row.index > 0
                            onClicked: root.movePinned(row.index, -1)
                        }

                        SettingButton {
                            text: "↓"
                            enabled: row.index < root.pinned.length - 1
                            onClicked: root.movePinned(row.index, 1)
                        }

                        SettingButton {
                            text: Language.text("Удалить")
                            onClicked: Config.appearance.set("launcher.pinned", root.pinned.filter(id => id !== row.modelData))
                        }
                    }
                }
            }
        }
    }
}

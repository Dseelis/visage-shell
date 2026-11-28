import QtQuick
import qs.core.config
import QtQuick.Layouts
import qs.core.theme
import qs.core.services
import "../ui"

ColumnLayout {
    id: root
    spacing: Theme.spacing.lg

    property string selectedDay: "today"
    readonly property string dayKey: selectedDay === "today" ? UsageTracker.todayKey
        : selectedDay === "yesterday" ? UsageTracker.yesterdayKey : selectedDay
    readonly property var activeApps: { UsageTracker.revision; return UsageTracker._appsForDay(dayKey); }
    readonly property int activeTotal: { UsageTracker.revision; return UsageTracker._totalForDay(dayKey); }

    VisageComboBox {
        Layout.fillWidth: true
        model: UsageTracker.history.map((day, index) => index === 0 ? Language.text("Сегодня")
            : index === 1 ? Language.text("Вчера") : day)
        currentIndex: Math.max(0, UsageTracker.history.indexOf(root.dayKey))
        onActivated: index => root.selectedDay = index === 0 ? "today" : index === 1 ? "yesterday" : UsageTracker.history[index]
    }

    // Карточки Сегодня / Вчера
    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.spacing.md

        Repeater {
            model: [
                { id: "today",     title: Language.text("Сегодня"), total: UsageTracker.todayTotal },
                { id: "yesterday", title: Language.text("Вчера"),   total: UsageTracker.yesterdayTotal }
            ]
            delegate: Rectangle {
                required property var modelData
                readonly property bool active: root.selectedDay === modelData.id

                Layout.fillWidth: true
                implicitHeight: 82
                radius: Theme.radius.md
                color: active ? Theme.accentContainer : Theme.surfaceVariant
                border.width: Theme.borderWidth
                border.color: active ? Theme.accent : Theme.borderSubtle

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: Theme.spacing.md
                    spacing: Theme.spacing.xs

                    Text {
                        text: modelData.title
                        color: active ? Theme.onAccentContainer : Theme.textSecondary
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize.sm
                    }
                    Text {
                        text: UsageTracker.formatDuration(modelData.total)
                        color: active ? Theme.onAccentContainer : Theme.textPrimary
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize.xl
                        font.weight: Theme.fontWeight.bold
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.selectedDay = modelData.id
                }
            }
        }
    }

    // Разбивка по приложениям
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: appsCol.implicitHeight + Theme.spacing.lg * 2
        radius: Theme.radius.md
        color: Theme.surfaceVariant
        border.width: Theme.borderWidth
        border.color: Theme.borderSubtle

        ColumnLayout {
            id: appsCol
            anchors {
                top: parent.top
                left: parent.left
                right: parent.right
                margins: Theme.spacing.lg
            }
            spacing: Theme.spacing.md

            Text {
                text: root.selectedDay === "today" ? Language.text("Приложения за сегодня") : Language.text("Приложения за вчера")
                color: Theme.textPrimary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize.md
                font.weight: Theme.fontWeight.medium
            }

            Text {
                visible: root.activeApps.length === 0
                text: Language.text("Данных за этот день пока нет.")
                color: Theme.textTertiary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize.sm
            }

            Repeater {
                model: root.activeApps
                delegate: ColumnLayout {
                    required property var modelData
                    readonly property real ratio: root.activeTotal > 0 ? (modelData.seconds / root.activeTotal) : 0

                    Layout.fillWidth: true
                    spacing: 4

                    RowLayout {
                        Layout.fillWidth: true
                        Text {
                            Layout.fillWidth: true
                            text: modelData.appId
                            color: Theme.textPrimary
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize.sm
                            font.weight: Theme.fontWeight.medium
                            elide: Text.ElideRight
                        }
                        Text {
                            text: UsageTracker.formatDuration(modelData.seconds) + " (" + Math.round(ratio * 100) + "%)"
                            color: Theme.textSecondary
                            font.family: Theme.fontMono
                            font.pixelSize: Theme.fontSize.xs
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 6
                        radius: Theme.radius.full
                        color: Theme.surface

                        Rectangle {
                            width: Math.max(6, parent.width * ratio)
                            height: parent.height
                            radius: Theme.radius.full
                            color: Theme.accent
                        }
                    }
                }
            }
        }
    }
}

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.core.config
import qs.core.theme
import qs.core.utils
import "../ui"

ColumnLayout {
    id: root
    spacing: Theme.spacing.md

    property string screenshotDirectory: ""
    property string screenshotError: ""

    Component.onCompleted: screenshotJob.start(["screenshot-directory"])

    DesktopSettingsJob {
        id: screenshotJob
        onSucceeded: result => {
            root.screenshotDirectory = result.directory;
            root.screenshotError = "";
        }
        onFailed: message => root.screenshotError = message
    }

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: dirsCol.implicitHeight + Theme.spacing.lg * 2
        radius: Theme.radius.lg
        color: Theme.surfaceVariant
        border.width: Theme.borderWidth
        border.color: Theme.borderSubtle

        ColumnLayout {
            id: dirsCol
            anchors { top: parent.top; left: parent.left; right: parent.right; margins: Theme.spacing.lg }
            spacing: Theme.spacing.md

            DirectorySetting {
                Layout.fillWidth: true
                label: Language.text("Папка обоев")
                value: Config.appearance.get("wallpaper.directory", "")
                placeholder: Language.text("Стандартные папки обоев")
                onChosen: path => Config.appearance.set("wallpaper.directory", path)
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 1
                color: Theme.borderSubtle
            }

            DirectorySetting {
                Layout.fillWidth: true
                label: Language.text("Папка снимков экрана")
                value: root.screenshotDirectory
                placeholder: Quickshell.env("HOME") + "/Pictures/Screenshots"
                busy: screenshotJob.running
                onChosen: path => {
                    root.screenshotError = "";
                    screenshotJob.start(["screenshot-directory", path]);
                }
            }

            SettingText {
                visible: !!root.screenshotError
                text: root.screenshotError
                color: Theme.error
            }

            SettingText {
                text: Language.text("Снимки сохраняются в подпапки ГГГГ-ММ.")
                font.pixelSize: Theme.fontSize.xs
            }
        }
    }
}

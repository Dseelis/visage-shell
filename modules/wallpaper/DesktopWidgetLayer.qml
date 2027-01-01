import QtQuick
import Quickshell
import qs.components
import qs.core.config
import qs.core.theme
import "../../core/config/DesktopLayout.js" as Geometry

Item {
    id: root
    readonly property var clockConfig: Config.desktopWidget("clock")
    readonly property var vitalsConfig: Config.desktopWidget("vitals")
    readonly property int topInset: Theme.visageStyle ? 54 : Config.appearance.get("bar.side", "top") === "top"
        ? Config.appearance.get("bar.height", 40) + Config.appearance.get("bar.margin", 0) + 8 : 20

    Loader {
        id: clockWidget
        active: root.clockConfig.enabled
        x: Geometry.position(root.clockConfig.x, 24, root.width - width)
        y: Geometry.position(root.clockConfig.y, root.topInset, root.height - height)
        sourceComponent: DesktopClock {
            digitSize: Math.round(Math.max(28, Math.min(Theme.visageStyle ? 126 : 92, root.width * 0.071)) * (root.clockConfig.scale ?? 1))
            width: Math.min(implicitWidth, Math.max(0, root.width - 24))
        }
    }

    Loader {
        id: vitalsWidget
        active: root.vitalsConfig.enabled
        readonly property real widgetScale: root.vitalsConfig.scale ?? 1
        width: Math.max(0, Math.min(240 * widgetScale, root.width - 24))
        x: Geometry.position(root.vitalsConfig.x, 24, root.width - width)
        y: Geometry.position(root.vitalsConfig.y, clockWidget.active ? clockWidget.y + clockWidget.height + 14 : root.topInset, root.height - height)
        sourceComponent: Item {
            implicitHeight: vitals.implicitHeight * vitalsWidget.widgetScale
            VitalsPanel {
                id: vitals
                compact: true
                width: parent.width / vitalsWidget.widgetScale
                scale: vitalsWidget.widgetScale
                transformOrigin: Item.TopLeft
            }
        }
    }
}

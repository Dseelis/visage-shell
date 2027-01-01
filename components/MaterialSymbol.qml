import QtQuick
import qs.core.theme

Item {
    id: root
    required property string name
    property int size: 24
    property color color: Theme.onSurface
    implicitWidth: size
    implicitHeight: size
    Accessible.ignored: true

    readonly property string family: "Material Symbols Rounded"
    readonly property var glyphs: ({
        overview: "\ue9b0", updates: "\ue8b3", devices: "\ue337",
        system: "\ue30a", connectivity: "\ue63e", appearance: "\ue40a",
        desktop: "\ue30a", applications: "\ue5c3", windows: "\ue8f0",
        check: "\ue5ca", forward: "\ue5c8", back: "\ue5c4"
    })
    readonly property bool hasGlyph: !!glyphs[name] && Qt.fontFamilies().includes(family)

    Text {
        visible: root.hasGlyph
        anchors.centerIn: parent
        text: root.glyphs[root.name] ?? ""
        font.family: root.family
        font.pixelSize: root.size
        color: root.color
    }

    ShellIcon {
        anchors.fill: parent
        visible: !root.hasGlyph
        name: root.name
        size: root.size
        color: root.color
    }
}

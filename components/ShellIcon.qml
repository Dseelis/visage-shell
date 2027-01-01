import QtQuick
import QtQuick.Shapes
import qs.core.theme

Item {
    id: root
    required property string name
    property color color: Theme.textPrimary
    property int size: 20
    implicitWidth: size
    implicitHeight: size
    Accessible.ignored: true

    // A small, font-independent set of 24-unit outline icons shared by the shell.
    readonly property var paths: ({
        overview: "M3 3h8v10H3z M15 3h6v6h-6z M3 17h8v4H3z M15 13h6v8h-6z",
        system: "M3 4h18v13H3z M12 17v4 M8 21h8",
        devices: "M3 6h18v13H3z M6 10h1 M10 10h1 M14 10h1 M18 10h0.1 M7 15h10",
        caps: "M12 3l7 8h-4v5H9v-5H5z M9 20h6",
        screenshot: "M3 8V4h4 M17 4h4v4 M21 16v4h-4 M7 20H3v-4 M8 12h8 M12 8v8",
        connectivity: "M2 8q10-9 20 0 M5 12q7-6 14 0 M8.5 15.5q3.5-3 7 0 M12 19h0.1",
        bluetooth: "M6 7l12 10-6 5V2l6 5-12 10",
        slash: "M4 4l16 16",
        appearance: "M12 3a9 9 0 1 0 0 18q3 0 2-3t3-3q4 0 4-4a9 9 0 0 0-9-8z M7 10h0.2 M10 7h0.2 M15 7h0.2 M18 10h0.2",
        wallpaper: "M3 4h18v16H3z M3 16l5-5 4 4 4-6 5 7 M8 8h0.1",
        desktop: "M3 4h18v16H3z M3 9h18 M6 6.5h0.1",
        windows: "M8 3h13v14 M3 7h14v14H3z",
        applications: "M3 3h7v7H3z M14 3h7v7h-7z M3 14h7v7H3z M14 14h7v7h-7z",
        notifications: "M5 16q2-2 2-7a5 5 0 0 1 10 0q0 5 2 7l1 1H4z M10 20q2 2 4 0",
        clipboard: "M8 5H5v16h14V5h-3 M9 3h6v4H9z M8 12h8 M8 16h6",
        store: "M4 8h16l1 13H3z M8 9V6a4 4 0 0 1 8 0v3",
        extensions: "M3 5h6a3 3 0 1 1 6 0h5v6a3 3 0 1 0 0 6v4H4v-5a3 3 0 1 0 0-6z",
        updates: "M4 10a8 8 0 0 1 14-4l2 2 M20 3v5h-5 M20 14a8 8 0 0 1-14 4l-2-2 M4 21v-5h5",
        about: "M21 12a9 9 0 1 1-18 0 9 9 0 1 1 18 0z M12 11v6 M12 7h0.1",
        audio: "M3 9h4l5-5v16l-5-5H3z M16 8q4 4 0 8 M19 5q7 7 0 14",
        controls: "M3 5h4 M11 5h10 M7 3h4v4H7z M3 12h10 M17 12h4 M13 10h4v4h-4z M3 19h6 M13 19h8 M9 17h4v4H9z",
        edit: "M4 17v3h3L20 7l-3-3L4 17z M15 6l3 3",
        microphone: "M9 5a3 3 0 0 1 6 0v7a3 3 0 0 1-6 0z M5 11v1a7 7 0 0 0 14 0v-1 M12 19v3",
        mute: "M3 9h4l5-5v16l-5-5H3z M16 9l5 6 M21 9l-5 6",
        search: "M17 10a7 7 0 1 1-14 0 7 7 0 1 1 14 0z M15 15l6 6",
        settings: "M3 7h7 M16 7h5 M3 17h11 M20 17h1 M16 7a3 3 0 1 1-6 0 3 3 0 1 1 6 0z M20 17a3 3 0 1 1-6 0 3 3 0 1 1 6 0z",
        back: "M14 6l-6 6 6 6", forward: "M10 6l6 6-6 6",
        power: "M12 2v10 M7 5a8 8 0 1 0 10 0",
        close: "M6 6l12 12 M18 6L6 18",
        check: "M5 12.5l4.5 4.5L19 7",
        pin: "M9 4h6 M10 4v6l-3 4h10l-3-4V4 M12 14v7",
        battery: "M2 7h17v10H2z M22 10v4",
        clock: "M21 12a9 9 0 1 1-18 0 9 9 0 1 1 18 0z M12 6v6l4 2",
        moon: "M19.5 15A8.5 8.5 0 0 1 9 4a8.5 8.5 0 1 0 10.5 11z",
        sun: "M16 12a4 4 0 1 1-8 0 4 4 0 1 1 8 0z M12 2v2 M12 20v2 M2 12h2 M20 12h2 M5 5l1.5 1.5 M17.5 17.5L19 19 M5 19l1.5-1.5 M17.5 6.5L19 5"
    })

    Shape {
        width: 24
        height: 24
        anchors.centerIn: parent
        scale: Math.min(root.width, root.height) / 24
        ShapePath {
            fillColor: "transparent"
            strokeColor: root.color
            strokeWidth: 1.8
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin
            PathSvg { path: root.paths[root.name] || "" }
        }
    }
}

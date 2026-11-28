import QtQuick

Item {
    id: root
    default property alias framedData: content.data
    property string screenName: ""
    property string framingKey: ""
    property real imageWidth: 0
    property real imageHeight: 0
    readonly property Item contentItem: content
    Item { id: content; anchors.fill: parent }
}

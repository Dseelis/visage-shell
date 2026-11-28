import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Pipewire
import qs.components
import qs.core.config
import qs.core.theme
import "../../settings/ui"

BarPopup {
    id: root

    required property Item button
    signal equalizerRequested()

    readonly property var streams: visible && Pipewire.ready ? Pipewire.nodes.values.filter(node =>
        node?.type === PwNodeType.AudioOutStream && !!node.audio) : []
    property var playback: []

    // Wait until PipeWire finishes updating its registry before rebuilding the rows.
    function updatePlayback() {
        playback = streams.filter(node => node && typeof node.name === "string");
    }
    onStreamsChanged: Qt.callLater(updatePlayback)

    PwObjectTracker { objects: root.streams }

    animatedContent: card
    target: button
    popupWidth: 396
    popupHeight: heading.implicitHeight + scroll.Layout.preferredHeight + equalizer.implicitHeight + 4 * Theme.spacing.md

    onVisibleChanged: if (visible) card.forceActiveFocus()

    Rectangle {
        id: card
        anchors.fill: parent
        color: Theme.surface
        radius: Theme.radius.xl
        border.color: Theme.borderSubtle
        border.width: Theme.borderWidth
        Keys.onEscapePressed: root.hidePopup()

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Theme.spacing.md
            spacing: Theme.spacing.md

            Text {
                id: heading
                Layout.fillWidth: true
                text: Language.text("Громкость приложений")
                font.family: Theme.headingFamily
                font.pixelSize: Theme.fontSize.lg
                font.weight: Font.DemiBold
                color: Theme.textPrimary
            }

            ScrollView {
                id: scroll
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredHeight: Math.min(340, content.implicitHeight)
                contentWidth: availableWidth
                ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
                clip: true

                ColumnLayout {
                    id: content
                    width: scroll.availableWidth
                    spacing: Theme.spacing.sm

                    SettingText {
                        visible: !root.playback.length
                        text: Language.text(Pipewire.ready ? "Приложения сейчас не воспроизводят звук" : "PipeWire недоступен")
                    }

                    Repeater {
                        model: root.playback.filter(stream => !!stream?.audio)
                        AudioVolumeRow {
                            id: row
                            required property var modelData
                            readonly property string app: modelData?.properties?.["application.name"] || ""
                            readonly property string streamTitle: modelData?.description || modelData?.name || ""
                            Layout.fillWidth: true
                            node: modelData
                            showPercent: true
                            label: app && streamTitle && streamTitle !== app && !streamTitle.startsWith(app)
                                ? app + " · " + streamTitle : app || streamTitle
                        }
                    }
                }
            }

            SettingButton {
                id: equalizer
                Layout.alignment: Qt.AlignRight
                symbol: "settings"
                text: Language.text("Эквалайзер")
                onClicked: {
                    root.hidePopup();
                    root.equalizerRequested();
                }
            }
        }
    }
}

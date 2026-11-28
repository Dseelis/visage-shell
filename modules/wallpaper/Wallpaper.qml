import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.core.config
import qs.core.compositor
import qs.core.theme
import qs.core.services
import qs.modules.ryoku.wallpaper as Ryoku
import qs.modules.ryoku.desktop as RyokuDesktop
import "../ryoku/wallpaper/Transitions.js" as RyokuTransitions
import "../ryoku/stage" as Stage
import qs.core.utils

Variants {
    id: desktop
    property string previewPath: ""
    property string previewOutput: ""
    property string widgetEditorOutput: ""
    property bool suppressEditorFocus: false
    signal editorClosed()
    signal menuRequested(string action, string output)
    model: Quickshell.screens

    PanelWindow {
        id: win
        required property var modelData
        screen: modelData

        WlrLayershell.layer: widgetStage.showing ? WlrLayer.Overlay : WlrLayer.Background
        WlrLayershell.exclusionMode: ExclusionMode.Ignore
        WlrLayershell.keyboardFocus: widgetStage.showing
            ? (widgetStage.open && !desktop.suppressEditorFocus ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None)
            : ryokuWidgets.editing ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }

        color: Theme.background

        readonly property var workspace: Compositor.workspaces.find(w => w.output === modelData.name && w.is_active)
        readonly property string wallpaperPath: Config.wallpaperFor(modelData.name, workspace)
        readonly property string wallpaperFit: String(Config.appearance.get("wallpaper.fit", "cover") || "cover")

        Ryoku.RyogamiWallpaper {
            id: ryogami
            screen: win.modelData
            subscribed: Theme.amaterasu && Ryogami.nativeAvailable
        }

        readonly property bool nativeWall: Theme.amaterasu && Ryogami.nativeAvailable && ryogami.reloadReady
            && !!ryogami.wallpaperPath
        readonly property var localRyogamiFrame: Theme.amaterasu && Ryogami.localAvailable
            ? Ryogami.frameFor(modelData.name, workspace) : null
        readonly property string accentWallpaper: WallpaperAccent.output === modelData.name
            ? (win.nativeWall ? ryogami.wallpaperPath : Ryogami.frameFor(modelData.name, workspace, false)?.path || "") : ""
        function syncWallpaperAccent() {
            if (WallpaperAccent.output === modelData.name) {
                WallpaperAccent.sourcePath = accentWallpaper;
                WallpaperAccent.sourceOutput = modelData.name;
            }
        }
        onAccentWallpaperChanged: syncWallpaperAccent()
        Component.onCompleted: syncWallpaperAccent()
        Connections {
            target: WallpaperAccent
            function onOutputChanged() { win.syncWallpaperAccent(); }
        }

        readonly property string displayedWallpaper: desktop.previewOutput === modelData.name && desktop.previewPath
            ? desktop.previewPath : wallpaperPath
        property var localTransition: null

        onDisplayedWallpaperChanged: {
            const choice = Config.appearance.get("wallpaper.ryokuTransition", "random");
            const names = RyokuTransitions.names;
            const shader = choice === "random" ? names[Math.floor(Math.random() * names.length)] : choice;
            localTransition = names.includes(shader) ? {shader: shader, durationMs: 900} : null;
        }

        Item {
            id: scene
            width: win.width
            height: win.height
            x: widgetStage.transformValues.x
            y: widgetStage.transformValues.y
            scale: widgetStage.transformValues.scale
            transformOrigin: Item.TopLeft
            clip: widgetStage.showing

            Item {
                id: wallpaperSurface
                anchors.fill: parent

                Rectangle {
                    anchors.fill: parent
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: Theme.background }
                        GradientStop { position: 1.0; color: Qt.tint(Theme.background, Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, Theme.isDark ? 0.12 : 0.08)) }
                    }
                }

                Ryoku.Backdrop {
                    anchors.fill: parent
                    screenName: win.modelData.name
                    wallpaperPath: win.nativeWall ? ryogami.wallpaperPath
                        : win.localRyogamiFrame?.path || win.displayedWallpaper
                    url: win.nativeWall ? ryogami.wallpaperUrl : wallpaperPath
                        ? "file://" + wallpaperPath.split("/").map(encodeURIComponent).join("/") : ""
                    fit: win.nativeWall ? ryogami.fit
                        : win.localRyogamiFrame?.fit ?? (win.wallpaperFit === "contain" ? "Contain"
                            : win.wallpaperFit === "fill" ? "Fill" : "Cover")
                    transition: win.nativeWall ? ryogami.transition
                        : win.localRyogamiFrame ? win.localRyogamiFrame.transition ?? null : win.localTransition
                    dpr: win.modelData.devicePixelRatio ?? 1
                    videoUrl: win.nativeWall ? ryogami.videoUrl : ""
                    live: win.nativeWall && ryogami.live
                    videoMuted: !win.nativeWall || ryogami.videoMuted
                    videoVolume: win.nativeWall ? ryogami.videoVolume : 0
                    videoPaused: win.nativeWall && ryogami.videoPaused
                }
            }

            TapHandler {
                acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                enabled: !widgetStage.showing
                onTapped: PopupCoordinator.close()
            }

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.RightButton
                enabled: !widgetStage.showing
                onClicked: event => win.openMenu(event.x, event.y)
            }

            MouseArea {
                anchors.fill: parent
                enabled: widgetStage.open
                onClicked: widgetStage.select("")
            }

            RyokuDesktop.Widgets {
                id: ryokuWidgets
                anchors.fill: parent
                monitor: win.modelData.name
                editor: widgetStage
                wallpaperSource: wallpaperSurface
                onWidgetMenuRequested: (x, y) => win.openMenu(x, y)
            }
        }

        function openMenu(x, y) {
            menuPoint.x = Math.max(0, Math.min(x, width - desktopMenu.implicitWidth - 6));
            menuPoint.y = Math.max(0, Math.min(y, height - desktopMenu.implicitHeight - 6));
            desktopMenu.show();
        }

        Item { id: menuPoint; width: 1; height: 1 }

        DesktopMenu {
            id: desktopMenu
            target: menuPoint
            onRequested: action => desktop.menuRequested(action, win.modelData.name)
        }

        Stage.WidgetStage {
            id: widgetStage
            anchors.fill: parent
            monitor: win.modelData.name
            canvas: scene
            open: !!desktop.widgetEditorOutput && desktop.widgetEditorOutput === monitor
            suppressFocus: desktop.suppressEditorFocus
            onCloseRequested: desktop.editorClosed()
        }
    }
}

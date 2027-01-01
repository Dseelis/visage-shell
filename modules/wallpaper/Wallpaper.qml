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
import "../settings/ui" as SettingsUi
import qs.core.utils

Variants {
    id: desktop
    property string previewPath: ""
    property string previewOutput: ""
    property string widgetEditorOutput: ""
    property bool suppressEditorFocus: false
    signal editorClosed()
    signal editorSettingsRequested(string page)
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
            subscribed: Ryogami.nativeAvailable && !Ryogami.localAvailable
        }

        readonly property bool nativeWall: Ryogami.nativeAvailable && !Ryogami.localAvailable && ryogami.reloadReady
            && !!ryogami.wallpaperPath
        readonly property var localRyogamiFrame: Ryogami.localAvailable
            ? Ryogami.frameFor(modelData.name, workspace) : null
        readonly property bool localVideo: !nativeWall && !!localRyogamiFrame?.videoPath
        readonly property bool pauseLocalVideo: localVideo && Ryogami.shouldPause(modelData.name)
        property bool localVideoPaused: false

        function updateVideoPause() {
            if (!resumePlayback)
                return;
            resumePlayback.stop();
            if (pauseLocalVideo)
                localVideoPaused = true;
            else if (localVideo && localVideoPaused && Ryogami.resumeDelay > 0)
                resumePlayback.start();
            else
                localVideoPaused = false;
        }
        onPauseLocalVideoChanged: updateVideoPause()
        onLocalVideoChanged: updateVideoPause()

        Timer {
            id: resumePlayback
            interval: Ryogami.resumeDelay * 1000
            onTriggered: win.localVideoPaused = win.pauseLocalVideo
        }

        function stillPath(frame) {
            return frame?.videoPath ? frame.posterPath : frame?.path || "";
        }
        function fileUrl(path) {
            return path ? "file://" + path.split("/").map(encodeURIComponent).join("/") : "";
        }
        readonly property string accentWallpaper: WallpaperAccent.output === modelData.name
            ? (win.nativeWall ? ryogami.wallpaperPath : stillPath(Ryogami.frameFor(modelData.name, workspace, false))) : ""
        function syncWallpaperAccent() {
            if (WallpaperAccent.output === modelData.name) {
                WallpaperAccent.sourcePath = accentWallpaper;
                WallpaperAccent.sourceOutput = modelData.name;
            }
        }
        onAccentWallpaperChanged: syncWallpaperAccent()
        Component.onCompleted: {
            syncWallpaperAccent();
            updateVideoPause();
        }
        Connections {
            target: WallpaperAccent
            function onOutputChanged() { win.syncWallpaperAccent(); }
        }

        readonly property string displayedWallpaper: desktop.previewOutput === modelData.name && desktop.previewPath
            ? desktop.previewPath : wallpaperPath
        property var localTransition: null

        onDisplayedWallpaperChanged: {
            const choice = Config.appearance.get("wallpaper.ryokuTransition", "random");
            const names = choice === "random" ? RyokuTransitions.gentleNames : RyokuTransitions.names;
            const shader = choice === "random" ? names[Math.floor(Math.random() * names.length)] : choice;
            localTransition = names.includes(shader) ? {shader: shader, durationMs: 650} : null;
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
                    url: win.nativeWall ? ryogami.wallpaperUrl
                        : win.fileUrl(win.localRyogamiFrame ? win.stillPath(win.localRyogamiFrame) : wallpaperPath)
                    fit: win.nativeWall ? ryogami.fit
                        : win.localRyogamiFrame?.fit ?? (win.wallpaperFit === "contain" ? "Contain"
                            : win.wallpaperFit === "fill" ? "Fill" : "Cover")
                    transition: win.nativeWall ? ryogami.transition
                        : win.localRyogamiFrame ? win.localRyogamiFrame.transition ?? null : win.localTransition
                    dpr: win.modelData.devicePixelRatio ?? 1
                    videoUrl: win.nativeWall ? ryogami.videoUrl : win.fileUrl(win.localRyogamiFrame?.videoPath)
                    live: win.nativeWall && ryogami.live
                    videoMuted: win.nativeWall ? ryogami.videoMuted : Ryogami.savedState.settings?.wallpaperMute ?? true
                    videoVolume: win.nativeWall ? ryogami.videoVolume : Ryogami.savedState.settings?.wallpaperVolume ?? 100
                    videoPaused: win.nativeWall ? ryogami.videoPaused : win.localVideoPaused
                }

                Loader {
                    anchors.fill: parent
                    active: Config.appearance.get("wallpaper.winterMode", false)
                    sourceComponent: WinterSnow {}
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

        SettingsUi.BarPreview {
            x: widgetStage.card.x
            y: Config.appearance.get("bar.side", "top") === "bottom"
                ? widgetStage.card.y + widgetStage.card.height - height : widgetStage.card.y
            width: widgetStage.card.width
            height: Math.round((Config.appearance.get("bar.height", 42)
                + Config.appearance.get("bar.margin", 6)) * zoom)
            zoom: widgetStage.transformValues.scale
            settings: Config.appearance.get("bar", {})
            showBackdrop: false
            enabled: false
            visible: widgetStage.showing && !Config.appearance.get("bar.hiddenMonitors", []).includes(win.modelData.name)
            opacity: widgetStage.progress
        }

        function openMenu(x, y) {
            desktopMenu.showAt(x, y);
        }

        DesktopMenu {
            id: desktopMenu
            screen: win.modelData
            onRequested: action => desktop.menuRequested(action, win.modelData.name)
        }

        Stage.WidgetStage {
            id: widgetStage
            anchors.fill: parent
            monitor: win.modelData.name
            canvas: scene
            widgetLayer: ryokuWidgets
            open: !!desktop.widgetEditorOutput && desktop.widgetEditorOutput === monitor
            suppressFocus: desktop.suppressEditorFocus
            onCloseRequested: desktop.editorClosed()
            onSettingsRequested: page => desktop.editorSettingsRequested(page)
        }
    }
}

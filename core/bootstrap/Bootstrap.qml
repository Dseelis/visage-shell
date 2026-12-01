import QtQuick
import Quickshell
import Quickshell.Io
import qs.core.config
import qs.core.theme
import qs.core.compositor
import qs.core.utils

Scope {
    Process {
        command: ["/usr/bin/python3", Quickshell.shellPath("tools/desktop-settings.py"), "cursor-theme", "sync"]
        running: !!Quickshell.env("NIRI_SOCKET")
    }

    Process {
        command: ["/usr/bin/bash", Quickshell.shellDir + "/tools/start-visage-core.sh"]
        running: !!Quickshell.env("NIRI_SOCKET")
        stderr: StdioCollector { id: coreErrors }
        onExited: code => {
            if (code !== 0)
                Logger.warning("Bootstrap", "visage-core: " + coreErrors.text.trim());
        }
    }

    Process {
        command: ["/usr/bin/python3", "-u", Quickshell.shellDir + "/tools/niri-game-mode.py"]
        running: !!Quickshell.env("NIRI_SOCKET")
        stdout: SplitParser {
            onRead: line => Compositor.wallpaperPlayback = JSON.parse(line)
        }
        onExited: Compositor.wallpaperPlayback = ({})
        stderr: SplitParser {
            onRead: line => Logger.warning("Bootstrap", line)
        }
    }

    Component.onCompleted: {
        Logger.info("Bootstrap", "starting", {
            configDir: Config.dir,
            dark: Theme.isDark,
            compositor: Compositor.backend,
            compositorStatus: Compositor.status
        });
    }
}

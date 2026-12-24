pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import qs.core.config

Singleton {
    id: root

    readonly property bool enabled: Config.appearance.get("bar.lyricsEnabled", false) === true
    readonly property var player: {
        if (!enabled)
            return null;
        const usable = Mpris.players.values.filter(p => p.trackTitle && p.positionSupported);
        return usable.find(p => p.isPlaying && (p.trackArtist || p.metadata?.["xesam:asText"]))
            ?? usable.find(p => p.isPlaying)
            ?? usable[0] ?? null;
    }
    readonly property string trackKey: player ? JSON.stringify({
        title: player.trackTitle,
        artist: player.trackArtist || "",
        album: player.trackAlbum || "",
        duration: player.lengthSupported ? player.length : 0,
        url: String(player.metadata?.["xesam:url"] || ""),
        embedded: String(player.metadata?.["xesam:asText"] || "").slice(0, 12000)
    }) : ""
    property var lines: []
    property real position: 0
    readonly property var current: lineAt(position)

    property string requested: ""
    readonly property var cache: new Map()

    function lineAt(at) {
        let low = 0;
        let high = lines.length;
        while (low < high) {
            const mid = (low + high) >> 1;
            if (lines[mid].time <= at)
                low = mid + 1;
            else
                high = mid;
        }
        return lines[low - 1] ?? null;
    }

    function syncPosition() {
        const next = player ? player.position : 0;
        if (next !== position)
            position = next;
    }

    onTrackKeyChanged: {
        requestTimer.stop();
        lines = cache.get(trackKey) ?? [];
        syncPosition();
        if (trackKey && !cache.has(trackKey))
            requestTimer.restart();
    }

    Connections {
        target: root.player
        function onPositionChanged() { root.syncPosition(); }
        function onPlaybackStateChanged() { root.syncPosition(); }
    }

    Timer {
        interval: 180
        running: (root.player?.isPlaying ?? false) && root.lines.length > 0
        repeat: true
        onTriggered: root.syncPosition()
    }

    Timer {
        id: requestTimer
        interval: 350
        onTriggered: {
            if (!lookup.running && root.trackKey && !root.cache.has(root.trackKey)) {
                root.requested = root.trackKey;
                lookup.command = ["/usr/bin/python3", Quickshell.shellPath("tools/bar-lyrics.py"), root.requested];
                lookup.running = true;
                deadline.restart();
            }
        }
    }

    Timer {
        id: deadline
        interval: 6500
        onTriggered: lookup.running = false
    }

    Process {
        id: lookup
        stdout: StdioCollector { id: response }
        onExited: code => {
            deadline.stop();
            const key = root.requested;
            if (code === 0) {
                try {
                    const result = JSON.parse(response.text);
                    if (Array.isArray(result)) {
                        if (root.cache.size >= 48)
                            root.cache.delete(root.cache.keys().next().value);
                        root.cache.set(key, result);
                        if (root.trackKey === key) {
                            root.lines = result;
                            root.syncPosition();
                        }
                    }
                } catch (_) {
                    // Keep the bar clear if the lookup returns an invalid response.
                }
            }
            if (root.trackKey && root.trackKey !== key && !root.cache.has(root.trackKey))
                requestTimer.restart();
        }
    }
}

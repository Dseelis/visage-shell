import QtQuick
import QtQuick.Layouts
import qs.core.compositor
import qs.core.theme

Rectangle {
    id: root
    required property var workspaces
    property int itemHeight: 30
    property int fontSize: Theme.fontSize.sm
    property var pendingId: null

    implicitWidth: wsRow.implicitWidth + (itemHeight <= 22 ? 4 : 6)
    implicitHeight: itemHeight
    radius: Theme.radius.full
    color: Theme.barItemPills ? Theme.surfaceVariant : "transparent"

    onWorkspacesChanged: {
        if (workspaces.some(workspace => workspace.is_active && workspace.id === pendingId)) {
            pendingId = null;
            settle.stop();
        }
    }

    function step(steps) {
        const pending = workspaces.findIndex(workspace => workspace.id === pendingId);
        const current = pending >= 0 ? pending : workspaces.findIndex(workspace => workspace.is_active);
        const start = current >= 0 ? current : steps > 0 ? workspaces.length : -1;
        const index = start - steps;
        if (!workspaces.length)
            return;
        const next = Math.max(0, Math.min(workspaces.length - 1, index));
        if (next !== current)
            focusWorkspace(workspaces[next]);
    }

    function focusWorkspace(workspace) {
        pendingId = workspace.id;
        settle.restart();
        Compositor.focusWorkspace(workspace);
    }

    Timer {
        id: settle
        interval: 400
        onTriggered: root.pendingId = null
    }

    WheelSteps {
        enabled: root.workspaces.length > 1
        onStepped: steps => root.step(steps)
    }

    RowLayout {
        id: wsRow
        anchors.centerIn: parent
        spacing: 2

        Repeater {
            model: root.workspaces
            WorkspaceButton {
                required property var modelData
                workspace: modelData
                itemHeight: Math.max(14, root.itemHeight - (root.itemHeight <= 24 ? 2 : 4))
                fontSize: root.fontSize
                onFocusRequested: root.focusWorkspace(modelData)
            }
        }
    }
}

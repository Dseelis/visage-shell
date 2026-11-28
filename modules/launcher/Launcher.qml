import QtQuick
import qs.core.config
import qs.core.compositor
import QtQuick.Layouts
import QtQuick.Controls.Basic
import Quickshell
import Quickshell.Widgets
import qs.components
import qs.core.theme

OverlayWindow {
    id: root

    property string query: ""
    property int selectedIndex: 0
    readonly property var locale: Qt.locale(Language.code)
    readonly property var workspaces: Theme.amaterasu ? [] : Compositor.workspacesForOutput(
        screen?.name ?? Compositor.workspaces.find(workspace => workspace.is_focused)?.output ?? "")
    readonly property string heroPath: Config.appearance.get("theme.amaterasu.hero", "")

    SystemClock { id: clock; precision: SystemClock.Minutes }

    readonly property var pinned: Config.appearance.get("launcher.pinned", [])
    readonly property var recent: Config.appearance.get("launcher.recent", [])

    function launch(app) {
        Config.appearance.set("launcher.recent", [app.id].concat(recent.filter(id => id !== app.id)).slice(0, 12));
        root.closeRequested();
        app.execute();
    }

    property string category: ""
    readonly property var categories: {
        const values = new Set();
        for (const app of DesktopEntries.applications.values) {
            if (!app.noDisplay) {
                for (const category of app.categories ?? [])
                    values.add(category);
            }
        }
        return [...values].sort();
    }

    function alternateLayout(query) {
        const latin = "qwertyuiop[]asdfghjkl;'zxcvbnm,.`";
        const cyrillic = "йцукенгшщзхъфывапролджэячсмитьбюё";
        return [Array.from(query, c => cyrillic.includes(c) ? latin[cyrillic.indexOf(c)] : c).join(""),
            Array.from(query, c => latin.includes(c) ? cyrillic[latin.indexOf(c)] : c).join("")];
    }

    readonly property var filteredApps: {
        const all = DesktopEntries.applications.values || [];
        const q = query.trim().toLowerCase();
        const alternatives = alternateLayout(q);
        const list = [];

        for (let i = 0; i < all.length; i++) {
            const app = all[i];
            if (!app || app.noDisplay || (category && ![...(app.categories ?? [])].includes(category)))
                continue;
            if (q.length > 0) {
                const name = (app.name || "").toLowerCase();
                const generic = (app.genericName || "").toLowerCase();
                const comment = (app.comment || "").toLowerCase();
                const keywords = app.keywords ? app.keywords.join(" ").toLowerCase() : "";
                if (![q, ...alternatives].some(term => [name, generic, comment, keywords, app.id.toLowerCase()].some(field => field.includes(term))))
                    continue;
            }
            list.push(app);
        }

        list.sort((a, b) => {
            const an = (a.name || "").toLowerCase();
            const bn = (b.name || "").toLowerCase();
            if (q.length > 0) {
                const aStarts = an.startsWith(q);
                const bStarts = bn.startsWith(q);
                if (aStarts !== bStarts)
                    return aStarts ? -1 : 1;
                const aAlternate = alternatives.some(term => an.startsWith(term));
                const bAlternate = alternatives.some(term => bn.startsWith(term));
                if (aAlternate !== bAlternate)
                    return aAlternate ? -1 : 1;
            }
            if (!q.length) {
                if (pinned.includes(a.id) !== pinned.includes(b.id))
                    return pinned.includes(a.id) ? -1 : 1;
                const ai = recent.indexOf(a.id), bi = recent.indexOf(b.id);
                if (ai !== bi)
                    return (ai < 0 ? 999 : ai) - (bi < 0 ? 999 : bi);
            }
            return an.localeCompare(bn);
        });

        return list;
    }

    function launchSelected() {
        const list = filteredApps;
        if (list.length === 0)
            return;
        const idx = Math.max(0, Math.min(selectedIndex, list.length - 1));
        root.launch(list[idx]);
    }

    onOpenChanged: {
        if (open) {
            query = "";
            category = "";
            selectedIndex = 0;
            searchInput.text = "";
            searchInput.forceActiveFocus();
        }
    }

    onFilteredAppsChanged: {
        if (selectedIndex >= filteredApps.length)
            selectedIndex = Math.max(0, filteredApps.length - 1);
    }

    Rectangle {
        readonly property int preferredWidth: Theme.amaterasu ? 790 : 620
        readonly property int preferredHeight: Theme.amaterasu ? 520 : 480
        width: Math.max(1, Math.min(preferredWidth, root.width - 32))
        height: Math.max(1, Math.min(preferredHeight, root.height - 32))
        radius: Theme.amaterasu ? 10 : Theme.radius.xl
        clip: true
        color: Theme.surface
        border.width: Theme.borderWidth
        border.color: Theme.borderSubtle

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Theme.spacing.lg
            spacing: Theme.spacing.md

            Loader {
                Layout.fillWidth: true
                Layout.preferredHeight: active ? Math.min(168, parent.height * 0.32) : 0
                active: Theme.amaterasu && !root.query.trim() && parent.height > 300
                visible: active
                sourceComponent: Rectangle {
                    radius: 6
                    color: "#171211"
                    clip: true

                    Image {
                        id: fallbackArt
                        anchors.fill: parent
                        source: Quickshell.shellPath("assets/amaterasu.webp")
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        visible: customArt.status !== Image.Ready
                    }
                    Image {
                        id: customArt
                        anchors.fill: parent
                        source: root.heroPath ? "file://" + root.heroPath.split("/").map(encodeURIComponent).join("/") : ""
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        visible: status === Image.Ready
                    }
                    Rectangle {
                        anchors.fill: parent
                        gradient: Gradient {
                            orientation: Gradient.Horizontal
                            GradientStop { position: 0; color: "#e80b0807" }
                            GradientStop { position: 0.65; color: "#220b0807" }
                            GradientStop { position: 1; color: "#770b0807" }
                        }
                    }
                    Column {
                        anchors { left: parent.left; bottom: parent.bottom; margins: 14 }
                        spacing: 3
                        Text {
                            text: clock.date.toLocaleTimeString(root.locale, "HH:mm")
                            color: "#f7e6d2"
                            font.family: Theme.headingFamily
                            font.pixelSize: Theme.fontSize.xxl * 1.65
                        }
                        Text {
                            text: clock.date.toLocaleDateString(root.locale, "dddd, d MMMM")
                            color: "#ead6c1"
                            font.family: Theme.fontMono
                            font.pixelSize: Theme.fontSize.sm
                        }
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 54
                radius: Theme.amaterasu ? 5 : Theme.radius.full
                color: Theme.amaterasu ? Theme.background : Theme.surfaceVariant
                border.width: Theme.borderWidth
                border.color: searchInput.activeFocus ? Theme.borderFocus : Theme.borderSubtle

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Theme.spacing.md
                    anchors.rightMargin: Theme.spacing.md
                    spacing: Theme.spacing.sm

                    ShellIcon { name: "search"; color: Theme.textSecondary }

                    TextInput {
                        id: searchInput
                        Layout.fillWidth: true
                        color: Theme.textPrimary
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize.lg
                        verticalAlignment: TextInput.AlignVCenter
                        clip: true

                        onTextChanged: {
                            root.query = text;
                            root.selectedIndex = 0;
                        }

                        Keys.onUpPressed: {
                            if (root.filteredApps.length > 0)
                                root.selectedIndex = (root.selectedIndex - 1 + root.filteredApps.length) % root.filteredApps.length;
                        }
                        Keys.onDownPressed: {
                            if (root.filteredApps.length > 0)
                                root.selectedIndex = (root.selectedIndex + 1) % root.filteredApps.length;
                        }
                        Keys.onReturnPressed: root.launchSelected()
                        Keys.onEnterPressed: root.launchSelected()

                        Text {
                            anchors.fill: parent
                            verticalAlignment: Text.AlignVCenter
                            text: Language.text("Поиск приложений...")
                            color: Theme.textTertiary
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize.lg
                            visible: searchInput.text.length === 0
                        }
                    }

                    Text {
                        text: root.filteredApps.length + ""
                        color: Theme.textTertiary
                        font.family: Theme.fontMono
                        font.pixelSize: Theme.fontSize.xs
                    }
                }
            }

            Loader {
                Layout.fillWidth: true
                active: root.workspaces.length > 0 && !root.query.trim() && parent.height > 300
                visible: active
                sourceComponent: WorkspaceOverview {
                    workspaces: root.workspaces
                    onWorkspaceSelected: root.closeRequested()
                }
            }

            ComboBox {
                Layout.maximumWidth: Math.min(parent.width, 260 * Theme.textScale)
                implicitContentWidthPolicy: ComboBox.WidestText
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize.md
                Layout.alignment: Qt.AlignLeft
                leftPadding: 14
                background: Rectangle {
                    radius: Theme.amaterasu ? 4 : Theme.radius.full
                    color: Theme.surfaceVariant
                }
                model: [Language.text("Все приложения")].concat(root.categories)
                currentIndex: root.category ? root.categories.indexOf(root.category) + 1 : 0
                onActivated: index => { root.category = index ? root.categories[index - 1] : ""; root.selectedIndex = 0; }
                palette.mid: Theme.textSecondary
                palette.base: Theme.surface
                palette.button: Theme.surfaceVariant
                palette.buttonText: Theme.textPrimary
                palette.text: Theme.textPrimary
            }

            // Список приложений
            ListView {
                id: appList
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: Theme.spacing.xs
                model: root.filteredApps
                currentIndex: root.selectedIndex

                onCurrentIndexChanged: positionViewAtIndex(currentIndex, ListView.Contain)

                delegate: Rectangle {
                    required property var modelData
                    required property int index

                    readonly property bool selected: root.selectedIndex === index

                    width: appList.width
                    height: Math.max(Theme.amaterasu ? 42 : 54, Theme.fontSize.lg + Theme.fontSize.sm + 12)
                    radius: Theme.radius.md
                    color: selected ? Theme.accentContainer
                         : itemMouse.containsMouse ? Theme.interactiveHover : "transparent"


                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Theme.spacing.md
                        anchors.rightMargin: Theme.spacing.md
                        spacing: Theme.spacing.md

                        Item {
                            implicitWidth: 32
                            implicitHeight: 32
                            IconImage {
                                id: appIcon
                                anchors.fill: parent
                                source: {
                                    const icon = modelData.icon || "";
                                    return icon.startsWith("/") ? "file://" + icon : icon ? Quickshell.iconPath(icon, true) : "";
                                }
                                asynchronous: true
                            }
                            Rectangle {
                                anchors.fill: parent
                                visible: appIcon.status === Image.Null || appIcon.status === Image.Error
                                radius: Theme.radius.sm
                                color: Theme.surfaceElevated
                                Text {
                                    anchors.centerIn: parent
                                    text: (modelData.name || "?").charAt(0).toUpperCase()
                                    font.family: Theme.fontFamily
                                    font.weight: Font.DemiBold
                                    color: Theme.textPrimary
                                }
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 1

                            Text {
                                Layout.fillWidth: true
                                text: modelData.name || ""
                                color: selected ? Theme.onAccentContainer : Theme.textPrimary
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSize.md
                                font.weight: Theme.fontWeight.medium
                                elide: Text.ElideRight
                            }

                            Text {
                                Layout.fillWidth: true
                                text: modelData.genericName || modelData.comment || ""
                                visible: text.length > 0
                                color: Theme.textTertiary
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSize.xs
                                elide: Text.ElideRight
                            }
                        }
                    }

                    MouseArea {
                        id: itemMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: root.selectedIndex = index
                        onClicked: {
                            root.selectedIndex = index;
                            root.launchSelected();
                        }
                    }
                }

                Text {
                    anchors.centerIn: parent
                    visible: root.filteredApps.length === 0
                    text: Language.text("Ничего не найдено")
                    color: Theme.textTertiary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize.md
                }
            }
        }
    }
}

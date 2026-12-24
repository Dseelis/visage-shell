import QtQuick
import QtQuick.Layouts
import qs.core.config
import qs.core.theme
import qs.core.services
import "../ui"

ColumnLayout {
    id: root
    spacing: Theme.spacing.md

    property string selectedDay: "today"
    property bool showAllApps: false

    readonly property var historyDays: UsageTracker.history
    readonly property string dayKey: selectedDay === "today" ? UsageTracker.todayKey
        : selectedDay === "yesterday" ? UsageTracker.yesterdayKey : selectedDay
    readonly property int dayIndex: Math.max(0, historyDays.indexOf(dayKey))

    readonly property var activeApps: { UsageTracker.revision; return UsageTracker._appsForDay(dayKey); }
    readonly property int activeTotal: { UsageTracker.revision; return UsageTracker._totalForDay(dayKey); }

    readonly property var filteredApps: {
        const q = appFilter.text.trim().toLocaleLowerCase();
        if (!q)
            return activeApps;
        return activeApps.filter(entry =>
            entry.appId.toLocaleLowerCase().includes(q)
            || appDisplayName(entry.appId).toLocaleLowerCase().includes(q));
    }
    readonly property var visibleApps: showAllApps || appFilter.text.trim() !== ""
        ? filteredApps : filteredApps.slice(0, 8)

    readonly property var weekDays: {
        UsageTracker.revision;
        const days = historyDays.slice(0, 7).reverse();
        return days.map(key => ({
            key: key,
            total: UsageTracker._totalForDay(key),
            shortLabel: shortWeekday(key)
        }));
    }
    readonly property int weekMax: {
        let max = 0;
        for (let i = 0; i < weekDays.length; i++) {
            if (weekDays[i].total > max)
                max = weekDays[i].total;
        }
        return Math.max(1, max);
    }
    readonly property int weekAverage: {
        let sum = 0;
        let count = 0;
        for (let i = 0; i < weekDays.length; i++) {
            if (weekDays[i].total > 0) {
                sum += weekDays[i].total;
                count++;
            }
        }
        return count > 0 ? Math.round(sum / count) : 0;
    }
    readonly property int deltaVsYesterday: UsageTracker.todayTotal - UsageTracker.yesterdayTotal

    function parseDate(key) {
        const parts = String(key).split("-");
        if (parts.length !== 3)
            return new Date();
        return new Date(Number(parts[0]), Number(parts[1]) - 1, Number(parts[2]));
    }

    function shortWeekday(key) {
        return parseDate(key).toLocaleDateString(Qt.locale(Language.code), "ddd").replace(".", "");
    }

    function shortDate(key) {
        return parseDate(key).toLocaleDateString(Qt.locale(Language.code), "d MMM");
    }

    function dayTitle(key) {
        if (key === UsageTracker.todayKey)
            return Language.text("Сегодня") + " · " + shortDate(key);
        if (key === UsageTracker.yesterdayKey)
            return Language.text("Вчера") + " · " + shortDate(key);
        return shortWeekday(key) + ", " + shortDate(key);
    }

    function selectIndex(idx) {
        const clamped = Math.max(0, Math.min(historyDays.length - 1, idx));
        if (clamped === 0)
            selectedDay = "today";
        else if (clamped === 1)
            selectedDay = "yesterday";
        else
            selectedDay = historyDays[clamped];
        showAllApps = false;
    }

    function formatShortDuration(sec) {
        const s = Math.max(0, Math.floor(sec));
        if (s === 0)
            return "—";
        const h = Math.floor(s / 3600);
        const m = Math.floor((s % 3600) / 60);
        if (h > 0)
            return m > 0 ? h + "h " + m + "m" : h + "h";
        if (m > 0)
            return m + "m";
        return "<1m";
    }

    function appDisplayName(appId) {
        const raw = String(appId || "").replace(/\.desktop$/i, "");
        const parts = raw.split(".");
        const last = parts.length >= 2 ? parts[parts.length - 1] : raw;
        if (!last)
            return raw;
        return last.charAt(0).toUpperCase() + last.slice(1).replace(/[-_]+/g, " ");
    }

    // Navigation header: step day-by-day or jump via 30-day dropdown
    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.spacing.sm

        SettingButton {
            text: "‹"
            Accessible.name: Language.text("Назад")
            enabled: root.dayIndex < root.historyDays.length - 1
            onClicked: root.selectIndex(root.dayIndex + 1)
        }

        VisageComboBox {
            Layout.fillWidth: true
            model: root.historyDays.map(key => root.dayTitle(key))
            currentIndex: root.dayIndex
            onActivated: index => root.selectIndex(index)
        }

        SettingButton {
            text: "›"
            Accessible.name: Language.text("Вперёд")
            enabled: root.dayIndex > 0
            onClicked: root.selectIndex(root.dayIndex - 1)
        }

        SettingButton {
            visible: root.dayIndex !== 0
            text: Language.text("Сегодня")
            filled: true
            onClicked: root.selectIndex(0)
        }
    }

    // Summary KPI strip
    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.spacing.md

        // Selected day total
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredWidth: 1.4
            implicitHeight: kpiDay.implicitHeight + Theme.spacing.md * 2
            radius: Theme.radius.md
            color: Theme.accentContainer
            border.width: Theme.borderWidth
            border.color: Theme.accent

            ColumnLayout {
                id: kpiDay
                anchors { top: parent.top; left: parent.left; right: parent.right; margins: Theme.spacing.md }
                spacing: 2

                Text {
                    text: root.dayTitle(root.dayKey)
                    color: Theme.onAccentContainer
                    opacity: 0.85
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize.xs
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }
                Text {
                    text: UsageTracker.formatDuration(root.activeTotal)
                    color: Theme.onAccentContainer
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize.xl
                    font.weight: Theme.fontWeight.bold
                }
                Text {
                    visible: root.dayKey === UsageTracker.todayKey && UsageTracker.yesterdayTotal > 0
                    text: (root.deltaVsYesterday >= 0 ? "+" : "−")
                        + UsageTracker.formatDuration(Math.abs(root.deltaVsYesterday))
                        + " " + Language.text("ко вчера")
                    color: Theme.onAccentContainer
                    opacity: 0.8
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize.xs
                }
            }
        }

        // 7-day average
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            Layout.fillHeight: true
            implicitHeight: kpiAvg.implicitHeight + Theme.spacing.md * 2
            radius: Theme.radius.md
            color: Theme.surfaceVariant
            border.width: Theme.borderWidth
            border.color: Theme.borderSubtle

            ColumnLayout {
                id: kpiAvg
                anchors { verticalCenter: parent.verticalCenter; left: parent.left; right: parent.right; margins: Theme.spacing.md }
                spacing: 2

                Text {
                    text: Language.text("Среднее за 7 дней")
                    color: Theme.textSecondary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize.xs
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }
                Text {
                    text: UsageTracker.formatDuration(root.weekAverage)
                    color: Theme.textPrimary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize.lg
                    font.weight: Theme.fontWeight.bold
                }
            }
        }

        // Active apps count
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredWidth: 0.7
            Layout.fillHeight: true
            implicitHeight: kpiApps.implicitHeight + Theme.spacing.md * 2
            radius: Theme.radius.md
            color: Theme.surfaceVariant
            border.width: Theme.borderWidth
            border.color: Theme.borderSubtle

            ColumnLayout {
                id: kpiApps
                anchors { verticalCenter: parent.verticalCenter; left: parent.left; right: parent.right; margins: Theme.spacing.md }
                spacing: 2

                Text {
                    text: Language.text("Приложений")
                    color: Theme.textSecondary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize.xs
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }
                Text {
                    text: String(root.activeApps.length)
                    color: Theme.textPrimary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize.lg
                    font.weight: Theme.fontWeight.bold
                }
            }
        }
    }

    // Interactive 7-day bar chart
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: chartCol.implicitHeight + Theme.spacing.md * 2
        radius: Theme.radius.md
        color: Theme.surfaceVariant
        border.width: Theme.borderWidth
        border.color: Theme.borderSubtle

        ColumnLayout {
            id: chartCol
            anchors { top: parent.top; left: parent.left; right: parent.right; margins: Theme.spacing.md }
            spacing: Theme.spacing.sm

            Text {
                text: Language.text("Активность за 7 дней")
                color: Theme.textPrimary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize.sm
                font.weight: Theme.fontWeight.medium
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spacing.sm

                Repeater {
                    model: root.weekDays

                    delegate: Item {
                        required property var modelData
                        readonly property bool selected: modelData.key === root.dayKey
                        readonly property bool isToday: modelData.key === UsageTracker.todayKey
                        readonly property real ratio: modelData.total > 0 ? Math.max(0.08, modelData.total / root.weekMax) : 0

                        Layout.fillWidth: true
                        implicitHeight: 96

                        Rectangle {
                            anchors.fill: parent
                            radius: Theme.radius.sm
                            color: selected ? Theme.interactivePressed : barArea.containsMouse ? Theme.interactiveHover : "transparent"
                        }

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 4
                            spacing: 4

                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                text: root.formatShortDuration(modelData.total)
                                color: selected ? Theme.textPrimary : Theme.textTertiary
                                font.family: Theme.fontMono
                                font.pixelSize: Theme.fontSize.xs
                            }

                            Item {
                                Layout.fillWidth: true
                                Layout.fillHeight: true

                                Rectangle {
                                    anchors {
                                        horizontalCenter: parent.horizontalCenter
                                        bottom: parent.bottom
                                    }
                                    width: Math.min(34, parent.width * 0.65)
                                    height: modelData.total > 0 ? Math.max(6, Math.round(parent.height * ratio)) : 3
                                    radius: Math.min(height / 2, 6)
                                    color: selected ? Theme.accent
                                        : modelData.total > 0 ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.42)
                                        : Theme.borderSubtle
                                }
                            }

                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                text: modelData.shortLabel
                                color: selected || isToday ? Theme.textPrimary : Theme.textSecondary
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSize.xs
                                font.weight: selected || isToday ? Font.DemiBold : Font.Normal
                            }
                        }

                        MouseArea {
                            id: barArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                const idx = root.historyDays.indexOf(modelData.key);
                                if (idx >= 0)
                                    root.selectIndex(idx);
                            }
                        }
                    }
                }
            }
        }
    }

    // Apps breakdown card
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: appsCol.implicitHeight + Theme.spacing.lg * 2
        radius: Theme.radius.md
        color: Theme.surfaceVariant
        border.width: Theme.borderWidth
        border.color: Theme.borderSubtle

        ColumnLayout {
            id: appsCol
            anchors {
                top: parent.top
                left: parent.left
                right: parent.right
                margins: Theme.spacing.lg
            }
            spacing: Theme.spacing.md

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spacing.sm

                Text {
                    Layout.fillWidth: true
                    text: root.dayKey === UsageTracker.todayKey
                        ? Language.text("Приложения за сегодня")
                        : root.dayKey === UsageTracker.yesterdayKey
                            ? Language.text("Приложения за вчера")
                            : Language.text("Приложения") + " · " + root.shortDate(root.dayKey)
                    color: Theme.textPrimary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize.md
                    font.weight: Theme.fontWeight.medium
                    elide: Text.ElideRight
                }

                VisageTextField {
                    id: appFilter
                    visible: root.activeApps.length >= 5
                    Layout.preferredWidth: 200
                    placeholderText: Language.text("Поиск приложений")
                    Accessible.name: placeholderText
                }
            }

            Text {
                visible: root.filteredApps.length === 0
                text: Language.text("Данных за этот день пока нет.")
                color: Theme.textTertiary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize.sm
            }

            Repeater {
                model: root.visibleApps

                delegate: ColumnLayout {
                    required property var modelData
                    required property int index
                    readonly property real ratio: root.activeTotal > 0 ? (modelData.seconds / root.activeTotal) : 0
                    readonly property string niceName: root.appDisplayName(modelData.appId)

                    Layout.fillWidth: true
                    spacing: 4

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Theme.spacing.sm

                        Rectangle {
                            Layout.preferredWidth: 7
                            Layout.preferredHeight: 7
                            radius: 4
                            color: index === 0 ? Theme.accent
                                : Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, Math.max(0.28, 0.8 - index * 0.1))
                        }

                        Text {
                            text: niceName
                            color: Theme.textPrimary
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize.sm
                            font.weight: Font.Medium
                            elide: Text.ElideRight
                        }

                        Text {
                            visible: niceName.toLocaleLowerCase() !== String(modelData.appId).toLocaleLowerCase()
                            Layout.fillWidth: true
                            text: modelData.appId
                            color: Theme.textTertiary
                            font.family: Theme.fontMono
                            font.pixelSize: Theme.fontSize.xs
                            elide: Text.ElideRight
                        }

                        Item {
                            visible: niceName.toLocaleLowerCase() === String(modelData.appId).toLocaleLowerCase()
                            Layout.fillWidth: true
                        }

                        Text {
                            text: UsageTracker.formatDuration(modelData.seconds) + " · " + Math.round(ratio * 100) + "%"
                            color: Theme.textSecondary
                            font.family: Theme.fontMono
                            font.pixelSize: Theme.fontSize.xs
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 6
                        radius: Theme.radius.full
                        color: Theme.surface

                        Rectangle {
                            width: Math.max(6, parent.width * ratio)
                            height: parent.height
                            radius: Theme.radius.full
                            color: index === 0 ? Theme.accent
                                : Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, Math.max(0.35, 0.85 - index * 0.09))
                        }
                    }
                }
            }

            SettingButton {
                visible: root.filteredApps.length > 8 && appFilter.text.trim() === ""
                Layout.alignment: Qt.AlignHCenter
                text: root.showAllApps
                    ? Language.text("Свернуть")
                    : Language.text("Показать все") + " (" + root.filteredApps.length + ")"
                onClicked: root.showAllApps = !root.showAllApps
            }
        }
    }
}

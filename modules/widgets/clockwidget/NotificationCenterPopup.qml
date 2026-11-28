import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import qs.singletons

// Windows-style notification centre, opened from the clock: notifications (with
// Do Not Disturb and Clear all), the media card when something is playing, and the
// calendar — stacked as separate cards.
LazyLoader {
    loading: true

    PopupWindow {
        id: popup

        anchor.item: clockButton
        anchor.rect.y: -height - 20
        implicitWidth: 360
        implicitHeight: stackColumn.implicitHeight
        color: "transparent"

        // Shared "now" for the cards' relative timestamps (ticks while open).
        SystemClock {
            id: nowClock
            enabled: popup.visible
            precision: SystemClock.Minutes
        }

        // Stable model: cards are kept (not recreated) as notifications come and go.
        ScriptModel {
            id: notificationModel
            values: NotificationManager.notifications.slice().reverse()   // newest first
        }

        ColumnLayout {
            id: stackColumn
            anchors { left: parent.left; right: parent.right; top: parent.top }
            spacing: 10

            // ── Notifications ────────────────────────────────────────────────
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: notifColumn.implicitHeight + 24
                color: Themes.popupBackgroundColor
                radius: 10
                border.width: 1
                border.color: Themes.dividerColor

                ColumnLayout {
                    id: notifColumn
                    anchors { left: parent.left; right: parent.right; top: parent.top; margins: 12 }
                    spacing: 8

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6

                        Text {
                            text: "Notifications"
                            color: Themes.textColor
                            font.family: Themes.textFont
                            font.pixelSize: 15
                            font.bold: true
                            Layout.fillWidth: true
                        }

                        Button {
                            id: clearAllButton
                            visible: NotificationManager.notifications.length > 0
                            implicitHeight: 28
                            leftPadding: 10
                            rightPadding: 10
                            onClicked: NotificationManager.clearAll()
                            background: Rectangle {
                                radius: 6
                                color: clearAllButton.hovered ? Themes.hoverOverlay : "transparent"
                            }
                            contentItem: Text {
                                text: "Clear all"
                                color: Themes.textColor
                                font.family: Themes.textFont
                                font.pixelSize: 12
                                verticalAlignment: Text.AlignVCenter
                            }
                        }

                        // Do Not Disturb toggle (accent when on).
                        Button {
                            id: dndButton
                            implicitWidth: 32
                            implicitHeight: 28
                            onClicked: NotificationManager.setDoNotDisturb(!NotificationManager.doNotDisturb)
                            ToolTip.visible: hovered
                            ToolTip.text: NotificationManager.doNotDisturb ? "Do not disturb is on" : "Do not disturb"
                            background: Rectangle {
                                radius: 6
                                color: NotificationManager.doNotDisturb
                                    ? (dndButton.hovered ? Themes.accentHover : Themes.accentColor)
                                    : (dndButton.hovered ? Themes.hoverOverlay : "transparent")
                            }
                            contentItem: Text {
                                // mdi bell-off-outline / bell-outline
                                text: String.fromCodePoint(NotificationManager.doNotDisturb ? 0xF009B : 0xF009E)
                                font.family: "Symbols Nerd Font"
                                font.pixelSize: 16
                                color: NotificationManager.doNotDisturb ? Themes.accentTextColor : Themes.textColor
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                            }
                        }
                    }

                    // Empty state
                    ColumnLayout {
                        visible: NotificationManager.notifications.length === 0
                        Layout.fillWidth: true
                        Layout.topMargin: 8
                        Layout.bottomMargin: 8
                        spacing: 4
                        Text {
                            text: "No new notifications"
                            color: Themes.mutedTextColor
                            font.family: Themes.textFont
                            font.pixelSize: 13
                            Layout.alignment: Qt.AlignHCenter
                        }
                        Text {
                            visible: NotificationManager.doNotDisturb
                            text: "Do not disturb is on — only critical alerts pop up"
                            color: Themes.mutedTextColor
                            font.family: Themes.textFont
                            font.pixelSize: 11
                            Layout.alignment: Qt.AlignHCenter
                        }
                    }

                    // List (scrolls past ~380px so the popup stays on screen)
                    ListView {
                        id: notifList
                        visible: count > 0
                        Layout.fillWidth: true
                        Layout.preferredHeight: Math.min(contentHeight, 380)
                        clip: true
                        spacing: 6
                        boundsBehavior: Flickable.StopAtBounds
                        model: notificationModel
                        ScrollBar.vertical: ScrollBar { policy: notifList.contentHeight > notifList.height ? ScrollBar.AsNeeded : ScrollBar.AlwaysOff }

                        delegate: NotificationCard {
                            required property var modelData
                            width: notifList.width
                            entry: modelData
                            now: nowClock.date
                        }
                    }
                }
            }

            // ── Media ────────────────────────────────────────────────────────
            Rectangle {
                // Not `mediaCard.visible`: a child is invisible while its parent is, so that
                // binding could never become true once hidden.
                visible: MediaManager.activePlayer !== null
                Layout.fillWidth: true
                implicitHeight: mediaCard.implicitHeight + 24
                color: Themes.popupBackgroundColor
                radius: 10
                border.width: 1
                border.color: Themes.dividerColor

                MediaCard {
                    id: mediaCard
                    anchors { left: parent.left; right: parent.right; top: parent.top; margins: 12 }
                    color: "transparent"
                }
            }

            // ── Calendar ─────────────────────────────────────────────────────
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: calendar.implicitHeight + 32
                color: Themes.popupBackgroundColor
                radius: 10
                border.width: 1
                border.color: Themes.dividerColor

                CalendarView {
                    id: calendar
                    anchors.fill: parent
                    anchors.margins: 16
                    active: popup.visible
                }
            }
        }

        onVisibleChanged: {
            if (visible) {
                calendar.reset()
                NotificationManager.openCenter()
                grabTimer.start()
            } else {
                NotificationManager.closeCenter()
                menuOpen = false
                closedAt = Date.now()
            }
        }

        // Add a small delay to allow wayland to finish mapping the popupwindow
        // (Don't love this solution and will try to find a better one later)
        Timer {
            id: grabTimer
            interval: 100
            onTriggered: grab.active = true
        }

        // Give focus to popup window to allow for keyboard inputs and clicking off detection
        HyprlandFocusGrab {
            id: grab
            windows: [ popup ]
            onCleared: popup.visible = false
        }
    }
}

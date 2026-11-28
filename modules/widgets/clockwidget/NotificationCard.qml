import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Notifications
import qs.singletons

// One notification in the notification centre. Same layout as the toast
// (NotificationPopup) plus a relative timestamp and its own dismiss button.
Rectangle {
    id: card
    required property var entry
    // Current time, passed in so every card's "5m ago" updates together.
    required property date now

    // Prefer the live notification's text: apps can update a notification in place.
    readonly property var live: entry.ref ?? null
    readonly property string summary: live ? live.summary : (entry.summary ?? "")
    readonly property string body: live ? live.body : (entry.body ?? "")
    readonly property string image: live ? live.image : (entry.image ?? "")
    readonly property var actions: live ? Array.from(live.actions).filter(a => a.identifier !== "default") : []
    readonly property var defaultAction: live ? Array.from(live.actions).find(a => a.identifier === "default") : undefined
    readonly property bool critical: entry.urgency === NotificationUrgency.Critical

    implicitHeight: column.implicitHeight + 16
    radius: 8
    color: hover.hovered ? Themes.tileInactiveHoverColor : Themes.tileInactiveColor
    border.width: critical ? 2 : 0
    border.color: "#ff6633"

    HoverHandler { id: hover }

    // Clicking the card runs the app's default action (e.g. open the chat).
    TapHandler {
        enabled: card.defaultAction !== undefined
        onTapped: NotificationManager.invokeAction(card.defaultAction, card.entry.id)
    }

    ColumnLayout {
        id: column
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 8 }
        spacing: 4

        // ── Header: icon, app, time, dismiss ─────────────────────────────────
        RowLayout {
            Layout.fillWidth: true
            spacing: 6

            IconImage {
                implicitSize: 18
                source: IconResolver.notificationIcon(card.entry.icon, card.entry.desktopEntry, card.entry.appName)
            }
            Text {
                text: card.entry.appName ?? ""
                color: Themes.mutedTextColor
                font.family: Themes.textFont
                font.pixelSize: 12
                elide: Text.ElideRight
                Layout.fillWidth: true
            }
            Text {
                text: NotificationManager.relativeTime(card.entry.timestamp, card.now.getTime())
                color: Themes.mutedTextColor
                font.family: Themes.textFont
                font.pixelSize: 11
            }
            Button {
                id: dismissButton
                implicitWidth: 22
                implicitHeight: 22
                // Only on hover, like Windows; keeps the list calm.
                opacity: hover.hovered || dismissButton.hovered ? 1 : 0
                onClicked: NotificationManager.dismiss(card.entry.id)
                background: Rectangle {
                    radius: 5
                    color: dismissButton.hovered ? Themes.hoverOverlay : "transparent"
                }
                contentItem: Text {
                    text: String.fromCodePoint(0xF0156)   // mdi close
                    font.family: "Symbols Nerd Font"
                    font.pixelSize: 14
                    color: Themes.textColor
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
            }
        }

        // ── Body: optional image + message ───────────────────────────────────
        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            Image {
                visible: card.image !== ""
                Layout.preferredWidth: 44
                Layout.preferredHeight: 44
                Layout.alignment: Qt.AlignTop
                source: card.image
                sourceSize: Qt.size(88, 88)
                fillMode: Image.PreserveAspectFit
                mipmap: true
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                Text {
                    visible: card.summary !== ""
                    text: card.summary
                    color: Themes.textColor
                    font.family: Themes.textFont
                    font.bold: true
                    wrapMode: Text.Wrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }
                Text {
                    visible: card.body !== ""
                    text: card.body
                    color: Themes.textColor
                    font.family: Themes.textFont
                    font.pixelSize: 13
                    wrapMode: Text.Wrap
                    maximumLineCount: 4
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }
            }
        }

        // ── Actions ──────────────────────────────────────────────────────────
        RowLayout {
            visible: card.actions.length > 0
            Layout.fillWidth: true
            Layout.topMargin: 2
            spacing: 6

            Repeater {
                model: card.actions
                Button {
                    id: actionButton
                    required property var modelData
                    Layout.fillWidth: true
                    implicitHeight: 28
                    onClicked: NotificationManager.invokeAction(actionButton.modelData, card.entry.id)
                    background: Rectangle {
                        radius: 6
                        color: actionButton.hovered ? Themes.hoverOverlay : Qt.darker(Themes.tileInactiveColor, 1.2)
                        border.width: 1
                        border.color: Themes.dividerColor
                    }
                    contentItem: Text {
                        text: actionButton.modelData.text
                        color: Themes.textColor
                        font.family: Themes.textFont
                        elide: Text.ElideRight
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }
                }
            }
        }
    }
}

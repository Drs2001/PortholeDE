import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Notifications
import qs.singletons

// One popup for the whole shell, created by Bar.qml while NotificationManager.current
// is set. `entry` is a NotificationManager entry; `screen` is chosen by Bar.qml.
PanelWindow {
    id: notiPopup
    required property var entry
    // Non-null view of entry, so bindings stay quiet during the frame it is cleared.
    readonly property var shown: entry || ({})
    readonly property var actions: entry && entry.ref
        ? Array.from(entry.ref.actions).filter(a => a.identifier !== "default") : []
    readonly property var defaultAction: entry && entry.ref
        ? Array.from(entry.ref.actions).find(a => a.identifier === "default") : undefined

    visible: true
    color: "transparent"

    anchors {
        bottom: true
        right: true
    }

    implicitWidth: 340
    // Round to a whole pixel: a fractional height puts the bottom-anchored
    // surface on a sub-pixel boundary, which makes the whole popup look blurry.
    implicitHeight: Math.round(bodyColumn.implicitHeight)

    margins {
        bottom: 20
        right: 20
    }

    Rectangle {
        id: contentRect
        anchors.fill: parent
        color: Themes.primaryColor
        radius: 10
        // Critical notifications get an accent outline and stay until dismissed.
        border.width: notiPopup.shown.urgency === NotificationUrgency.Critical ? 2 : 0
        border.color: "#ff6633"

        // Hovering pauses the auto-dismiss timer.
        HoverHandler {
            id: hover
        }

        // Clicking the body runs the app's default action (e.g. focus the chat).
        TapHandler {
            enabled: notiPopup.defaultAction !== undefined
            onTapped: NotificationManager.invokeAction(notiPopup.defaultAction, notiPopup.shown.id)
        }

        ColumnLayout {
            id: bodyColumn
            anchors.fill: parent
            spacing: 0

            // ── Header: app icon, name, close ────────────────────────────────
            RowLayout {
                id: topRow
                Layout.fillWidth: true
                Layout.preferredHeight: 34
                Layout.leftMargin: 8
                Layout.topMargin: 6
                Layout.rightMargin: 6
                spacing: 8

                IconImage {
                    implicitSize: 22
                    source: IconResolver.notificationIcon(notiPopup.shown.icon, notiPopup.shown.desktopEntry, notiPopup.shown.appName)
                }
                Text {
                    text: notiPopup.shown.appName ?? ""
                    color: Themes.textColor
                    font.family: Themes.textFont
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }
                Button {
                    id: closeNoti
                    implicitWidth: 20
                    implicitHeight: 20
                    Layout.alignment: Qt.AlignVCenter

                    background: Rectangle {
                        color: closeNoti.hovered ? "red" : "transparent"
                        radius: 5
                    }
                    contentItem: Text {
                        text: "󰅚"   // mdi close (matches taskbar window previews)
                        color: Themes.textColor
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }

                    onClicked: NotificationManager.dismissCurrent()
                }
            }

            // ── Body: optional image + message ───────────────────────────────
            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 10
                Layout.rightMargin: 10
                Layout.bottomMargin: 10
                Layout.topMargin: 2
                spacing: 10

                Image {
                    visible: notiPopup.shown.image != ""
                    Layout.preferredHeight: 48
                    Layout.preferredWidth: 48
                    Layout.alignment: Qt.AlignTop
                    source: notiPopup.shown.image ?? ""
                    sourceSize: Qt.size(96, 96)   // render at 2x for a crisp downscale
                    fillMode: Image.PreserveAspectFit
                    mipmap: true
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 2

                    // Title (summary) — bold, like a Windows toast.
                    Text {
                        visible: notiPopup.shown.summary != ""
                        text: notiPopup.shown.summary ?? ""
                        color: Themes.textColor
                        font.family: Themes.textFont
                        font.bold: true
                        wrapMode: Text.Wrap
                        maximumLineCount: 2
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }
                    Text {
                        visible: notiPopup.shown.body != ""
                        text: notiPopup.shown.body ?? ""
                        color: Themes.textColor
                        font.family: Themes.textFont
                        // Wrap within the fixed width (breaks long unbroken strings
                        // too) and cap the height so a huge message can't grow off
                        // screen.
                        wrapMode: Text.Wrap
                        maximumLineCount: 5
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }
                }
            }

            // ── Actions (e.g. "Reply", "Mark as read") ───────────────────────
            RowLayout {
                visible: notiPopup.actions.length > 0
                Layout.fillWidth: true
                Layout.leftMargin: 10
                Layout.rightMargin: 10
                Layout.bottomMargin: 10
                spacing: 6

                Repeater {
                    model: notiPopup.actions

                    Button {
                        id: actionButton
                        required property var modelData
                        Layout.fillWidth: true
                        implicitHeight: 28

                        background: Rectangle {
                            color: actionButton.hovered ? Themes.primaryHoverColor : Qt.darker(Themes.primaryColor, 1.15)
                            radius: 6
                        }
                        contentItem: Text {
                            text: actionButton.modelData.text
                            color: Themes.textColor
                            font.family: Themes.textFont
                            elide: Text.ElideRight
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                        }
                        onClicked: NotificationManager.invokeAction(actionButton.modelData, notiPopup.shown.id)
                    }
                }
            }
        }
    }

    Timer {
        id: dismissTimer
        interval: NotificationManager.timeoutFor(notiPopup.entry)
        running: interval > 0 && !hover.hovered
        onTriggered: NotificationManager.hideCurrent()
    }
}

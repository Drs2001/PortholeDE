import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Mpris
import qs.singletons

// "Now playing" card in the notification centre: art, title/artist, transport
// controls and a seekable progress bar. Hidden when no player has a track.
Rectangle {
    id: card
    readonly property var player: MediaManager.activePlayer

    visible: player !== null
    // Based on `player`, not `visible` (which is also false while a parent is hidden).
    implicitHeight: player !== null ? content.implicitHeight + 20 : 0
    radius: 10
    color: Themes.tileInactiveColor

    // MprisPlayer.position isn't notifiable (it would flood D-Bus), so ask it to
    // refresh once a second — only while the card is on screen and playing.
    Timer {
        interval: 1000
        repeat: true
        running: card.visible && card.player !== null && card.player.isPlaying && card.player.positionSupported
        triggeredOnStart: true
        onTriggered: card.player.positionChanged()
    }

    ColumnLayout {
        id: content
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 10 }
        spacing: 8

        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            // Album art, or a music note when the player gives none.
            ClippingRectangle {
                Layout.preferredWidth: 56
                Layout.preferredHeight: 56
                radius: 6
                color: Themes.tileInactiveHoverColor

                Image {
                    id: art
                    anchors.fill: parent
                    source: card.player?.trackArtUrl ?? ""
                    sourceSize: Qt.size(112, 112)
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    visible: status === Image.Ready
                }
                Text {
                    anchors.centerIn: parent
                    visible: art.status !== Image.Ready
                    text: String.fromCodePoint(0xF075A)   // mdi music-note
                    font.family: "Symbols Nerd Font"
                    font.pixelSize: 26
                    color: Themes.mutedTextColor
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1

                Text {
                    text: card.player?.trackTitle || "Unknown title"
                    color: Themes.textColor
                    font.family: Themes.textFont
                    font.pixelSize: 14
                    font.bold: true
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }
                Text {
                    visible: text !== ""
                    text: card.player?.trackArtist ?? ""
                    color: Themes.mutedTextColor
                    font.family: Themes.textFont
                    font.pixelSize: 12
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }
                // Source app; click to switch when several players are active.
                Button {
                    id: playerSwitch
                    padding: 0
                    enabled: MediaManager.players.length > 1
                    Layout.fillWidth: true
                    onClicked: MediaManager.nextPlayer()
                    background: Item {}
                    contentItem: Text {
                        text: (card.player?.identity ?? "")
                              + (MediaManager.players.length > 1 ? "  ·  " + (MediaManager.players.indexOf(card.player) + 1) + "/" + MediaManager.players.length + "  " + String.fromCodePoint(0xF0E7E) : "")
                        color: playerSwitch.hovered && playerSwitch.enabled ? Themes.textColor : Themes.mutedTextColor
                        font.family: Themes.textFont
                        font.pixelSize: 11
                        elide: Text.ElideRight
                    }
                    ToolTip.visible: hovered && enabled
                    ToolTip.text: "Switch player"
                }
            }
        }

        // Progress: elapsed · bar · length. Click/drag to seek when supported.
        RowLayout {
            visible: card.player !== null && card.player.lengthSupported && card.player.length > 0
            Layout.fillWidth: true
            spacing: 8

            Text {
                text: MediaManager.formatTime(seekBar.pressed ? seekBar.value : card.player?.position ?? 0)
                color: Themes.mutedTextColor
                font.family: Themes.textFont
                font.pixelSize: 11
            }
            Slider {
                id: seekBar
                Layout.fillWidth: true
                from: 0
                to: card.player?.length ?? 1
                value: card.player?.position ?? 0
                enabled: !!card.player?.canSeek
                onMoved: card.player.position = seekBar.value

                background: Rectangle {
                    x: seekBar.leftPadding
                    y: seekBar.topPadding + seekBar.availableHeight / 2 - height / 2
                    width: seekBar.availableWidth
                    height: 4
                    radius: 2
                    color: Themes.dividerColor
                    Rectangle {
                        width: seekBar.visualPosition * parent.width
                        height: parent.height
                        radius: 2
                        color: Themes.accentColor
                    }
                }
                handle: Rectangle {
                    x: seekBar.leftPadding + seekBar.visualPosition * (seekBar.availableWidth - width)
                    y: seekBar.topPadding + seekBar.availableHeight / 2 - height / 2
                    implicitWidth: 12
                    implicitHeight: 12
                    radius: 6
                    color: "#f6f6f6"
                    visible: seekBar.enabled && (seekBar.hovered || seekBar.pressed)
                }
            }
            Text {
                text: MediaManager.formatTime(card.player?.length ?? 0)
                color: Themes.mutedTextColor
                font.family: Themes.textFont
                font.pixelSize: 11
            }
        }

        // Transport controls
        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: 18

            Repeater {
                model: [
                    { glyph: 0xF04AE, action: "previous", size: 22 },
                    { glyph: 0, action: "toggle", size: 30 },
                    { glyph: 0xF04AD, action: "next", size: 22 },
                ]
                delegate: Button {
                    id: transportButton
                    required property var modelData
                    readonly property bool isToggle: modelData.action === "toggle"
                    enabled: !card.player ? false
                        : modelData.action === "previous" ? card.player.canGoPrevious
                        : modelData.action === "next" ? card.player.canGoNext
                        : card.player.canTogglePlaying
                    implicitWidth: isToggle ? 44 : 36
                    implicitHeight: isToggle ? 44 : 36

                    onClicked: {
                        if (modelData.action === "previous") card.player.previous()
                        else if (modelData.action === "next") card.player.next()
                        else card.player.togglePlaying()
                    }

                    background: Rectangle {
                        radius: width / 2
                        color: transportButton.isToggle
                            ? (transportButton.hovered ? Themes.accentHover : Themes.accentColor)
                            : (transportButton.hovered ? Themes.hoverOverlay : "transparent")
                    }
                    contentItem: Text {
                        text: String.fromCodePoint(transportButton.isToggle
                            ? (card.player?.isPlaying ? 0xF03E4 : 0xF040A)   // mdi pause / play
                            : transportButton.modelData.glyph)
                        font.family: "Symbols Nerd Font"
                        font.pixelSize: transportButton.modelData.size
                        color: transportButton.isToggle ? Themes.accentTextColor : Themes.textColor
                        opacity: transportButton.enabled ? 1 : 0.4
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }
                }
            }
        }
    }
}

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import qs.singletons

// Wi-Fi page of the quick settings stack (pushed by NetworkMenuButton).
// Scanning runs only while this page is open.
Item {
    id: networkMenu
    required property var stack
    implicitHeight: 340

    // Only one row is expanded at a time (its password field / actions).
    property string expandedName: ""

    // While a row is expanded the user is interacting with it (e.g. typing a
    // password), so freeze the list order; otherwise every scan result re-sorts
    // the list under the cursor. Scanning keeps running: with the scanner off,
    // Quickshell only reports the connected network, which would empty the list.
    property var frozenNetworks: []
    readonly property bool interacting: expandedName !== ""

    function toggleRow(name) {
        if (expandedName === name) {
            expandedName = ""
        } else {
            // Snapshot BEFORE flipping `interacting`, so the model never sees an empty list.
            if (!interacting) frozenNetworks = NetworkManager.networks.slice()
            expandedName = name
        }
    }

    Component.onCompleted: NetworkManager.setScanning(true)
    Component.onDestruction: NetworkManager.setScanning(false)

    // ScriptModel diffs each new list against the previous one and keeps the
    // delegate for every network that is still present (reorders become moves),
    // so rows - and a half-typed password - are not destroyed on each update.
    ScriptModel {
        id: networkModel
        values: {
            if (!networkMenu.interacting) return NetworkManager.networks
            // Frozen order, minus networks that have since disappeared.
            var live = NetworkManager.networks
            return networkMenu.frozenNetworks.filter(n => live.indexOf(n) !== -1)
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        // ── Header: back, title, toggle ──────────────────────────────────────
        RowLayout {
            Layout.fillWidth: true
            Layout.margins: 8
            spacing: 6

            Button {
                id: backButton
                implicitHeight: 32
                implicitWidth: 32
                contentItem: Text {
                    font.pixelSize: 18
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    font.family: "Symbols Nerd Font"
                    text: String.fromCodePoint(0xF060)   // arrow-left, same glyph as the Bluetooth page
                    color: Themes.textColor
                }
                background: Rectangle {
                    color: backButton.hovered ? Themes.hoverOverlay : "transparent"
                    radius: 6
                }
                onClicked: stack.pop()
            }

            Text {
                font.family: Themes.textFont
                text: "Wi-Fi"
                color: Themes.textColor
                font.pixelSize: 15
                font.bold: true
                verticalAlignment: Text.AlignVCenter
                Layout.fillWidth: true
            }

            // Windows 11 style toggle (same as the Bluetooth page).
            Switch {
                id: toggleSwitch
                enabled: NetworkManager.wifiHardwareEnabled
                checked: NetworkManager.wifiEnabled
                onClicked: NetworkManager.toggleWifi()

                indicator: Rectangle {
                    implicitWidth: 44
                    implicitHeight: 24
                    x: toggleSwitch.width - width - toggleSwitch.rightPadding
                    y: toggleSwitch.topPadding + (toggleSwitch.availableHeight - height) / 2
                    radius: 12
                    color: toggleSwitch.checked ? Themes.accentColor : "transparent"
                    border.width: 2
                    border.color: toggleSwitch.checked ? Themes.accentColor : Themes.mutedTextColor

                    Rectangle {
                        x: toggleSwitch.checked ? parent.width - width - 3 : 3
                        anchors.verticalCenter: parent.verticalCenter
                        width: 16
                        height: 16
                        radius: 8
                        color: toggleSwitch.checked ? Themes.accentTextColor : Themes.mutedTextColor
                        Behavior on x { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
                    }
                }
            }
        }

        // ── Off / unavailable state ──────────────────────────────────────────
        Item {
            visible: !NetworkManager.wifiDevice || !NetworkManager.wifiEnabled
            Layout.fillWidth: true
            Layout.fillHeight: true

            ColumnLayout {
                anchors.centerIn: parent
                width: parent.width - 40
                spacing: 10

                Text {
                    text: String.fromCodePoint(0xF092E)   // mdi wifi-strength-off-outline
                    font.family: "Symbols Nerd Font"
                    font.pixelSize: 44
                    color: Themes.mutedTextColor
                    Layout.alignment: Qt.AlignHCenter
                }
                Text {
                    font.family: Themes.textFont
                    text: !NetworkManager.wifiDevice ? "No Wi-Fi adapter"
                        : !NetworkManager.wifiHardwareEnabled ? "Wi-Fi is blocked"
                        : "Wi-Fi is off"
                    color: Themes.textColor
                    font.bold: true
                    font.pixelSize: 16
                    Layout.alignment: Qt.AlignHCenter
                }
                Text {
                    font.family: Themes.textFont
                    text: !NetworkManager.wifiDevice ? "No wireless device was found."
                        : !NetworkManager.wifiHardwareEnabled ? "A hardware switch or airplane mode is blocking Wi-Fi."
                        : "Turn on Wi-Fi with the toggle above to see nearby networks."
                    color: Themes.mutedTextColor
                    font.pixelSize: 12
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                    horizontalAlignment: Text.AlignHCenter
                }
            }
        }

        // ── Network list ─────────────────────────────────────────────────────
        ScrollView {
            id: scroll
            visible: !!NetworkManager.wifiDevice && NetworkManager.wifiEnabled
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.rightMargin: 8
            Layout.leftMargin: 8

            contentWidth: availableWidth
            ScrollBar.vertical.policy: ScrollBar.AsNeeded

            ColumnLayout {
                width: parent.width
                spacing: 4

                Text {
                    visible: NetworkManager.networks.length === 0
                    font.family: Themes.textFont
                    text: "Looking for networks…"
                    color: Themes.mutedTextColor
                    font.pixelSize: 12
                    Layout.fillWidth: true
                    Layout.topMargin: 12
                    horizontalAlignment: Text.AlignHCenter
                }

                Repeater {
                    model: networkModel
                    delegate: WifiNetworkButton {
                        required property var modelData
                        network: modelData
                        expanded: networkMenu.expandedName === modelData.name
                        onToggleExpanded: networkMenu.toggleRow(modelData.name)
                        Layout.fillWidth: true
                    }
                }
            }
        }

        // ── Footer: scan status ──────────────────────────────────────────────
        Rectangle {
            visible: !!NetworkManager.wifiDevice && NetworkManager.wifiEnabled
            Layout.fillWidth: true
            Layout.preferredHeight: 44
            color: "transparent"

            Rectangle {
                anchors { top: parent.top; left: parent.left; right: parent.right }
                height: 1
                color: Themes.dividerColor
            }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 14
                anchors.rightMargin: 8
                spacing: 8

                Text {
                    font.family: Themes.textFont
                    text: NetworkManager.scanning ? "Scanning…" : ""
                    color: Themes.mutedTextColor
                    font.pixelSize: 12
                    Layout.alignment: Qt.AlignVCenter
                }

                Item { Layout.fillWidth: true }
            }
        }
    }
}

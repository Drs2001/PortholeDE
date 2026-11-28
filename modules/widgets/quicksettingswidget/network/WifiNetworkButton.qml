import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Networking
import qs.singletons

// One Wi-Fi network row: signal | name + status. Click to expand for
// Connect (with a password field when needed) / Disconnect / Forget.
Item {
    id: networkRoot
    required property var network
    property bool expanded: false
    signal toggleExpanded()

    // Set when a connection attempt fails; cleared on the next attempt.
    property string errorText: ""
    // A saved network whose stored password was rejected needs a new one.
    property bool askPassword: false

    readonly property bool secured: NetworkManager.isSecured(network)
    readonly property bool enterprise: NetworkManager.isEnterprise(network)
    readonly property bool busy: network.stateChanging || network.state === ConnectionState.Connecting
    readonly property bool needsPassword: secured && !enterprise && (!network.known || askPassword)

    width: parent.width
    implicitHeight: column.implicitHeight

    function statusText() {
        if (network.connected) return "Connected" + (network.state === ConnectionState.Disconnecting ? " — disconnecting…" : "")
        if (busy) return "Connecting…"
        if (errorText) return errorText
        if (network.known) return "Saved"
        if (enterprise) return "Enterprise (set up in network settings)"
        return secured ? "Secured" : "Open"
    }

    function connect() {
        errorText = ""
        if (needsPassword) {
            if (passwordField.text.length === 0) { passwordField.forceActiveFocus(); return }
            network.connectWithPsk(passwordField.text)
        } else {
            network.connect()
        }
    }

    onExpandedChanged: {
        if (expanded && needsPassword) Qt.callLater(() => passwordField.forceActiveFocus())
        if (!expanded) passwordField.text = ""
    }

    Connections {
        target: networkRoot.network
        function onConnectionFailed(reason) {
            networkRoot.errorText = NetworkManager.failReasonText(reason)
            if (reason === ConnectionFailReason.NoSecrets && networkRoot.secured) networkRoot.askPassword = true
            if (!networkRoot.expanded) networkRoot.toggleExpanded()
        }
        function onConnectedChanged() {
            if (networkRoot.network.connected) {
                networkRoot.errorText = ""
                networkRoot.askPassword = false
                passwordField.text = ""
                if (networkRoot.expanded) networkRoot.toggleExpanded()
            }
        }
    }

    Column {
        id: column
        width: parent.width

        // ── Network row ──────────────────────────────────────────────────────
        Button {
            id: rowButton
            width: parent.width
            implicitHeight: 50
            padding: 0
            onClicked: networkRoot.toggleExpanded()

            background: Rectangle {
                color: rowButton.hovered || networkRoot.expanded ? Themes.hoverOverlay : "transparent"
                radius: 6
            }

            contentItem: Item {
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 10
                    spacing: 12

                    // Explicit symbols font: fallback can pick another font's broken glyph.
                    Text {
                        text: NetworkManager.signalGlyph(network.signalStrength, networkRoot.secured)
                        font.family: "Symbols Nerd Font"
                        font.pixelSize: 22
                        color: network.connected ? Themes.accentColor : Themes.textColor
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        Layout.preferredWidth: 28
                        Layout.alignment: Qt.AlignVCenter
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0
                        Text {
                            text: network.name
                            color: Themes.textColor
                            font.family: Themes.textFont
                            font.pixelSize: 14
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                        }
                        Text {
                            text: networkRoot.statusText()
                            color: network.connected ? Themes.accentColor
                                 : networkRoot.errorText ? "#ff6666"
                                 : Themes.mutedTextColor
                            font.family: Themes.textFont
                            font.pixelSize: 12
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                        }
                    }
                }
            }
        }

        // ── Revealer: password + actions ─────────────────────────────────────
        Item {
            id: revealer
            width: parent.width
            height: networkRoot.expanded ? revealColumn.implicitHeight + 10 : 0
            clip: true
            Behavior on height { NumberAnimation { duration: 200; easing.type: Easing.InOutQuad } }
            opacity: networkRoot.expanded ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 150 } }

            ColumnLayout {
                id: revealColumn
                anchors { left: parent.left; right: parent.right; top: parent.top }
                anchors.leftMargin: 10
                anchors.rightMargin: 10
                anchors.topMargin: 4
                spacing: 8

                TextField {
                    id: passwordField
                    visible: networkRoot.needsPassword && !network.connected
                    Layout.fillWidth: true
                    implicitHeight: 34
                    echoMode: showPassword.checked ? TextInput.Normal : TextInput.Password
                    placeholderText: "Network password"
                    placeholderTextColor: Themes.mutedTextColor
                    color: Themes.textColor
                    font.family: Themes.textFont
                    font.pixelSize: 13
                    leftPadding: 10
                    rightPadding: 36
                    enabled: !networkRoot.busy
                    // Ctrl+A / Ctrl+V / Ctrl+X work as usual. Ctrl+C is blocked by Qt while the
                    // password is hidden (by design) and works once it's shown with the eye.
                    selectByMouse: true
                    selectionColor: Themes.accentColor
                    selectedTextColor: Themes.accentTextColor
                    onAccepted: networkRoot.connect()
                    Keys.onEscapePressed: networkRoot.toggleExpanded()

                    background: Rectangle {
                        radius: 6
                        color: Themes.tileInactiveColor
                        border.width: passwordField.activeFocus ? 2 : 1
                        border.color: passwordField.activeFocus ? Themes.accentColor : Themes.dividerColor
                    }

                    // Show/hide password
                    Button {
                        id: showPassword
                        checkable: true
                        anchors { right: parent.right; verticalCenter: parent.verticalCenter; rightMargin: 4 }
                        implicitWidth: 28
                        implicitHeight: 28
                        focusPolicy: Qt.NoFocus
                        contentItem: Text {
                            text: String.fromCodePoint(showPassword.checked ? 0xF0209 : 0xF0208) // mdi eye-off / eye
                            font.family: "Symbols Nerd Font"
                            font.pixelSize: 16
                            color: Themes.mutedTextColor
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                        }
                        background: Rectangle {
                            radius: 4
                            color: showPassword.hovered ? Themes.hoverOverlay : "transparent"
                        }
                    }
                }

                RowLayout {
                    layoutDirection: Qt.RightToLeft
                    Layout.fillWidth: true
                    spacing: 8

                    // Primary action pill (accent) — connect / disconnect.
                    Button {
                        id: connectButton
                        visible: !networkRoot.enterprise || network.known || network.connected
                        enabled: !networkRoot.busy
                        implicitHeight: 30
                        leftPadding: 16
                        rightPadding: 16
                        onClicked: network.connected ? network.disconnect() : networkRoot.connect()
                        contentItem: Text {
                            text: network.connected ? "Disconnect" : networkRoot.busy ? "Connecting…" : "Connect"
                            font.family: Themes.textFont
                            font.pixelSize: 13
                            color: network.connected ? Themes.textColor : Themes.accentTextColor
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                        }
                        background: Rectangle {
                            radius: 6
                            opacity: connectButton.enabled ? 1 : 0.6
                            color: network.connected
                                ? (connectButton.hovered ? Themes.tileInactiveHoverColor : Themes.tileInactiveColor)
                                : (connectButton.hovered ? Themes.accentHover : Themes.accentColor)
                        }
                    }

                    // Secondary pill — forget a saved network.
                    Button {
                        id: forgetButton
                        visible: network.known
                        implicitHeight: 30
                        leftPadding: 16
                        rightPadding: 16
                        onClicked: {
                            networkRoot.errorText = ""
                            networkRoot.askPassword = false
                            network.forget()
                        }
                        contentItem: Text {
                            text: "Forget"
                            font.family: Themes.textFont
                            font.pixelSize: 13
                            color: Themes.textColor
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                        }
                        background: Rectangle {
                            radius: 6
                            color: forgetButton.hovered ? Themes.tileInactiveHoverColor : Themes.tileInactiveColor
                        }
                    }

                    Item { Layout.fillWidth: true }
                }
            }
        }
    }
}

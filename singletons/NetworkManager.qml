pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Networking

// Wi-Fi / wired state for the shell, on top of Quickshell.Networking (NetworkManager
// over D-Bus, so no nmcli polling). The Wi-Fi menu turns the scanner on while open.
Singleton {
    id: root

    readonly property var devices: Array.from(Networking.devices.values)
    readonly property var wifiDevice: devices.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property var wiredDevice: devices.find(d => d.type === DeviceType.Wired) ?? null

    readonly property bool wifiEnabled: Networking.wifiEnabled
    // False when Wi-Fi is blocked by a hardware switch / rfkill.
    readonly property bool wifiHardwareEnabled: Networking.wifiHardwareEnabled
    readonly property bool scanning: !!wifiDevice?.scannerEnabled

    // Visible networks: connected first, then saved, then by signal strength.
    readonly property var networks: {
        if (!wifiDevice || !wifiEnabled) return []
        var list = Array.from(wifiDevice.networks.values).filter(n => n.name && n.name.length > 0)
        return list.slice().sort((a, b) => {
            if (a.connected !== b.connected) return a.connected ? -1 : 1
            if (a.known !== b.known) return a.known ? -1 : 1
            return b.signalStrength - a.signalStrength
        })
    }

    readonly property var activeWifi: networks.find(n => n.connected) ?? null

    function toggleWifi() {
        Networking.wifiEnabled = !Networking.wifiEnabled
    }

    function setScanning(on) {
        if (wifiDevice) wifiDevice.scannerEnabled = on
    }

    function isSecured(network) {
        return network.security !== WifiSecurityType.Open && network.security !== WifiSecurityType.Owe
    }

    // WPA-Enterprise needs a username/certificate, which this menu doesn't collect.
    function isEnterprise(network) {
        var s = network.security
        return s === WifiSecurityType.Wpa2Eap || s === WifiSecurityType.WpaEap
            || s === WifiSecurityType.Wpa3SuiteB192 || s === WifiSecurityType.Leap
            || s === WifiSecurityType.DynamicWep
    }

    // MDI wifi-strength glyphs; the "-lock" variant for secured networks.
    function signalGlyph(strength, secured) {
        var level = strength >= 0.8 ? 4 : strength >= 0.55 ? 3 : strength >= 0.3 ? 2 : strength > 0.05 ? 1 : 0
        if (level === 0) return String.fromCodePoint(secured ? 0xF092C : 0xF092F)
        var base = [0, 0xF091F, 0xF0922, 0xF0925, 0xF0928][level]
        return String.fromCodePoint(secured ? base + 2 : base)
    }

    function failReasonText(reason) {
        switch (reason) {
        case ConnectionFailReason.NoSecrets:       return "Wrong password"
        case ConnectionFailReason.WifiAuthTimeout: return "Authentication timed out"
        case ConnectionFailReason.WifiNetworkLost: return "Network went out of range"
        case ConnectionFailReason.WifiClientDisconnected:
        case ConnectionFailReason.WifiClientFailed: return "Couldn't connect"
        default:                                    return "Couldn't connect"
        }
    }
}

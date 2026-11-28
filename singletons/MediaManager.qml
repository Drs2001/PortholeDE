pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Mpris

// MPRIS media players (Spotify, browsers, mpv, ...) for the quick settings media card.
Singleton {
    id: root

    // Players that are actually showing something (skip idle ones with no track).
    readonly property var players: Array.from(Mpris.players.values).filter(p => p.trackTitle || p.isPlaying)

    // The player the user picked with the switch button, by D-Bus name (survives list changes).
    property string pinnedPlayer: ""

    // Shown player: the pinned one if it's still around, else a playing one, else the first.
    readonly property var activePlayer: players.find(p => p.dbusName === pinnedPlayer)
        ?? players.find(p => p.isPlaying)
        ?? players[0]
        ?? null

    function nextPlayer() {
        if (players.length < 2) return
        var i = players.indexOf(activePlayer)
        pinnedPlayer = players[(i + 1) % players.length].dbusName
    }

    // "3:07" / "1:02:45"
    function formatTime(seconds) {
        if (!(seconds > 0)) return "0:00"
        var s = Math.floor(seconds % 60), m = Math.floor(seconds / 60) % 60, h = Math.floor(seconds / 3600)
        var mm = h > 0 && m < 10 ? "0" + m : "" + m
        return (h > 0 ? h + ":" : "") + mm + ":" + (s < 10 ? "0" + s : s)
    }
}

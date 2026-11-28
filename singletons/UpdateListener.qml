pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

// Counts pending updates every 10 minutes (and once at startup).
// - Repo packages: `checkupdates` (pacman-contrib) syncs a private copy of the
//   package DB, so the count is current without touching the system DB (a plain
//   `pacman -Qu` only sees whatever the last `pacman -Sy` downloaded).
// - AUR packages: whichever AUR helper is installed (yay, then paru).
Singleton {
  id: root
  property int base_packages: 0
  property int aur_packages: 0

  function check() {
    base_packages_check.running = true
    aur_packages_check.running = true
  }

  function count(text) {
    var n = parseInt(text)
    return isNaN(n) ? 0 : n
  }

  Process {
    id: base_packages_check
    command: ["sh", "-c", "checkupdates 2>/dev/null | wc -l"]
    running: true

    stdout: StdioCollector {
      onStreamFinished: root.base_packages = root.count(this.text)
    }
  }

  Process {
    id: aur_packages_check
    command: ["sh", "-c", `
      if command -v yay >/dev/null; then yay -Qua 2>/dev/null
      elif command -v paru >/dev/null; then paru -Qua 2>/dev/null
      fi | wc -l
    `]
    running: true

    stdout: StdioCollector {
      onStreamFinished: root.aur_packages = root.count(this.text)
    }
  }

  Timer {
    interval: 600000
    running: true
    repeat: true
    onTriggered: root.check()
  }
}

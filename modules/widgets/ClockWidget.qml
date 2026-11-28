import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import qs.modules.widgets.clockwidget
import qs.singletons

Button{
  id: clockButton
  property bool menuOpen: false
  property double closedAt: 0   // when the popup last closed (see onClicked)

  implicitHeight: parent.height

  background: Rectangle {
    color: clockButton.hovered ? Themes.barHoverColor : "transparent"
    radius: 5
  }

  // Add SystemClock component
  SystemClock {
    id: clock
    enabled: true
    precision: SystemClock.Minutes // Updates every minute
  }

  contentItem: Text {
      text: Qt.formatDateTime(clock.date, "h:mm AP\nM/dd/yyyy")
      color: Themes.textColor
      font.family: Themes.textFont
      font.pixelSize: 14
      horizontalAlignment: Text.AlignRight
      verticalAlignment: Text.AlignVCenter
    }
  

  onClicked: {
    // A press outside the popup clears its focus grab and hides it before this
    // click lands; without the closedAt check that same click would reopen it.
    if (menuOpen) {
      popupLoader.item.visible = false
      menuOpen = false
    } else if (Date.now() - closedAt > 300) {
      popupLoader.item.visible = true
      menuOpen = true
    }
  }

  CalendarPopup {
    id: popupLoader
  }
}

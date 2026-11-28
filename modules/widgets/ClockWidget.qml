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

  // Time/date, plus a notification indicator: bell-off while Do Not Disturb is on,
  // otherwise an accent badge with the number of unseen notifications.
  contentItem: RowLayout {
    spacing: 8

    Text {
      text: Qt.formatDateTime(clock.date, "h:mm AP\nM/dd/yyyy")
      color: Themes.textColor
      font.family: Themes.textFont
      font.pixelSize: 14
      horizontalAlignment: Text.AlignRight
      verticalAlignment: Text.AlignVCenter
      Layout.alignment: Qt.AlignVCenter
    }

    Text {
      visible: NotificationManager.doNotDisturb
      text: String.fromCodePoint(0xF009B)   // mdi bell-off-outline
      font.family: "Symbols Nerd Font"
      font.pixelSize: 16
      color: Themes.textColor
      Layout.alignment: Qt.AlignVCenter
    }

    Rectangle {
      visible: !NotificationManager.doNotDisturb && NotificationManager.unreadCount > 0
      Layout.alignment: Qt.AlignVCenter
      implicitHeight: 18
      implicitWidth: Math.max(18, badgeText.implicitWidth + 10)
      radius: 9
      color: Themes.accentColor

      Text {
        id: badgeText
        anchors.centerIn: parent
        text: NotificationManager.unreadCount > 99 ? "99+" : NotificationManager.unreadCount
        color: Themes.accentTextColor
        font.family: Themes.textFont
        font.pixelSize: 11
        font.bold: true
      }
    }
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

  NotificationCenterPopup {
    id: popupLoader
  }
}

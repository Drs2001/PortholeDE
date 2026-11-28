import QtQuick
import QtQuick.Controls
import Quickshell
import qs.modules.widgets.systemtraywidget
import qs.singletons

Button {
    id: sysTrayButton
    property bool menuOpen: false
    property double closedAt: 0   // when the popup last closed (see onClicked)

    implicitWidth: 32
    implicitHeight: parent.height

    contentItem: Text {
        id: arrowIcon
        text: "\uf077"
        font.pixelSize: 16
        color: Themes.textColor
        rotation: menuOpen ? 180 : 0
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        
        Behavior on rotation {
            NumberAnimation { duration: 200; easing.type: Easing.OutCubic }
        }
    }

    background: Rectangle {
        color: sysTrayButton.hovered ? Themes.barHoverColor : "transparent"
        radius: 6
    }

    onClicked: {
        // A press outside the popup clears its focus grab and hides it before this
        // click lands; without the closedAt check that same click would reopen it.
        if (menuOpen) {
            trayPopup.visible = false
            menuOpen = false
        } else if (Date.now() - closedAt > 300) {
            trayPopup.visible = true
            menuOpen = true
        }
    }

    SystemTrayPopup{
        id: trayPopup
    }
}
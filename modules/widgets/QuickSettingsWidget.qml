import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Pipewire
import qs.modules.widgets.quicksettingswidget
import qs.modules.widgets.quicksettingswidget.indicators
import qs.singletons

Button {
    id: root
    property bool menuOpen: false
    property double closedAt: 0   // when the popup last closed (see onClicked)

    implicitHeight: parent.height

    contentItem: RowLayout{
        spacing: 8
        NetworkIndicator{
            id: networkIndicator
            Layout.alignment: Qt.AlignHCenter
        }
        VolumeIndicator {
            id: volumeIndicator
            Layout.alignment: Qt.AlignHCenter
        }
        BatteryIndicator{
            id: batteryIndicator
            visible: PowerManager.isLaptop
        }
    }

    background: Rectangle {
        color: root.hovered ? Themes.barHoverColor : "transparent"
        radius: 6
    }

    onClicked: {
        // A press outside the popup clears its focus grab and hides it before this
        // click lands; without the closedAt check that same click would reopen it.
        if (menuOpen) {
            popup.visible = false
            menuOpen = false
        } else if (Date.now() - closedAt > 300) {
            popup.visible = true
            menuOpen = true
        }
    }

    QuickSettingsPopup{
        id: popup
    }
}
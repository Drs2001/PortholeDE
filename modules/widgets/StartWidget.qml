import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import qs.modules.widgets.startwidget
import qs.singletons

Button {
    id: root

    property string imageSource: "root:/assets/archlogo.svg"
    property string alternateImageSource: "root:/assets/toothless.gif"
    property bool menuOpen: false
    property double closedAt: 0   // when the popup last closed (see onClicked)

    contentItem: AnimatedImage {
        id: buttonImage
        anchors.centerIn: parent
        source: root.imageSource
        width: root.imageSize
        height: root.imageSize
        fillMode: Image.PreserveAspectFit
        playing: root.imageSource.endsWith(".gif")
        paused: false
    }

    background: Rectangle {
        color: root.hovered ? Themes.barHoverColor : "transparent"
        radius: 6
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

    StartPopup{
        id: popupLoader
    }

    // *** Easter Egg :) ***
    onPressAndHold: {
        holdTimer.start()
    }

    onReleased: {
        holdTimer.stop()
    }

    Timer {
        id: holdTimer
        interval: 5000 
        repeat: false
        onTriggered: {
            var temp = root.imageSource
            root.imageSource = root.alternateImageSource
            root.alternateImageSource = temp
        }
    }
    //*********************
}
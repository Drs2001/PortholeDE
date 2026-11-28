import QtQuick
import QtQuick.Controls
import qs.singletons

// Volume slider in the shell's standard style (accent fill, round handle, value
// bubble while hovered/dragged). Emits `moved` with the new value; the caller
// applies it, so the slider always reflects the real device volume.
// (Same look as the sliders in MainMenu/AudioMenu — they can adopt this later.)
Slider {
    id: control
    from: 0
    to: 1.5
    stepSize: 0.01

    background: Rectangle {
        x: control.leftPadding
        y: control.topPadding + control.availableHeight / 2 - height / 2
        implicitWidth: 200
        implicitHeight: 4
        width: control.availableWidth
        height: implicitHeight
        radius: 2
        color: "#bdbebf"

        Rectangle {
            width: control.visualPosition * parent.width
            height: parent.height
            color: Themes.accentColor
            radius: 2
        }
    }

    handle: Rectangle {
        x: control.leftPadding + control.visualPosition * (control.availableWidth - width)
        y: control.topPadding + control.availableHeight / 2 - height / 2
        implicitWidth: 20
        implicitHeight: 20
        radius: 13
        color: control.pressed ? "#f0f0f0" : "#f6f6f6"
        border.color: "#bdbebf"

        Popup {
            popupType: Popup.Item
            y: -height - 10
            x: (parent.width - width) / 2
            visible: handleHover.hovered || control.pressed
            closePolicy: Popup.NoAutoClose

            background: Rectangle {
                implicitWidth: 40
                implicitHeight: 20
                color: Themes.primaryColor
                radius: 5
            }

            contentItem: Text {
                font.family: Themes.textFont
                horizontalAlignment: Text.AlignHCenter
                text: Math.round(control.value * 100)
                color: Themes.textColor
            }
        }

        HoverHandler {
            id: handleHover
        }
    }
}

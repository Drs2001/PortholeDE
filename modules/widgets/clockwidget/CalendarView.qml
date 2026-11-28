import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import qs.singletons

// Month calendar (date header, month navigation, day grid). Used at the bottom of
// the notification centre. Call reset() when it is shown to jump to this month.
Item {
    id: calendar
    property int month: new Date().getMonth()
    property int year: new Date().getFullYear()
    readonly property var monthNames: [
        "January", "February", "March", "April", "May", "June",
        "July", "August", "September", "October", "November", "December"
    ]
    property bool active: true

    implicitHeight: 340

    function reset() {
        month = new Date().getMonth()
        year = new Date().getFullYear()
    }

    SystemClock {
        id: calClock
        enabled: calendar.active
        precision: SystemClock.Minutes
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 10

        // ── Current date header ──────────────────────────────────────
        Text {
            text: Qt.formatDateTime(calClock.date, "dddd, MMMM d")
            color: Themes.textColor
            font.family: Themes.textFont
            font.pixelSize: 16
            font.bold: true
            Layout.fillWidth: true
        }

        // ── Month/year + navigation ──────────────────────────────────
        RowLayout {
            Layout.fillWidth: true
            spacing: 4

            Text {
                text: calendar.monthNames[calendar.month] + " " + calendar.year
                color: Themes.textColor
                font.family: Themes.textFont
                font.pixelSize: 14
                font.bold: true
                Layout.fillWidth: true
            }

            Button {
                id: upButton
                implicitHeight: 28
                implicitWidth: 28
                background: Rectangle {
                    color: upButton.hovered ? Themes.hoverOverlay : "transparent"
                    radius: 14
                }
                contentItem: Text {
                    text: ""   // caret up (previous month)
                    color: Themes.textColor
                    font.pixelSize: 14
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
                onClicked: {
                    if((calendar.month - 1) < 0){
                        calendar.month = 11
                        calendar.year = calendar.year - 1
                    } else {
                        calendar.month = calendar.month - 1
                    }
                }
            }
            Button {
                id: downButton
                implicitHeight: 28
                implicitWidth: 28
                background: Rectangle {
                    color: downButton.hovered ? Themes.hoverOverlay : "transparent"
                    radius: 14
                }
                contentItem: Text {
                    text: ""   // caret down (next month)
                    color: Themes.textColor
                    font.pixelSize: 14
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
                onClicked: {
                    if((calendar.month + 1) > 11){
                        calendar.month = 0
                        calendar.year = calendar.year + 1
                    } else {
                        calendar.month = calendar.month + 1
                    }
                }
            }
        }

        // ── Weekday header ───────────────────────────────────────────
        DayOfWeekRow {
            id: weekRow
            locale: Qt.locale("en_US")
            Layout.fillWidth: true
            spacing: 0

            delegate: Text {
                required property var model
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                text: model.narrowName
                font.family: Themes.textFont
                font.pixelSize: 12
                color: Themes.mutedTextColor
            }
        }

        // ── Day grid ─────────────────────────────────────────────────
        MonthGrid {
            id: grid
            month: calendar.month
            year: calendar.year
            locale: Qt.locale("en_US")
            spacing: 2

            Layout.fillWidth: true
            Layout.fillHeight: true

            delegate: Item {
                required property var model

                Rectangle {
                    anchors.centerIn: parent
                    width: Math.min(parent.width, parent.height) - 4
                    height: width
                    radius: width / 2
                    color: model.today ? Themes.accentColor
                        : dayHover.hovered ? Themes.hoverOverlay
                        : "transparent"

                    Text {
                        anchors.centerIn: parent
                        text: model.day
                        font.family: Themes.textFont
                        font.pixelSize: 13
                        font.bold: model.today
                        color: model.today ? Themes.accentTextColor
                            : model.month !== grid.month ? Themes.mutedTextColor
                            : Themes.textColor
                    }

                    HoverHandler { id: dayHover }
                }
            }
        }
    }
}

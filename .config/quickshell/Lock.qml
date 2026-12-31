import QtQuick
import Quickshell
import Quickshell.Wayland

WlSessionLock {
    id: root

    locked: LockState.locked

    WlSessionLockSurface {
        Rectangle {
            anchors.fill: parent
            color: Theme.island

            SystemClock {
                id: clock
                precision: SystemClock.Minutes
            }

            Column {
                anchors.centerIn: parent
                spacing: 12

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: clock.date.toLocaleTimeString(Qt.locale(), "HH:mm")
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontDisplay
                    font.weight: Font.DemiBold
                    color: Theme.text
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: clock.date.toLocaleDateString(Qt.locale(), "dddd, d MMMM")
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontLarge
                    color: Theme.muted
                }

                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 260
                    height: 44
                    radius: 22
                    color: Theme.surface
                    border.width: 1
                    border.color: LockState.error !== "" ? Theme.red : Theme.border

                    TextInput {
                        id: pw
                        anchors.fill: parent
                        anchors.leftMargin: 18
                        anchors.rightMargin: 18
                        verticalAlignment: Text.AlignVCenter
                        horizontalAlignment: Text.AlignHCenter
                        echoMode: TextInput.Password
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontRegular
                        color: Theme.text
                        focus: true
                        enabled: !LockState.busy
                        Component.onCompleted: forceActiveFocus()
                        onAccepted: {
                            LockState.submit(text)
                            text = ""
                        }
                    }
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    visible: LockState.error !== ""
                    text: LockState.error
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSmall
                    color: Theme.red
                }
            }
        }
    }
}

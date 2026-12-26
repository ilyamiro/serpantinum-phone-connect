import QtQuick
import qs.reusables
import qs.sdk

Item {
    id: root

    property var plugin: null
    property var device: null
    property bool live: false

    readonly property var theme: plugin.theme
    readonly property bool online: device !== null && device.online && device.paired
    readonly property int battery: online ? device.battery : -1
    readonly property bool charging: online && device.charging
    readonly property color accent: battery >= 0 && battery <= 20 && !charging ? theme.red : theme.mauve
    readonly property string type: device ? device.type : "phone"
    readonly property bool phone: type === "phone"
    readonly property bool tablet: type === "tablet"
    readonly property bool laptop: type === "laptop"
    readonly property bool handheld: phone || tablet

    implicitWidth: plugin.s(phone ? 94 : 136)
    implicitHeight: plugin.s(180)

    component Part: Rectangle {
        color: root.theme.overlay0
    }

    Part {
        visible: root.phone
        x: body.x + body.width - radius
        y: body.y + root.plugin.s(44)
        width: root.plugin.s(4)
        height: root.plugin.s(16)
        radius: root.plugin.s(2)
    }

    Part {
        visible: root.phone
        x: body.x + body.width - radius
        y: body.y + root.plugin.s(68)
        width: root.plugin.s(4)
        height: root.plugin.s(32)
        radius: root.plugin.s(2)
    }

    Part {
        visible: !root.handheld && !root.laptop
        anchors.horizontalCenter: body.horizontalCenter
        anchors.top: body.bottom
        width: root.plugin.s(16)
        height: root.plugin.s(16)
    }

    Part {
        visible: !root.handheld
        anchors.horizontalCenter: body.horizontalCenter
        anchors.top: body.bottom
        anchors.topMargin: root.laptop ? root.plugin.s(2) : root.plugin.s(14)
        width: root.laptop ? root.width : root.plugin.s(54)
        height: root.plugin.s(root.laptop ? 7 : 4)
        radius: height / 2
    }

    Part {
        id: body

        x: (root.width - width) / 2
        y: root.handheld ? 0 : (root.height - height) / 2 - root.plugin.s(8)
        width: root.plugin.s(root.phone ? 88 : (root.laptop ? 118 : 136))
        height: root.handheld ? root.height : root.plugin.s(root.laptop ? 78 : 88)
        radius: root.plugin.s(root.phone ? 20 : (root.tablet ? 14 : 9))

        Rectangle {
            anchors.fill: parent
            anchors.margins: root.plugin.s(2)
            radius: parent.radius - root.plugin.s(2)
            color: root.theme.crust
        }

        Rectangle {
            id: display

            anchors.fill: parent
            anchors.margins: root.plugin.s(root.tablet ? 8 : 5)
            radius: Math.max(root.plugin.s(4), body.radius - anchors.margins)
            color: root.theme.surface1

            FluidWave {
                id: wave

                anchors.fill: parent
                visible: root.battery > 0
                radius: parent.radius
                fillLevel: Math.max(0, root.battery) / 100
                waveAmp: root.battery < 99 ? root.plugin.s(3) * Math.sin(fillLevel * Math.PI) : 0
                phase: 0.8
                color1: root.accent
                color2: root.accent

                Behavior on fillLevel { NumberAnimation { duration: 600; easing.type: Easing.OutCubic } }

                NumberAnimation on phase {
                    running: root.live && root.charging && root.battery < 100
                    loops: Animation.Infinite
                    from: 0
                    to: Math.PI * 2
                    duration: 2400
                }
            }

            component Face: Item {
                id: face

                property color ink: root.theme.text

                width: display.width
                height: display.height

                Column {
                    anchors.centerIn: parent

                    PluginIcon {
                        anchors.horizontalCenter: parent.horizontalCenter
                        visible: root.battery < 0 || root.charging
                        text: root.battery >= 0 ? "󱐋" : (root.online ? "󰄬" : "󰅖")
                        font.pixelSize: root.plugin.s(root.battery >= 0 ? 20 : 30)
                        color: root.online ? face.ink : root.theme.overlay1
                    }

                    PluginText {
                        anchors.horizontalCenter: parent.horizontalCenter
                        visible: root.battery >= 0
                        text: root.battery + "%"
                        font.pixelSize: root.plugin.s(24)
                        font.weight: Font.Black
                        color: face.ink
                    }
                }

                Rectangle {
                    visible: root.handheld
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: root.plugin.s(6)
                    width: root.plugin.s(28)
                    height: root.plugin.s(3)
                    radius: height / 2
                    color: root.online ? face.ink : root.theme.overlay1
                }
            }

            Face {}

            WaveClip {
                anchors.fill: parent
                visible: root.battery > 0
                radius: parent.radius
                fillLevel: wave.fillLevel
                waveAmp: wave.waveAmp
                phase: wave.phase
                vertical: true

                Face { ink: root.theme.crust }
            }

            Rectangle {
                visible: root.phone
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.top: parent.top
                anchors.topMargin: root.plugin.s(7)
                width: root.plugin.s(8)
                height: width
                radius: width / 2
                color: root.theme.crust
            }
        }
    }
}

import QtQuick
import Quickshell.Wayland
import qs.reusables
import qs.sdk

PluginWindow {
    id: root

    readonly property var device: plugin.main.current

    screen: plugin.main.pickerScreen
    layer: "overlay"
    exclusiveZone: -1
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    FilePicker {
        id: picker

        rootObj: root
        titleText: root.plugin.t("send_to", "Send to {name}").replace("{name}", root.device ? root.plugin.main.plain(root.device.name) : "")
        doneButtonText: root.plugin.t("send", "Send")
        onFileSelected: path => root.plugin.main.sendFiles(root.device, [path])
        onClosed: root.close()
    }

    Component.onCompleted: picker.openWithOptionalPath("")
}

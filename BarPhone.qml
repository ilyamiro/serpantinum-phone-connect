import QtQuick
import qs.sdk

BarFace {
    id: root

    readonly property var main: plugin ? plugin.main : null
    readonly property var phone: main ? main.phone : null
    readonly property bool online: isPreview || (phone !== null && phone.online)
    readonly property int battery: isPreview && !(phone && phone.online) ? 80 : (online ? phone.battery : -1)
    readonly property bool charging: online && phone !== null && phone.charging
    readonly property bool low: battery >= 0 && battery <= 20 && !charging
    readonly property bool isFaceVisible: isPreview || online || !plugin.setting("hideOffline")

    tooltip: {
        if (!phone) return plugin.name;
        if (!phone.online) return phone.name + "\n" + plugin.t("not_connected", "Not connected");
        return phone.name + (battery >= 0 ? "\n" + battery + "%" + (charging ? " · " + plugin.t("charging", "Charging") : "") : "");
    }
    onClicked: root.togglePopup("phone")

    Grid {
        columns: root.isVertical ? 1 : 2
        spacing: root.s(5)
        horizontalItemAlignment: Grid.AlignHCenter
        verticalItemAlignment: Grid.AlignVCenter

        PluginIcon {
            text: dropArea.containsDrag ? "󰕒" : (root.online ? (root.charging ? "󰂄" : "󰄜") : "󰥐")
            font.pixelSize: root.s(15)
            color: dropArea.containsDrag ? plugin.theme.mauve : (root.low ? plugin.theme.red : (root.online ? plugin.theme.text : plugin.theme.overlay1))
        }

        PluginText {
            visible: root.battery >= 0 && plugin.setting("showBattery")
            text: root.battery + (root.isVertical ? "" : "%")
            font.pixelSize: root.s(root.isVertical ? 11 : 13)
            font.bold: true
            color: root.low ? plugin.theme.red : plugin.theme.text
        }
    }

    DropArea {
        id: dropArea

        parent: root
        anchors.fill: parent
        enabled: !root.isPreview && root.main !== null && root.main.can(root.phone, "share")
        onDropped: event => root.main.drop(root.phone, event)
    }
}

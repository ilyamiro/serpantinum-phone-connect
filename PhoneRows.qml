import QtQuick
import QtQuick.Layouts
import qs as Shell

ColumnLayout {
    id: root

    property var plugin: null
    property var device: null

    readonly property bool online: device !== null && device.paired && device.online

    spacing: plugin.s(12)

    InfoRow {
        visible: root.online && root.device.battery >= 0
        plugin: root.plugin
        icon: root.online && root.device.charging ? "󰂄" : "󰁹"
        label: Shell.I18n.t("widgets.types.battery", "Battery")
        value: root.online ? root.device.battery + "%" + (root.device.charging ? " · " + root.plugin.t("charging", "Charging") : "") : ""
    }

    InfoRow {
        visible: root.online && root.device.network !== ""
        plugin: root.plugin
        icon: ["󰢿", "󰢼", "󰢽", "󰢾", "󰢾"][root.online ? root.device.strength : 0] || "󰢿"
        label: Shell.I18n.t("guide.bar.modules.network", "Network")
        value: root.online ? root.device.network : ""
    }

    InfoRow {
        visible: root.online && root.device.features.indexOf("kdeconnect_notifications") >= 0
        plugin: root.plugin
        icon: "󰂜"
        label: Shell.I18n.t("syspanel.notifications.title", "Notifications")
        value: root.online ? String(root.device.notifications.length) : ""
    }
}

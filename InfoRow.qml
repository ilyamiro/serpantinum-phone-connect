import QtQuick
import QtQuick.Layouts
import qs as Shell
import qs.sdk

RowLayout {
    id: root

    property var plugin: null
    property string icon: ""
    property string label: ""
    property string value: ""

    Layout.fillWidth: true
    layoutDirection: Shell.I18n.layoutDirection
    spacing: plugin.s(10)

    PluginIcon {
        Layout.preferredWidth: root.plugin.s(20)
        text: root.icon
        font.pixelSize: root.plugin.s(18)
        color: root.plugin.theme.subtext0
    }

    PluginText {
        text: root.label
        color: root.plugin.theme.subtext0
    }

    PluginText {
        Layout.fillWidth: true
        horizontalAlignment: Shell.I18n.rtl ? Text.AlignLeft : Text.AlignRight
        text: root.value
        textFormat: Text.PlainText
        font.bold: true
        elide: Text.ElideRight
    }
}

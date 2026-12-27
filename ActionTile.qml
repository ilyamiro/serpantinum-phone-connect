import QtQuick
import qs.sdk

PluginButton {
    id: root

    property var plugin: null
    property string glyph: ""
    property string label: ""
    property bool busy: false

    implicitWidth: plugin.s(76)
    implicitHeight: plugin.s(76)
    enabled: !busy
    accentColor: plugin.theme.surface0

    TextMetrics {
        id: longest

        font.family: caption.font.family
        font.pixelSize: root.plugin.s(11)
        text: caption.text.split(/[ -]/).reduce((a, b) => b.length > a.length ? b : a, "")
    }

    Column {
        anchors.centerIn: parent
        width: parent.width - root.plugin.s(16)
        spacing: root.plugin.s(6)

        PluginIcon {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.glyph
            font.pixelSize: root.plugin.s(22)
            color: root.plugin.theme.mauve
        }

        PluginText {
            id: caption

            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: root.busy ? root.plugin.t("opening", "Opening…") : root.label
            font.pixelSize: Math.floor(root.plugin.s(11) * Math.min(1, width / Math.max(1, longest.width)))
            wrapMode: Text.WordWrap
            maximumLineCount: 2
            elide: Text.ElideRight
        }
    }
}

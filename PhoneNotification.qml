import QtQuick
import Quickshell

Item {
    id: root

    property var plugin: null
    property var entry: null

    readonly property var card: loader.item
    readonly property string appLabel: card && entry && !card.expanded && entry.app !== entry.title ? plugin.main.plain(entry.app) : ""
    readonly property var details: entry ? {
        "summary": plugin.main.plain(entry.title || entry.app),
        "body": entry.text !== entry.title ? styled(entry.text) : "",
        "appName": plugin.main.plain(entry.app),
        "icon": entry.icon,
        "read": true
    } : null

    signal replyClicked()
    signal dismissClicked()

    function styled(text) {
        if (!/[&<\n]/.test(text)) return text;
        return "<b></b>" + text.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/\n/g, "<br>\n");
    }

    function restore() {
        card.dragX = 0;
        card.isDismissing = false;
    }

    implicitHeight: card ? card.implicitHeight : 0
    onAppLabelChanged: if (card) card.timeText = appLabel

    QtObject {
        id: wrapper

        readonly property bool isPopupContext: false
        readonly property var actionArray: root.entry && root.entry.canReply ? [{ "id": "reply", "text": root.plugin.t("reply", "Reply") }] : []
        readonly property QtObject realNotif: QtObject {
            readonly property var actions: [{ "identifier": "reply", "invoke": () => root.replyClicked() }]

            function close() {
                if (root.entry && root.entry.dismissable) root.dismissClicked();
                else root.restore();
            }
        }
    }

    Loader {
        id: loader

        anchors.left: parent.left
        anchors.right: parent.right
        source: "file://" + Quickshell.shellPath("notifications/types/Default.qml")
        onLoaded: {
            item.root = root.plugin;
            item.delegateWrapper = wrapper;
            item.overrideClick = true;
            item.model = Qt.binding(() => root.details);
            item.timeText = root.appLabel;
            if (!item.isChristmas && !item.isMaterial) {
                item.cardSurface = Qt.binding(() => root.plugin.theme.surface0);
                item.accentColor = Qt.binding(() => root.plugin.theme.mauve);
            }
        }
    }

    Connections {
        target: root.card

        function onTimeTextChanged() {
            if (root.card.timeText !== root.appLabel) root.card.timeText = root.appLabel;
        }

        function onCardClicked() {
            if (root.card.canExpand) root.card.expanded = !root.card.expanded;
        }
    }
}

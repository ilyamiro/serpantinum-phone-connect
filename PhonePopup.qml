import QtQuick
import QtQuick.Layouts
import Quickshell
import qs as Shell
import qs.sdk

Popup {
    id: root

    readonly property var main: plugin ? plugin.main : null
    readonly property var device: main ? main.current : null
    readonly property bool connected: device !== null && device.paired && device.online
    readonly property var entries: connected ? device.notifications : []
    readonly property string deviceId: device ? device.id : ""
    readonly property var actions: [
        { "feature": "findmyphone", "icon": "󰥒", "label": plugin.t("ring", "Ring"), "run": () => main.ring(device) },
        { "feature": "share", "icon": "󰈢", "label": plugin.t("send_file", "Send a file"), "run": () => pickFile() },
        { "feature": "clipboard", "icon": "󰳹", "label": plugin.t("send_clipboard", "Send clipboard"), "run": () => main.sendClipboard(device) },
        { "feature": "sftp", "icon": "󰝰", "label": plugin.t("browse", "Browse files"), "run": () => main.browse(device) },
        { "feature": "sms", "icon": "󰍪", "label": plugin.t("messages", "Messages"), "run": () => openMessages() }
    ].filter(action => main !== null && main.can(device, action.feature))
    readonly property var notice: {
        const states = {
            "loading": { "icon": "󰄜", "title": plugin.t("looking", "Looking for your phone"), "text": "" },
            "blocked": { "icon": "󰌾", "title": plugin.t("blocked", "Permission needed"), "text": plugin.t("blocked_text", "Allow this plugin to run programs in its settings, so it can talk to KDE Connect") },
            "missing": { "icon": "󰥐", "title": plugin.t("missing", "KDE Connect not found"), "text": plugin.t("missing_text", "Install KDE Connect on this computer and on your phone"), "button": plugin.t("get", "Get KDE Connect"), "run": () => plugin.openUrl("https://kdeconnect.kde.org/download.html") },
            "stopped": { "icon": "󰥐", "title": plugin.t("stopped", "KDE Connect is not running"), "text": "", "button": plugin.t("start", "Start it"), "run": () => main.start() },
            "ready": { "icon": "󰄜", "title": plugin.t("no_devices", "No device found"), "text": plugin.t("no_devices_text", "Open KDE Connect on your phone and join the same network. A firewall has to let ports 1714 to 1764 through."), "button": plugin.t("search", "Search again"), "run": () => main.search() }
        };
        return states[main ? main.status : "loading"];
    }

    property bool unpairing: false
    property var replyTo: null
    property real introMain: 0
    property real introContent: 0
    property var exitCallback: null

    function startExit(done) {
        exitCallback = done;
        introAnim.stop();
        exitAnim.restart();
    }

    function finishExit() {
        exitCallback();
        if (visible) introAnim.restart();
    }

    function pickFile() {
        main.pickerScreen = root.QsWindow.window.screen;
        plugin.windows.open("picker");
        close();
    }

    function openMessages() {
        main.openMessages(device);
        close();
    }

    function submit() {
        if (input.text.trim() === "") return;
        const text = input.text;
        const target = replyTo;
        const done = ok => {
            if (ok || input.text !== "") return;
            input.text = text;
            replyTo = target;
        };
        replyTo = null;
        input.clear();
        if (target) main.reply(device, target.id, text, done);
        else main.sendText(device, text, done);
    }

    onDeviceIdChanged: {
        unpairing = false;
        replyTo = null;
    }
    onVisibleChanged: {
        introAnim.stop();
        exitAnim.stop();
        introMain = 0;
        introContent = 0;
        if (visible) introAnim.restart();
    }
    onShownChanged: {
        if (shown) return;
        unpairing = false;
        replyTo = null;
    }
    onEntriesChanged: if (replyTo && !entries.some(entry => entry.id === replyTo.id)) replyTo = null

    Binding {
        target: root.main
        property: "popupShown"
        value: root.shown
        when: root.main !== null
    }

    ParallelAnimation {
        id: introAnim

        NumberAnimation { target: root; property: "introMain"; to: 1; duration: 800; easing.type: Easing.OutExpo }
        SequentialAnimation {
            PauseAnimation { duration: 100 }
            NumberAnimation { target: root; property: "introContent"; to: 1; duration: 700; easing.type: Easing.OutExpo }
        }
    }

    SequentialAnimation {
        id: exitAnim

        ParallelAnimation {
            NumberAnimation { target: root; property: "introContent"; to: 0; duration: 150; easing.type: Easing.InCubic }
            SequentialAnimation {
                PauseAnimation { duration: 50 }
                NumberAnimation { target: root; property: "introMain"; to: 0; duration: 150; easing.type: Easing.InQuart }
            }
        }
        ScriptAction { script: root.finishExit() }
    }

    component Rise: Translate {
        y: root.plugin.s(15) * (1 - root.introContent)
    }

    PluginCard {
        anchors.fill: parent
        baseColor: root.plugin.theme.base
        opacity: root.introMain
        scale: 0.95 + 0.05 * root.introMain
        transform: Translate { y: root.plugin.s(20) * (1 - root.introMain) }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: plugin.s(20)
            spacing: plugin.s(16)

            RowLayout {
                Layout.fillWidth: true
                visible: root.device !== null
                layoutDirection: Shell.I18n.layoutDirection
                spacing: plugin.s(8)

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: plugin.s(2)

                    PluginText {
                        Layout.fillWidth: true
                        horizontalAlignment: Shell.I18n.textAlignment
                        text: root.device ? root.device.name : ""
                        textFormat: Text.PlainText
                        font.pixelSize: plugin.s(22)
                        font.weight: Font.Black
                        elide: Text.ElideRight
                    }

                    PluginText {
                        Layout.fillWidth: true
                        horizontalAlignment: Shell.I18n.textAlignment
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        color: root.main && root.main.message !== "" && root.main.failed ? plugin.theme.red : (root.connected ? plugin.theme.green : plugin.theme.subtext0)
                        text: {
                            const device = root.device;
                            if (!device) return "";
                            if (root.main.message !== "") return root.main.message;
                            if (!device.paired) return plugin.t("not_paired", "Not paired yet");
                            return device.online ? plugin.t("connected", "Connected") : plugin.t("not_connected", "Not connected");
                        }
                    }
                }

                ListView {
                    id: switcher

                    readonly property var ids: root.main ? root.main.devices.map(device => device.id) : []
                    readonly property real fullWidth: ids.length * plugin.s(46) - spacing

                    Layout.preferredWidth: Math.min(fullWidth, plugin.s(203))
                    Layout.preferredHeight: plugin.s(38)
                    visible: ids.length > 1
                    orientation: ListView.Horizontal
                    layoutDirection: Shell.I18n.layoutDirection
                    spacing: plugin.s(8)
                    clip: fullWidth > width
                    boundsBehavior: Flickable.StopAtBounds
                    highlightMoveDuration: 0
                    currentIndex: ids.indexOf(root.deviceId)
                    model: ScriptModel {
                        values: switcher.ids
                    }

                    MouseArea {
                        parent: switcher
                        anchors.fill: parent
                        z: 1
                        acceptedButtons: Qt.NoButton
                        cursorShape: Qt.PointingHandCursor
                        onWheel: wheel => {
                            const step = wheel.angleDelta.y * (Shell.I18n.rtl ? -1 : 1);
                            const end = switcher.originX + switcher.contentWidth - switcher.width;
                            switcher.contentX = Math.max(switcher.originX, Math.min(end, switcher.contentX - step));
                        }
                    }

                    delegate: PluginIconButton {
                        required property string modelData
                        readonly property var target: root.main.devices.find(device => device.id === modelData) || null
                        readonly property bool picked: modelData === root.deviceId
                        readonly property bool asking: target !== null && target.pairing === "incoming"

                        size: root.plugin.s(38)
                        iconFontSize: root.plugin.s(19)
                        icon: root.main.typeIcon(target)
                        accentColor: picked ? root.plugin.theme.surface2 : (asking ? root.plugin.theme.peach : root.plugin.theme.surface0)
                        textColor: picked ? root.plugin.theme.text : (asking ? root.plugin.theme.crust : (target && target.online ? root.plugin.theme.subtext1 : root.plugin.theme.overlay1))
                        onClicked: root.main.select(modelData)
                    }
                }
            }

            PluginCard {
                Layout.fillWidth: true
                visible: root.device !== null && root.device.paired
                implicitHeight: details.implicitHeight + plugin.s(20)

                RowLayout {
                    id: details

                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.margins: plugin.s(16)
                    layoutDirection: Shell.I18n.layoutDirection
                    spacing: plugin.s(20)

                    PhoneShape {
                        plugin: root.plugin
                        device: root.device
                        live: root.shown
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: plugin.s(12)

                        InfoRow {
                            visible: root.connected && root.device.battery >= 0
                            plugin: root.plugin
                            icon: root.connected && root.device.charging ? "󰂄" : "󰁹"
                            label: Shell.I18n.t("widgets.types.battery", "Battery")
                            value: root.connected ? root.device.battery + "%" + (root.device.charging ? " · " + root.plugin.t("charging", "Charging") : "") : ""
                        }

                        InfoRow {
                            visible: root.connected && root.device.network !== ""
                            plugin: root.plugin
                            icon: ["󰢿", "󰢼", "󰢽", "󰢾", "󰢾"][root.connected ? root.device.strength : 0] || "󰢿"
                            label: Shell.I18n.t("guide.bar.modules.network", "Network")
                            value: root.connected ? root.device.network : ""
                        }

                        InfoRow {
                            visible: root.connected && root.device.features.indexOf("kdeconnect_notifications") >= 0
                            plugin: root.plugin
                            icon: "󰂜"
                            label: Shell.I18n.t("syspanel.notifications.title", "Notifications")
                            value: root.connected ? String(root.device.notifications.length) : ""
                        }

                        InfoRow {
                            visible: root.connected && root.device.address !== ""
                            plugin: root.plugin
                            icon: "󰖩"
                            label: "IP"
                            value: root.connected ? root.device.address : ""
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            Layout.topMargin: plugin.s(4)
                            layoutDirection: Shell.I18n.layoutDirection
                            uniformCellSizes: true
                            spacing: plugin.s(8)

                            PluginButton {
                                Layout.fillWidth: true
                                visible: root.unpairing
                                text: plugin.t("cancel", "Cancel")
                                accentColor: plugin.theme.surface2
                                onClicked: root.unpairing = false
                            }

                            PluginButton {
                                Layout.fillWidth: true
                                icon: root.unpairing ? "" : "󰌸"
                                text: plugin.t("unpair", "Unpair")
                                accentColor: root.unpairing ? plugin.theme.red : plugin.theme.surface2
                                textColor: root.unpairing ? plugin.theme.crust : plugin.theme.text
                                onClicked: {
                                    if (root.unpairing) root.main.pairing(root.device, "unpair");
                                    root.unpairing = !root.unpairing;
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    visible: root.unpairing
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: parent.clicked()
                                    onDoubleClicked: {}
                                }
                            }
                        }
                    }
                }
            }

            RowLayout {
                id: actionRow

                opacity: root.introContent
                transform: Rise {}
                Layout.fillWidth: true
                visible: root.actions.length > 0
                layoutDirection: Shell.I18n.layoutDirection
                uniformCellSizes: true
                spacing: plugin.s(8)

                Repeater {
                    model: root.actions.length

                    ActionTile {
                        required property int index
                        readonly property var action: root.actions[index]

                        Layout.fillWidth: true
                        plugin: root.plugin
                        busy: action !== undefined && action.feature === "sftp" && root.main.browsing !== ""
                        glyph: action ? action.icon : ""
                        label: action ? action.label : ""
                        onClicked: action.run()
                    }
                }
            }

            ListView {
                id: list

                opacity: root.introContent
                transform: Rise {}
                Layout.fillWidth: true
                Layout.fillHeight: true
                visible: root.entries.length > 0
                clip: true
                spacing: plugin.s(8)
                boundsBehavior: Flickable.StopAtBounds
                model: ScriptModel {
                    values: root.entries.map(entry => entry.id)
                }

                add: Transition {
                    NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 180; easing.type: Easing.OutCubic }
                }
                remove: Transition {
                    NumberAnimation { property: "opacity"; to: 0; duration: 120; easing.type: Easing.OutCubic }
                }
                displaced: Transition {
                    NumberAnimation { property: "y"; duration: 200; easing.type: Easing.OutCubic }
                    NumberAnimation { property: "opacity"; to: 1; duration: 200 }
                }

                delegate: PhoneNotification {
                    required property string modelData

                    width: list.width
                    plugin: root.plugin
                    entry: root.entries.find(entry => entry.id === modelData) || null
                    onReplyClicked: {
                        root.replyTo = entry;
                        input.forceInputFocus();
                    }
                    onDismissClicked: root.main.dismiss(root.device, modelData, ok => {
                        if (!ok) restore();
                    })
                }
            }

            Item {
                id: center

                opacity: root.introContent
                transform: Rise {}
                readonly property var content: {
                    const device = root.device;
                    if (!device) return root.notice;
                    if (device.pairing === "incoming") return {
                        "icon": "󰌹", "title": plugin.t("wants_pair", "Wants to pair"),
                        "text": plugin.t("compare", "Check that both devices show this code"), "code": device.code,
                        "button": plugin.t("accept", "Accept"), "run": () => root.main.pairing(device, "acceptPairing"),
                        "second": plugin.t("decline", "Decline"), "cancel": () => root.main.pairing(device, "cancelPairing")
                    };
                    if (device.pairing === "outgoing") return {
                        "icon": "󰌹", "title": plugin.t("accept_there", "Accept on the other device"),
                        "text": plugin.t("compare", "Check that both devices show this code"), "code": device.code,
                        "second": plugin.t("cancel", "Cancel"), "cancel": () => root.main.pairing(device, "cancelPairing")
                    };
                    if (!device.paired) return {
                        "icon": "󰌹", "title": plugin.t("pair_title", "Pair with this device"),
                        "text": plugin.t("pair_text", "Then you can share files, text and notifications with it"),
                        "button": plugin.t("pair", "Pair"), "run": () => root.main.pairing(device, "requestPairing")
                    };
                    if (!device.online) return {
                        "icon": "", "title": plugin.t("offline", "Out of reach"),
                        "text": plugin.t("offline_text", "Open KDE Connect on the device and check that it is on the same network"),
                        "button": plugin.t("search", "Search again"), "run": () => root.main.search()
                    };
                    return { "icon": "", "title": plugin.t("no_notifications", "No notifications"), "text": "" };
                }

                Layout.fillWidth: true
                Layout.fillHeight: true
                visible: root.entries.length === 0

                ColumnLayout {
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.margins: plugin.s(12)
                    spacing: plugin.s(8)

                    PluginIcon {
                        Layout.alignment: Qt.AlignHCenter
                        visible: text !== ""
                        text: center.content.icon
                        font.pixelSize: plugin.s(32)
                        color: plugin.theme.overlay1
                    }

                    PluginText {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        text: root.device === null && root.main && root.main.message !== "" ? root.main.message : center.content.title
                        font.pixelSize: plugin.s(14)
                        font.bold: center.content.icon + center.content.text !== ""
                        color: font.bold ? plugin.theme.text : plugin.theme.subtext0
                        wrapMode: Text.Wrap
                    }

                    PluginText {
                        Layout.fillWidth: true
                        visible: text !== ""
                        horizontalAlignment: Text.AlignHCenter
                        text: center.content.text
                        font.pixelSize: plugin.s(12)
                        color: plugin.theme.subtext0
                        wrapMode: Text.Wrap
                    }

                    PluginText {
                        Layout.alignment: Qt.AlignHCenter
                        visible: text !== ""
                        text: center.content.code || ""
                        font.pixelSize: plugin.s(24)
                        font.bold: true
                        font.letterSpacing: plugin.s(3)
                    }

                    RowLayout {
                        Layout.alignment: Qt.AlignHCenter
                        Layout.topMargin: plugin.s(6)
                        layoutDirection: Shell.I18n.layoutDirection
                        spacing: plugin.s(8)

                        PluginButton {
                            visible: !!center.content.second
                            implicitHeight: plugin.s(36)
                            horizontalPadding: plugin.s(20)
                            text: center.content.second || ""
                            onClicked: center.content.cancel()
                        }

                        PluginButton {
                            visible: !!center.content.button
                            implicitHeight: plugin.s(36)
                            horizontalPadding: plugin.s(20)
                            text: center.content.button || ""
                            accentColor: plugin.theme.mauve
                            textColor: plugin.theme.crust
                            onClicked: center.content.run()
                        }
                    }
                }
            }

            RowLayout {
                opacity: root.introContent
                transform: Rise {}
                Layout.fillWidth: true
                visible: root.main !== null && root.main.can(root.device, "share")
                layoutDirection: Shell.I18n.layoutDirection
                spacing: plugin.s(8)

                PluginIconButton {
                    visible: root.replyTo !== null
                    size: plugin.s(40)
                    icon: "󰅖"
                    onClicked: root.replyTo = null
                }

                PluginInput {
                    id: input

                    Layout.fillWidth: true
                    implicitHeight: root.plugin.s(40)
                    baseColor: root.plugin.theme.surface0
                    placeholderText: root.replyTo ? root.plugin.t("reply_to", "Reply to {name}").replace("{name}", root.main.plain(root.replyTo.title || root.replyTo.app)) : root.plugin.t("text_hint", "Send text or a link")
                    onAccepted: root.submit()
                }

                PluginIconButton {
                    size: plugin.s(40)
                    enabled: input.text.trim() !== ""
                    icon: "󰒊"
                    accentColor: enabled ? plugin.theme.mauve : plugin.theme.surface0
                    textColor: enabled ? plugin.theme.crust : plugin.theme.text
                    onClicked: root.submit()
                }
            }
        }

        DropArea {
            id: dropArea

            anchors.fill: parent
            enabled: root.main !== null && root.main.can(root.device, "share")
            onDropped: event => root.main.drop(root.device, event)
        }

        PluginCard {
            anchors.fill: parent
            visible: dropArea.containsDrag
            baseColor: root.plugin.theme.base

            Column {
                anchors.centerIn: parent
                spacing: root.plugin.s(10)

                PluginIcon {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "󰕒"
                    font.pixelSize: root.plugin.s(40)
                    color: root.plugin.theme.mauve
                }

                PluginText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: root.plugin.t("drop", "Drop to send")
                    font.pixelSize: root.plugin.s(15)
                    font.bold: true
                }
            }
        }
    }
}

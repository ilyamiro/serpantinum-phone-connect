import QtQuick
import Quickshell.Io
import qs.sdk

PluginMain {
    id: root

    readonly property string service: "org.kde.kdeconnect"
    readonly property string base: "/modules/kdeconnect"
    readonly property var watched: [service + ".daemon", service + ".device", service + ".device.battery", service + ".device.connectivity_report"]
    readonly property bool allowed: plugin !== null && plugin.permissions.has("exec")

    property string status: "loading"
    property var devices: []
    property bool popupShown: false
    property int popoutsShown: 0
    readonly property bool detailed: popupShown || popoutsShown > 0
    property var pickerScreen: null
    property string browsing: ""
    property string message: ""
    property bool failed: false
    property bool reading: false
    property bool outdated: false
    property int session: 0

    readonly property var current: {
        const chosen = plugin ? plugin.setting("device", "") : "";
        return devices.find(device => device.id === chosen) || devices[0] || null;
    }
    readonly property var phone: current && current.paired ? current : devices.find(device => device.paired) || null

    function can(device, feature) {
        return !!device && device.paired && device.online && device.features.indexOf("kdeconnect_" + feature) >= 0;
    }

    function typeIcon(device) {
        return ({ "phone": "󰄜", "tablet": "󰓶", "laptop": "󰌢", "tv": "󰔂" })[device ? device.type : "phone"] || "󰍹";
    }

    function plain(text) {
        return text.replace(/<|&(?=lt;)/g, "$&\u2060");
    }

    function rank(device) {
        if (device.pairing === "incoming") return 0;
        if (device.paired) return device.online ? 1 : 2;
        return 3;
    }

    function reload() {
        if (!allowed) return;
        if (reading) {
            outdated = true;
            return;
        }
        reading = true;
        outdated = false;
        const started = session;
        const full = detailed;
        plugin.exec(["sh", plugin.path + "/state.sh", full ? "full" : "short"], (code, out) => {
            reading = false;
            if (started === session) {
                const found = code === 0 ? parse(out) : [];
                if (!full) {
                    for (const device of found) device.notifications = (devices.find(old => old.id === device.id) || device).notifications;
                }
                status = code === 0 ? "ready" : "missing";
                devices = found;
            }
            if (outdated) reload();
        });
    }

    function start() {
        status = "loading";
        reload();
    }

    function parse(out) {
        const found = {};
        for (const line of out.split("\n")) {
            const parts = line.split("\t");
            if (parts.length < 3) continue;
            const id = parts[1];
            const text = parts.slice(2).join("\t");
            if (parts[0] === "features") {
                if (found[id]) found[id].features = text.split(" ");
                continue;
            }
            const values = JSON.parse(text).data[0];
            const get = (key, fallback) => values[key] ? values[key].data : fallback;
            if (parts[0] === "device") {
                found[id] = {
                    "id": id,
                    "name": get("name", id),
                    "type": get("type", "phone"),
                    "online": get("isReachable", false),
                    "paired": get("isPaired", false),
                    "pairing": get("isPairRequestedByPeer", false) ? "incoming" : (get("isPairRequested", false) ? "outgoing" : ""),
                    "code": get("verificationKey", ""),
                    "features": [],
                    "battery": -1,
                    "charging": false,
                    "network": "",
                    "strength": 0,
                    "address": get("reachableAddresses", [])[0] || "",
                    "notifications": []
                };
            } else if (!found[id]) {
                continue;
            } else if (parts[0] === "battery") {
                found[id].battery = get("charge", -1);
                found[id].charging = get("isCharging", false);
            } else if (parts[0] === "signal") {
                found[id].strength = Math.max(0, get("cellularNetworkStrength", 0));
                found[id].network = get("cellularNetworkStrength", -1) >= 0 ? get("cellularNetworkType", "") : "";
            } else {
                found[id].notifications.unshift({
                    "id": parts[0].slice(parts[0].indexOf(":") + 1),
                    "app": get("appName", ""),
                    "title": get("title", ""),
                    "text": get("text", "") || get("ticker", ""),
                    "icon": get("hasIcon", false) ? get("iconPath", "") : "",
                    "dismissable": get("dismissable", false),
                    "canReply": get("replyId", "") !== ""
                });
            }
        }
        return Object.values(found).sort((a, b) => rank(a) - rank(b) || a.name.localeCompare(b.name));
    }

    function handleSignal(line) {
        const signal = JSON.parse(line);
        if (signal.member === "NameOwnerChanged") {
            session++;
            if (signal.payload.data[2] !== "") {
                reload();
            } else {
                outdated = false;
                status = "stopped";
                devices = [];
            }
            return;
        }
        if (signal.member === "pairingFailed") report(signal.payload.data[0], true);
        if (watched.indexOf(signal.interface) >= 0 || (detailed && signal.interface === service + ".device.notifications")) reload();
    }

    function report(text, isError) {
        if (!popupShown) {
            plugin.notify(plugin.name, plain(text));
            return;
        }
        message = text;
        failed = isError === true;
        messageTime.restart();
    }

    function call(path, name, method, args, done) {
        plugin.exec(["busctl", "--user", "--json=short", "--", "call", service, base + path, service + "." + name, method].concat(args), (code, out, err) => {
            if (code !== 0) {
                plugin.log.warn(method + ": " + err.trim());
                report(plugin.t("failed", "That didn't work"), true);
            }
            if (done) done(code === 0, code === 0 && out.trim() !== "" ? JSON.parse(out).data : null);
        });
    }

    function ask(device, feature, method, args, sent, done) {
        if (!can(device, feature)) {
            report(plugin.t("not_connected", "Not connected"), true);
            if (done) done(false);
            return;
        }
        call("/devices/" + device.id + "/" + feature, "device." + feature, method, args, ok => {
            if (ok && sent) report(sent.replace("{name}", device.name));
            if (done) done(ok);
        });
    }

    function search() {
        call("", "daemon", "forceOnNetworkChange", [], ok => {
            if (ok && popupShown) report(plugin.t("looking", "Looking for your phone"));
        });
    }

    function select(id) {
        plugin.setSetting("device", id);
    }

    function pairing(device, method) {
        call("/devices/" + device.id, "device", method, []);
    }

    function ring(device) {
        ask(device, "findmyphone", "ring", [], plugin.t("ringing", "Ringing {name}"));
    }

    function sendClipboard(device) {
        ask(device, "clipboard", "sendClipboard", [], plugin.t("clipboard_sent", "Clipboard sent to {name}"));
    }

    function openMessages(device) {
        ask(device, "sms", "launchApp", []);
    }

    function sendText(device, text, done) {
        const link = /^https?:\/\/\S+$/i.test(text.trim());
        ask(device, "share", link ? "shareUrl" : "shareText", ["s", link ? text.trim() : text], plugin.t("sent", "Sent to {name}"), done);
    }

    function sendFiles(device, paths) {
        if (paths.some(path => !path.startsWith("/"))) {
            report(plugin.t("failed", "That didn't work"), true);
            return;
        }
        plugin.exec(["find", "-L"].concat(paths, ["-maxdepth", "0", "-type", "f", "-readable"]), (code, out) => {
            if (code !== 0) {
                report(plugin.t("failed", "That didn't work"), true);
                return;
            }
            if (out.split("\n").length - 1 < paths.length) {
                report(plugin.t("only_files", "Only files can be sent, not folders"), true);
                return;
            }
            const encoded = paths.map(path => "file://" + path.split("/").map(encodeURIComponent).join("/"));
            ask(device, "share", "shareUrls", ["as", String(encoded.length)].concat(encoded), plugin.t("sent", "Sent to {name}"));
        });
    }

    function drop(device, event) {
        const urls = event.urls.map(String);
        const files = urls.filter(url => url.startsWith("file://")).map(url => decodeURIComponent(url.slice(7)));
        const text = urls.length > 0 ? urls.join("\n") : event.text;
        event.accept(Qt.CopyAction);
        if (files.length > 0) sendFiles(device, files);
        else if (text.trim() !== "") sendText(device, text);
        else report(plugin.t("failed", "That didn't work"), true);
    }

    function browse(device) {
        if (browsing !== "" || !can(device, "sftp")) return;
        browsing = device.id;
        const path = "/devices/" + device.id + "/sftp";
        call(path, "device.sftp", "mountAndWait", [], (ok, mounted) => {
            if (!ok) {
                browsing = "";
                return;
            }
            const method = mounted[0] ? "getDirectories" : "getMountError";
            call(path, "device.sftp", method, [], (answered, data) => {
                browsing = "";
                if (!answered) return;
                if (!mounted[0]) {
                    report(data[0] || plugin.t("failed", "That didn't work"), true);
                    return;
                }
                const folder = Object.keys(data[0])[0];
                if (!folder) {
                    report(plugin.t("no_folders", "Allow file access in KDE Connect on the phone"), true);
                    return;
                }
                plugin.openUrl("file://" + folder.split("/").map(encodeURIComponent).join("/"));
                plugin.popups.close("phone");
            });
        });
    }

    function dismiss(device, id, done) {
        call("/devices/" + device.id + "/notifications/" + id, "device.notifications.notification", "dismiss", [], done);
    }

    function reply(device, id, text, done) {
        call("/devices/" + device.id + "/notifications/" + id, "device.notifications.notification", "sendReply", ["s", text], ok => {
            if (ok) report(plugin.t("replied", "Reply sent"));
            if (done) done(ok);
        });
    }

    onAllowedChanged: {
        session++;
        if (allowed) {
            status = "loading";
            reload();
        } else {
            status = "blocked";
            devices = [];
        }
    }

    onPopupShownChanged: {
        message = "";
        if (!popupShown) return;
        if (status === "ready" && !(current && current.online)) search();
    }
    onDetailedChanged: if (detailed && status !== "stopped") reload()

    Timer {
        id: messageTime
        interval: 3500
        onTriggered: root.message = ""
    }

    Process {
        running: root.allowed
        command: ["busctl", "--user", "--json=short",
            "--match=type='signal',path_namespace='" + root.base + "'",
            "--match=type='signal',sender='org.freedesktop.DBus',member='NameOwnerChanged',arg0='" + root.service + "'",
            "monitor"]
        stdout: SplitParser {
            onRead: line => root.handleSignal(line)
        }
    }

    Ipc {
        function ring() {
            root.ring(root.phone);
        }

        function clipboard() {
            root.sendClipboard(root.phone);
        }

        function text(text) {
            root.sendText(root.phone, String(text));
        }

        function send(path) {
            root.sendFiles(root.phone, [String(path)]);
        }

        function status(): string {
            const phone = root.phone;
            if (!phone) return "error: no paired phone";
            return phone.name + ": " + (phone.online ? (phone.battery >= 0 ? phone.battery + "%" : "connected") : "not connected");
        }
    }
}

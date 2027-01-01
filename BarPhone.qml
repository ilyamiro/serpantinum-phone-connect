import QtQuick
import Quickshell
import qs as Shell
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

    onClicked: root.togglePopup("phone")
    onIsFaceVisibleChanged: if (!isFaceVisible) hoverMenu.hide()
    Component.onDestruction: hoverMenu.hide()

    Shell.HoverMenuController {
        id: hoverMenu

        function hide() {
            resetHover();
            isVisible = false;
        }

        onIsVisibleChanged: if (root.main) root.main.popoutsShown += isVisible ? 1 : -1
    }

    Item {
        parent: root
        anchors.fill: parent

        HoverHandler {
            enabled: !root.isPreview && root.main !== null
            onHoveredChanged: {
                if (!hovered) {
                    hoverMenu.itemExited();
                    return;
                }
                const point = root.anchorPointFor(root);
                const position = root.barWindow.barPosition;
                Shell.TrayMenuController.hide();
                Shell.PrivacyMenuController.hide();
                hoverMenu.hoveredItems++;
                hoverMenu.place(root.barWindow.screen, point.x, point.y, position === "right", position === "bottom", root.isVertical);
                hoverMenu.isVisible = !root.main.popupShown;
            }
        }
    }

    Connections {
        target: root.main

        function onPopupShownChanged() {
            hoverMenu.hide();
        }
    }

    Connections {
        target: Shell.TrayMenuController

        function onIsVisibleChanged() {
            if (Shell.TrayMenuController.isVisible) hoverMenu.hide();
        }
    }

    Connections {
        target: Shell.PrivacyMenuController

        function onIsVisibleChanged() {
            if (Shell.PrivacyMenuController.isVisible) hoverMenu.hide();
        }
    }

    Connections {
        target: root.isPreview ? null : root.barWindow

        function onBarPositionChanged() {
            hoverMenu.hide();
        }

        function onIsRevealedChanged() {
            if (!root.barWindow.isRevealed) hoverMenu.hide();
        }
    }

    LazyLoader {
        active: !root.isPreview && root.main !== null && root.barWindow !== null

        PhonePopout {
            plugin: root.plugin
            controller: hoverMenu
            bar: root.barWindow
            onClicked: root.togglePopup("phone")
        }
    }

    Grid {
        columns: root.isVertical || !label.visible ? 1 : 2
        spacing: root.s(5)
        horizontalItemAlignment: Grid.AlignHCenter
        verticalItemAlignment: Grid.AlignVCenter

        PluginIcon {
            text: dropArea.containsDrag ? "󰕒" : (root.online ? (root.charging ? "󰂄" : "󰄜") : "󰥐")
            font.pixelSize: root.s(15)
            color: dropArea.containsDrag ? plugin.theme.mauve : (root.low ? plugin.theme.red : (root.online ? plugin.theme.accentColor(plugin.setting("barAccent", "text")) : plugin.theme.overlay1))
        }

        PluginText {
            id: label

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

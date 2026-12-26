#!/bin/sh
service=org.kde.kdeconnect
root=/modules/kdeconnect

list() {
    busctl --user -- call "$service" "$@" 2>/dev/null | cut -d' ' -f3- | tr -d '"'
}

show() {
    json=$(busctl --user --json=short -- call "$service" "$3" org.freedesktop.DBus.Properties GetAll s "$service.$4" 2>/dev/null) || return
    printf '%s\t%s\t%s\n' "$1" "$2" "$json"
}

busctl --user -- call "$service" "$root" "$service.daemon" devices >/dev/null || exit 1

for id in $(list "$root" "$service.daemon" devices); do
    path=$root/devices/$id
    show device "$id" "$path" device
    printf 'features\t%s\t%s\n' "$id" "$(list "$path" "$service.device" loadedPlugins)"
    show battery "$id" "$path/battery" device.battery
    show signal "$id" "$path/connectivity_report" device.connectivity_report
    [ "$1" = full ] || continue
    for key in $(list "$path/notifications" "$service.device.notifications" activeNotifications); do
        show "notification:$key" "$id" "$path/notifications/$key" device.notifications.notification
    done
done
exit 0

# Phone Connect

Your phone in the bar of [Serpantinum](https://github.com/ilyamiro/serpantinum), through [KDE Connect](https://kdeconnect.kde.org).

- See its battery, network and notifications, and reply to or dismiss a notification
- Send files, text, links and the clipboard, also by dropping them on the bar icon or the popup
- Ring it, browse its files and open its messages
- Pair and unpair phones, tablets and computers

![Phone Connect](preview.png)

## Install

```sh
serpantinum plugin install serpantinum.phone-connect
```

Install KDE Connect on this computer and on your phone, and join the same network. A firewall has to let TCP and UDP ports 1714 to 1764 through. On NixOS, `programs.kdeconnect.enable = true` does both on the computer. Browsing files also needs `sshfs`.

Add **Phone Connect** to the bar and click it, or open it from the launcher. Then pair your phone.

## Commands

```sh
serpantinum plugin ipc serpantinum.phone-connect ring
serpantinum plugin ipc serpantinum.phone-connect clipboard
serpantinum plugin ipc serpantinum.phone-connect text "Hello"
serpantinum plugin ipc serpantinum.phone-connect send ~/photo.jpg
serpantinum plugin ipc serpantinum.phone-connect status
```

It asks for the permission to run commands, which it uses to talk to KDE Connect with `busctl`, a part of systemd.

#!/usr/bin/python3
import os
from pathlib import Path

import dbus


bus = dbus.SessionBus()
watcher = "org.kde.StatusNotifierWatcher"
if bus.name_has_owner(watcher):
    tray = bus.get_object(watcher, "/StatusNotifierWatcher")
    items = dbus.Interface(tray, "org.freedesktop.DBus.Properties").Get(
        watcher, "RegisteredStatusNotifierItems"
    )
    for item in items:
        service, path = item.split("/", 1)
        if not path.startswith("org/ayatana/NotificationItem/com_pylogmon_Manggo_"):
            continue

        menu = dbus.Interface(
            bus.get_object(service, f"/{path}/Menu"), "com.canonical.dbusmenu"
        )
        _, (_, _, entries) = menu.GetLayout(0, 1, ["label"])
        for entry_id, properties, _ in entries:
            if properties.get("label") == "Input Translation":
                menu.Event(entry_id, "clicked", dbus.String("", variant_level=1), 0)
                raise SystemExit(0)
        raise SystemExit("Manggo's Input Translation tray action was not found.")

binary = Path.home() / ".local/bin/manggo"
if binary.is_file():
    os.execv(binary, [str(binary), "-action", "input-translation"])
os.execlp("manggo", "manggo", "-action", "input-translation")

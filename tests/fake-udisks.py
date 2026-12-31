#!/usr/bin/env python3
"""A stand-in for the UDisks2 disk service, for trying the Drives window.

Takes the name org.freedesktop.UDisks2 on the bus named by
DBUS_SESSION_BUS_ADDRESS and offers a made-up set of drives:

    an internal disk            must not be listed
    a USB stick, two parts      PHOTOS (not mounted) and backup (mounted)
    a memory card               no label; mounting it is refused
    a card reader with no card  must not be listed
    an encrypted USB disk       listed, cannot be mounted
    a blank USB stick           listed as unformatted

Mounting makes a directory below the one given as the first argument, so
that the window has a real place to measure. Unmounting "backup" fails as a
drive in use does. One command per line is read from the named pipe given as
the second argument:

    plug        a new USB stick, NEWSTICK, appears
    unplug      it goes again
    quit
"""
import os
import sys
import threading

import dbus
import dbus.mainloop.glib
import dbus.service
from gi.repository import GLib

NAME = "org.freedesktop.UDisks2"
ROOT = "/org/freedesktop/UDisks2"
BLOCK = NAME + ".Block"
DRIVE = NAME + ".Drive"
FILESYSTEM = NAME + ".Filesystem"
PARTITION = NAME + ".Partition"
TABLE = NAME + ".PartitionTable"
ENCRYPTED = NAME + ".Encrypted"
GIGABYTE = 1024 ** 3

media, pipe = sys.argv[1], sys.argv[2]


def text(value):
    return dbus.ByteArray(value.encode() + b"\0")


def drive(vendor, model, bus, removable=True, media_available=True, size=8 * GIGABYTE):
    return {DRIVE: {
        "Vendor": vendor, "Model": model, "ConnectionBus": bus,
        "Removable": dbus.Boolean(removable), "MediaRemovable": dbus.Boolean(removable),
        "MediaAvailable": dbus.Boolean(media_available), "Optical": dbus.Boolean(False),
        "Size": dbus.UInt64(size),
    }}


def block(device, drive_path, size, usage="", kind="", label="", system=False, extra=None):
    interfaces = {BLOCK: {
        "Device": text(device), "Drive": dbus.ObjectPath(drive_path), "Size": dbus.UInt64(size),
        "IdUsage": usage, "IdType": kind, "IdLabel": label,
        "HintSystem": dbus.Boolean(system), "HintIgnore": dbus.Boolean(False),
        "ReadOnly": dbus.Boolean(False), "CryptoBackingDevice": dbus.ObjectPath("/"),
    }}
    interfaces.update(extra or {})
    return interfaces


def filesystem(mount_point=None):
    points = [text(mount_point)] if mount_point else []
    return {FILESYSTEM: {"MountPoints": dbus.Array(points, signature="ay")}}


class Service(dbus.service.Object):
    def __init__(self, bus):
        super().__init__(bus, ROOT)
        self.bus = bus
        self.objects = {}
        self.volumes = {}

    def add(self, path, interfaces, announce=False):
        self.objects[path] = interfaces
        if FILESYSTEM in interfaces:
            self.volumes[path] = Volume(self, path)
        if announce:
            self.InterfacesAdded(dbus.ObjectPath(path), self.described(interfaces))

    def remove(self, path):
        interfaces = self.objects.pop(path)
        volume = self.volumes.pop(path, None)
        if volume:
            volume.remove_from_connection()
        self.InterfacesRemoved(dbus.ObjectPath(path), dbus.Array(list(interfaces), signature="s"))

    @staticmethod
    def described(interfaces):
        return dbus.Dictionary(
            {name: dbus.Dictionary(values, signature="sv") for name, values in interfaces.items()},
            signature="sa{sv}")

    @dbus.service.method("org.freedesktop.DBus.ObjectManager", out_signature="a{oa{sa{sv}}}")
    def GetManagedObjects(self):
        return dbus.Dictionary(
            {dbus.ObjectPath(path): self.described(interfaces) for path, interfaces in self.objects.items()},
            signature="oa{sa{sv}}")

    @dbus.service.signal("org.freedesktop.DBus.ObjectManager", signature="oa{sa{sv}}")
    def InterfacesAdded(self, path, interfaces):
        pass

    @dbus.service.signal("org.freedesktop.DBus.ObjectManager", signature="oas")
    def InterfacesRemoved(self, path, interfaces):
        pass


class Refused(dbus.DBusException):
    _dbus_error_name = NAME + ".Error.NotAuthorizedCanObtain"


class Busy(dbus.DBusException):
    _dbus_error_name = NAME + ".Error.DeviceBusy"


class Volume(dbus.service.Object):
    def __init__(self, service, path):
        super().__init__(service.bus, path)
        self.service = service
        self.path = path

    def set_mount_point(self, mount_point):
        points = dbus.Array([text(mount_point)] if mount_point else [], signature="ay")
        self.service.objects[self.path][FILESYSTEM]["MountPoints"] = points
        self.PropertiesChanged(FILESYSTEM, {"MountPoints": points}, [])

    @dbus.service.method(FILESYSTEM, in_signature="a{sv}", out_signature="s")
    def Mount(self, options):
        label = self.service.objects[self.path][BLOCK]["IdLabel"]
        if not label:
            raise Refused("Not authorized to perform operation")
        mount_point = os.path.join(media, label)
        os.makedirs(mount_point, exist_ok=True)
        self.set_mount_point(mount_point)
        return mount_point

    @dbus.service.method(FILESYSTEM, in_signature="a{sv}")
    def Unmount(self, options):
        if self.service.objects[self.path][BLOCK]["IdLabel"] == "backup":
            raise Busy("Error unmounting /dev/sdb2: target is busy")
        self.set_mount_point(None)

    @dbus.service.signal("org.freedesktop.DBus.Properties", signature="sa{sv}as")
    def PropertiesChanged(self, interface, changed, invalidated):
        pass


dbus.mainloop.glib.DBusGMainLoop(set_as_default=True)
bus = dbus.SessionBus()
name = dbus.service.BusName(NAME, bus)
service = Service(bus)
loop = GLib.MainLoop()

os.makedirs(os.path.join(media, "backup"), exist_ok=True)
drives, blocks = ROOT + "/drives/", ROOT + "/block_devices/"
service.add(drives + "internal", drive("Samsung", "SSD 990", "", removable=False, size=512 * GIGABYTE))
service.add(blocks + "nvme0n1p2", block("/dev/nvme0n1p2", drives + "internal", 500 * GIGABYTE, "filesystem",
                                        "ext4", "root", system=True, extra=filesystem("/")))
service.add(drives + "stick", drive("Kingston", "DataTraveler 3.0", "usb"))
service.add(blocks + "sdb", block("/dev/sdb", drives + "stick", 8 * GIGABYTE, extra={TABLE: {"Type": "dos"}}))
service.add(blocks + "sdb1", block("/dev/sdb1", drives + "stick", 6 * GIGABYTE, "filesystem", "vfat", "PHOTOS",
                                   extra={**filesystem(), PARTITION: {"IsContainer": dbus.Boolean(False)}}))
service.add(blocks + "sdb2", block("/dev/sdb2", drives + "stick", 2 * GIGABYTE, "filesystem", "ext4", "backup",
                                   extra={**filesystem(os.path.join(media, "backup")),
                                          PARTITION: {"IsContainer": dbus.Boolean(False)}}))
service.add(drives + "card", drive("", "SD32G", "sdio", size=32 * GIGABYTE))
service.add(blocks + "mmcblk0p1", block("/dev/mmcblk0p1", drives + "card", 32 * GIGABYTE, "filesystem", "exfat",
                                        extra=filesystem()))
service.add(drives + "reader", drive("Generic", "Card Reader", "usb", media_available=False, size=0))
service.add(blocks + "sdc", block("/dev/sdc", drives + "reader", 0))
service.add(drives + "secret", drive("WD", "My Passport", "usb", size=1024 * GIGABYTE))
service.add(blocks + "sdd1", block("/dev/sdd1", drives + "secret", 1000 * GIGABYTE, "crypto", "crypto_LUKS",
                                   extra={ENCRYPTED: {}}))
service.add(drives + "blank", drive("SanDisk", "Cruzer", "usb", size=512 * 1024 ** 2))
service.add(blocks + "sde", block("/dev/sde", drives + "blank", 512 * 1024 ** 2))


def obey(command):
    if command == "plug" and drives + "new" not in service.objects:
        service.add(drives + "new", drive("Verbatim", "Store n Go", "usb", size=16 * GIGABYTE), announce=True)
        service.add(blocks + "sdf1", block("/dev/sdf1", drives + "new", 16 * GIGABYTE, "filesystem", "vfat",
                                           "NEWSTICK", extra=filesystem()), announce=True)
    elif command == "unplug" and drives + "new" in service.objects:
        service.remove(blocks + "sdf1")
        service.remove(drives + "new")
    elif command == "quit":
        loop.quit()
    return False


def listen():
    while True:
        with open(pipe) as commands:
            for line in commands:
                GLib.idle_add(obey, line.strip())


threading.Thread(target=listen, daemon=True).start()
print("ready", flush=True)
loop.run()

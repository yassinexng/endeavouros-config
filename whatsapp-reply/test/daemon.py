"""Minimal notification server on the test's private session bus."""
import json
import sys

import dbus.service
from dbus.mainloop.glib import DBusGMainLoop
from gi.repository import GLib

NAME = 'org.freedesktop.Notifications'
DBusGMainLoop(set_as_default=True)
loop = GLib.MainLoop()


class Daemon(dbus.service.Object):
    next_id = 1

    @dbus.service.method(NAME, out_signature='ssss')
    def GetServerInformation(self):
        return ('Test', 'Local', '1', '1.2')

    @dbus.service.method(NAME, out_signature='as')
    def GetCapabilities(self):
        return ['actions', 'body', 'inline-reply', 'body-markup', 'persistence']

    @dbus.service.method(NAME, in_signature='susssasa{sv}i', out_signature='u')
    def Notify(self, app, replace, icon, title, body, actions, hints, timeout):
        key = int(replace) or self.next_id
        self.next_id += 1
        print(json.dumps(dict(id=key, title=title, body=body, actions=actions)), flush=True)
        return key

    @dbus.service.method(NAME, in_signature='u')
    def CloseNotification(self, key):
        self.NotificationClosed(key, 3)

    @dbus.service.signal(NAME, signature='uu')
    def NotificationClosed(self, key, reason):
        pass

    @dbus.service.signal(NAME, signature='us')
    def NotificationReplied(self, key, text):
        pass

    @dbus.service.signal(NAME, signature='us')
    def ActionInvoked(self, key, action):
        pass


def receive(stream, condition):
    line = stream.readline()
    if not line:
        loop.quit()
        return False
    key, text = json.loads(line)
    if text:
        daemon.NotificationReplied(key, text)
    else:
        daemon.ActionInvoked(key, 'default')
    return True


name = dbus.service.BusName(NAME, bus=dbus.SessionBus(), do_not_queue=True)
daemon = Daemon(name, '/org/freedesktop/Notifications')
GLib.io_add_watch(sys.stdin, GLib.IO_IN | GLib.IO_HUP, receive)
print('{}', flush=True)
loop.run()

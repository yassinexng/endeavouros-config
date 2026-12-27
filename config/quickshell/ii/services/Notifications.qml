pragma Singleton
pragma ComponentBehavior: Bound

import qs.modules.common
import qs.services
import qs
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications

/**
 * Provides extra features not in Quickshell.Services.Notifications:
 *  - Persistent storage
 *  - Popup notifications, with timeout
 *  - Notification groups by app
 */
Singleton {
	id: root
    component Notif: QtObject {
        id: wrapper
        required property int notificationId // Could just be `id` but it conflicts with the default prop in QtObject
        property Notification notification
        property list<var> actions: notification?.actions.map((action) => ({
            "identifier": action.identifier,
            "text": action.text,
        })) ?? []
        property bool popup: false
        property bool isTransient: notification?.hints.transient ?? false
        property string appIcon: notification?.appIcon ?? ""
        property string appName: notification?.appName ?? replyApp
        property string body: notification?.body ?? ""
        property string image: notification?.image ?? ""
        property string summary: notification?.summary ?? ""
        property double time
        property string urgency: notification?.urgency.toString() ?? "normal"
        property Timer timer
        // Drafts stay in the live wrapper, never in history JSON.
        property string replyApp
        property string draft
        readonly property bool held: root.composingId === notificationId || sent.running
        property Timer sent: Timer {
            interval: root.feedback.timeout
            onTriggered: {
                if (!wrapper.notification) root.discardNotification(wrapper.notificationId);
                else Qt.callLater(root.timeoutNotification, wrapper.notificationId);
            }
        }

        onNotificationChanged: {
            if (notification === null && !held && !draft && root.list.indexOf(wrapper) !== -1) {
                root.discardNotification(notificationId);
            }
        }
    }

    function notifToJSON(notif) {
        if (!notif) return null;
        return {
            "notificationId": notif.notificationId,
            "actions": notif.actions,
            "appIcon": notif.appIcon,
            "appName": notif.appName,
            "body": notif.body,
            "image": notif.image,
            "summary": notif.summary,
            "time": notif.time,
            "urgency": notif.urgency,
        }
    }
    function notifToString(notif) {
        return JSON.stringify(notifToJSON(notif), null, 2);
    }

    component NotifTimer: Timer {
        required property int notificationId
        interval: 7000
        running: true
        onTriggered: () => {
            const index = root.list.findIndex((notif) => notif && notif.notificationId === notificationId);
            if (index === -1) {
                destroy();
                return;
            }
            const notifObject = root.list[index];
            if (notifObject.held) return;
            if (notifObject.isTransient) root.discardNotification(notificationId);
            else root.timeoutNotification(notificationId);
            destroy();
        }
    }

    property bool silent: false
    readonly property var feedback: Config.options.osd
    property int unread: 0
    property var filePath: Directories.notificationsPath
    property bool updatingList: false
    property list<Notif> list: []
    readonly property bool privateView: GlobalStates.conceal
    property var popupList: privateView ? [] : list.filter((notif) => notif?.popup);
    property var composer: null
    readonly property int composingId: composer?.entry?.notificationId ?? -1
    onPrivateViewChanged: if (privateView) composer?.finish(false)

    property bool popupInhibited: (GlobalStates?.sidebarRightOpen ?? false) || silent
        || (GlobalStates?.fullscreen ?? false) || (GlobalStates?.recording ?? false)
    property var latestTimeForApp: Object.create(null)
    Component {
        id: notifComponent
        Notif {}
    }
    Component {
        id: notifTimerComponent
        NotifTimer {}
    }

    function stringifyList(list) {
        return JSON.stringify(list.filter(Boolean).map((notif) => notifToJSON(notif)), null, 2);
    }

    onListChanged: {
        if (root.updatingList) return;
        root.updatingList = true;
        try {
            const historyCap = Config?.options?.notifications?.historyCap ?? 200;
            if (root.list.length > historyCap) {
                // Assign a new array instead of mutating the QML list in place:
                // splice() inside onListChanged can re-enter this handler recursively.
                const overflow = root.list.slice(0, root.list.length - historyCap);
                root.list = root.list.slice(root.list.length - historyCap);
                overflow.forEach(notif => {
                    notif?.notification?.dismiss?.();
                    notif?.destroy(350);
                });
            }
            const latest = Object.create(null);
            root.list.forEach((notif) => {
                if (!notif) return;
                latest[notif.appName] = Math.max(latest[notif.appName] || 0, notif.time);
            });
            root.latestTimeForApp = latest;
            Qt.callLater(root.saveHistory);
        } finally {
            root.updatingList = false;
        }
    }

    function saveHistory() {
        notifFileView.setText(stringifyList(root.list));
    }

    function appNameListForGroups(groups) {
        return Object.keys(groups).sort((a, b) => {
            // Sort by time, descending
            return groups[b].time - groups[a].time;
        });
    }

    function groupsForList(list) {
        const groups = Object.create(null);
        list.forEach((notif) => {
            if (!notif) return;
            if (!groups[notif.appName]) {
                groups[notif.appName] = {
                    appName: notif.appName,
                    appIcon: notif.appIcon,
                    notifications: [],
                    time: 0
                };
            }
            groups[notif.appName].notifications.push(notif);
            // Always set to the latest time in the group
            groups[notif.appName].time = latestTimeForApp[notif.appName] || notif.time;
        });
        return groups;
    }

    property var groupsByAppName: groupsForList(root.privateView ? [] : root.list)
    property var popupGroupsByAppName: groupsForList(root.popupList)
    property list<string> appNameList: appNameListForGroups(root.groupsByAppName)
    property list<string> popupAppNameList: appNameListForGroups(root.popupGroupsByAppName)

    // Quickshell's notification IDs starts at 1 on each run, while saved notifications
    // can already contain higher IDs. This is for avoiding id collisions
    property int idOffset
    signal initDone();
    signal notify(notification: var);
    signal discard(id: int);
    signal discardAll();
    signal timeout(id: var);

	NotificationServer {
        id: notifServer
        // actionIconsSupported: true
        actionsSupported: true
        inlineReplySupported: true
        bodyHyperlinksSupported: true
        bodyImagesSupported: true
        bodyMarkupSupported: true
        bodySupported: true
        imageSupported: true
        keepOnReload: false
        persistenceSupported: true

        onNotification: (notification) => {
            if (!notification) return;
            notification.tracked = true
            const newNotifObject = notifComponent.createObject(root, {
                "notificationId": notification.id + root.idOffset,
                "notification": notification,
                "time": Date.now(),
            });
            if (!newNotifObject) return;
			root.list = [...root.list, newNotifObject];

            // Popup
            if (!root.popupInhibited && !root.privateView && (!GlobalStates.quietScene || notification.urgency === NotificationUrgency.Critical)) {
                newNotifObject.popup = true;
                if (notification.expireTimeout != 0) {
                    newNotifObject.timer = notifTimerComponent.createObject(newNotifObject, {
                        "notificationId": newNotifObject.notificationId,
                        "interval": notification.expireTimeout < 0 ? (Config?.options.notifications.timeout ?? 7000) : notification.expireTimeout,
                    });
                }
                root.unread++;
            }
            root.notify(newNotifObject);
            const soundConfig = Config?.options?.notifications?.sound;
            if (soundConfig?.enable && !root.silent
                && !(soundConfig.mutedApps ?? []).includes(newNotifObject.appName)
                && !GlobalStates.fullscreen && !GlobalStates.quietScene) {
                Audio.playSystemSound("message-new-instant");
            }
        }
    }

    function markAllRead() {
        root.unread = 0;
    }

    function discardNotification(id) {
        console.log("[Notifications] Discarding notification with ID: " + id);
        const index = root.list.findIndex((notif) => notif && notif.notificationId === id);
        const notifServerIndex = notifServer.trackedNotifications.values.findIndex((notif) => notif && notif.id + root.idOffset === id);
        if (index !== -1) {
            const removed = root.list[index];
            root.list = root.list.filter(notif => notif !== removed);
            // Allow exit transitions to finish reading the wrapper.
            removed.destroy(350);
        }
        if (notifServerIndex !== -1) {
            notifServer.trackedNotifications.values[notifServerIndex].dismiss()
        }
        root.discard(id); // Emit signal
    }

    function discardAllNotifications() {
        const removed = root.list.slice();
        root.list = [];
        removed.forEach(notif => notif?.destroy(350));
        notifServer.trackedNotifications.values.slice().forEach((notif) => {
            notif.dismiss()
        })
        root.discardAll();
    }

    function cancelTimeout(id) {
        const index = root.list.findIndex((notif) => notif && notif.notificationId === id);
        if (root.list[index] != null)
            root.list[index].timer?.stop();
    }

    function timeoutNotification(id) {
        const index = root.list.findIndex((notif) => notif && notif.notificationId === id);
        if (root.list[index]?.held) return;
        if (root.list[index] != null)
            root.list[index].popup = false;
        root.timeout(id);
    }

    function timeoutAll() {
        root.popupList.slice().forEach(notif => root.timeoutNotification(notif.notificationId));
    }

    function attemptInvokeAction(id, notifIdentifier) {
        console.log("[Notifications] Attempting to invoke action with identifier: " + notifIdentifier + " for notification ID: " + id);
        const notifServerIndex = notifServer.trackedNotifications.values.findIndex((notif) => notif && notif.id + root.idOffset === id);
        console.log("Notification server index: " + notifServerIndex);
        if (notifServerIndex !== -1) {
            const notifServerNotif = notifServer.trackedNotifications.values[notifServerIndex];
            const action = notifServerNotif.actions.find((action) => action.identifier === notifIdentifier);
            // console.log("Action found: " + JSON.stringify(action));
            if (!action) return
            action.invoke()
        }
        else {
            console.log("Notification not found in server: " + id)
        }
        root.discardNotification(id);
    }

    function triggerListChange() {
        root.list = root.list.slice(0)
    }

    function refresh() {
        notifFileView.reload()
    }

    Component.onCompleted: {
        refresh()
    }

    FileView {
        id: notifFileView
        path: Qt.resolvedUrl(filePath)
        onLoaded: {
            const fileContents = notifFileView.text()
            const parsed = JSON.parse(fileContents)
            const old = root.list.slice();
            root.list = (Array.isArray(parsed) ? parsed : []).filter(Boolean).map((notif) => {
                return notifComponent.createObject(root, {
                    "notificationId": notif.notificationId,
                    "actions": [], // Notification actions are meaningless if they're not tracked by the server or the sender is dead
                    "appIcon": notif.appIcon,
                    "appName": notif.appName,
                    "body": notif.body,
                    "image": notif.image,
                    "summary": notif.summary,
                    "time": notif.time,
                    "urgency": notif.urgency,
                });
            }).filter(Boolean);
            old.forEach(notif => notif?.destroy(350));
            // Find largest notificationId
            let maxId = 0
            root.list.forEach((notif) => {
                if (notif) maxId = Math.max(maxId, notif.notificationId)
            })

            console.log("[Notifications] File loaded")
            root.idOffset = maxId
            root.initDone()
        }
        onLoadFailed: (error) => {
            if(error == FileViewError.FileNotFound) {
                console.log("[Notifications] File not found, creating new file.")
                root.list = []
                notifFileView.setText(stringifyList(root.list));
            } else {
                console.log("[Notifications] Error loading file: " + error)
            }
        }
    }
}

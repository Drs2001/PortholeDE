pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications

// Owns the notification state. Bar.qml's NotificationServer feeds addNotification().
//
// Windows-style lifecycle: a notification shows as a toast (NotificationPopup), and
// when the toast times out it moves to the notification centre — it is NOT expired,
// so its action buttons keep working there. It leaves the centre when the user
// dismisses it (or "Clear all"), invokes a non-resident action, or the app withdraws
// it. Transient notifications (an app hint) skip the centre and expire with the toast.
Singleton {
    id: root

    readonly property int defaultTimeoutMs: 5000
    // Oldest notifications beyond this are dismissed so the centre can't grow forever.
    readonly property int historyLimit: 50

    // Notifications in the centre (entries, see makeEntry), oldest first.
    property var notifications: []
    // The entry currently shown as a toast, or null.
    property var current: null
    // Entries waiting for their toast.
    property var notificationQueue: []

    // Set by the notification centre while it is open: toasts are pointless then,
    // and everything counts as seen.
    property bool centerOpen: false
    // Notifications that arrived since the centre was last opened (badge on the clock).
    property int unreadCount: 0

    // Do Not Disturb: no toasts except critical ones; everything still lands in the
    // centre. Saved across restarts.
    readonly property bool doNotDisturb: settings.doNotDisturb
    function setDoNotDisturb(on) {
        settings.doNotDisturb = on
        settingsFile.writeAdapter()
        if (on && current && current.urgency !== NotificationUrgency.Critical) hideCurrent()
    }

    FileView {
        id: settingsFile
        path: Quickshell.statePath("notifications.json")
        // A missing file is normal on first run; defaults below apply.
        printErrors: false
        JsonAdapter {
            id: settings
            property bool doNotDisturb: false
        }
    }

    function makeEntry(notification) {
        return {
            id: notification.id,
            appName: notification.appName,
            summary: notification.summary,
            body: notification.body,
            icon: notification.appIcon,
            desktopEntry: notification.desktopEntry, // used to find the app icon when appIcon is empty
            image: notification.image,
            urgency: notification.urgency,
            timestamp: Date.now(),
            ref: notification                         // live object: actions, dismiss(), expire()
        }
    }

    function addNotification(notification) {
        var entry = makeEntry(notification)

        // If the app withdraws it (or it is dismissed/expired anywhere), drop it everywhere.
        notification.closed.connect(function() { root.forget(entry.id) })

        if (!notification.transient) {
            var list = notifications.concat([entry])
            while (list.length > historyLimit) {
                var oldest = list.shift()
                if (oldest.ref) oldest.ref.dismiss()
            }
            notifications = list
            if (!centerOpen) unreadCount++
        }

        var critical = entry.urgency === NotificationUrgency.Critical
        if (centerOpen) {
            // The user is already looking at the centre; no toast needed.
            if (notification.transient) notification.expire()
            return
        }
        if (doNotDisturb && !critical) {
            if (notification.transient) notification.expire()
            return
        }

        if (current === null) {
            current = entry
        } else if (critical) {
            notificationQueue = [entry].concat(notificationQueue)  // critical jumps the queue
        } else {
            notificationQueue = notificationQueue.concat([entry])
        }
    }

    // How long the toast should stay up for an entry; 0 = until dismissed.
    function timeoutFor(entry) {
        if (!entry) return 0
        if (entry.urgency === NotificationUrgency.Critical) return 0
        var t = entry.ref ? entry.ref.expireTimeout : -1   // seconds; <= 0 = server default
        return t > 0 ? Math.round(t * 1000) : defaultTimeoutMs
    }

    // Toast timed out: transient notifications expire, the rest stay in the centre.
    function hideCurrent() {
        if (current && current.ref && current.ref.transient) current.ref.expire()
        showNext()
    }

    // User closed the toast with its X: dismiss it entirely (like Windows' X on a toast).
    function dismissCurrent() {
        if (current) dismiss(current.id)
        showNext()
    }

    // Dismiss one notification (toast or centre). Its `closed` signal removes it.
    function dismiss(notifId) {
        var entry = notifications.find(n => n.id === notifId)
            ?? (current && current.id === notifId ? current : null)
            ?? notificationQueue.find(n => n.id === notifId)
        if (entry && entry.ref) entry.ref.dismiss()
        else forget(notifId)
    }

    function clearAll() {
        var list = notifications.slice()
        for (var i = 0; i < list.length; i++) {
            if (list[i].ref) list[i].ref.dismiss()
        }
        notifications = []
        unreadCount = 0
    }

    // User clicked one of the notification's action buttons (toast or centre).
    function invokeAction(action, notifId) {
        action.invoke()   // the server closes non-resident notifications after invoking
        if (current && current.id === notifId) showNext()
    }

    function openCenter() {
        centerOpen = true
        unreadCount = 0
        // Everything is visible in the centre now, so drop pending toasts
        // (transient ones have no place in the centre, so they expire).
        var pending = notificationQueue.concat(current ? [current] : [])
        notificationQueue = []
        current = null
        for (var i = 0; i < pending.length; i++) {
            if (pending[i].ref && pending[i].ref.transient) pending[i].ref.expire()
        }
    }

    function closeCenter() {
        centerOpen = false
    }

    function showNext() {
        current = null
        if (notificationQueue.length === 0) return
        var queue = notificationQueue.slice()
        var next = queue.shift()
        notificationQueue = queue
        // Let the old popup unmap before the next one maps (avoids a resize flash).
        Qt.callLater(function() { root.current = next })
    }

    function forget(notifId) {
        notifications = notifications.filter(n => n.id !== notifId)
        notificationQueue = notificationQueue.filter(n => n.id !== notifId)
        if (current && current.id === notifId) showNext()
    }

    // "now", "5m", "2h", then the date — for the centre's timestamps.
    function relativeTime(timestamp, now) {
        var mins = Math.floor((now - timestamp) / 60000)
        if (mins < 1) return "now"
        if (mins < 60) return mins + "m ago"
        var hours = Math.floor(mins / 60)
        if (hours < 24) return hours + "h ago"
        return Qt.formatDateTime(new Date(timestamp), "MMM d")
    }
}

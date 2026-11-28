pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Notifications

// Owns the notification state. Bar.qml's NotificationServer feeds addNotification();
// a single NotificationPopup (on the focused monitor) shows `current`.
//
// Lifecycle: each live notification is tracked by the server until it is shown and
// then expired (timed out) or dismissed (closed by the user). Apps can also withdraw
// one themselves — the `closed` signal removes it from the queue/popup.
Singleton {
    id: root

    readonly property int defaultTimeoutMs: 5000
    readonly property int historyLimit: 50

    // Plain-data history (newest last), capped. For a future notification centre.
    property var notifications: []
    // The notification currently in the popup (an entry object, see makeEntry), or null.
    property var current: null
    // Entries waiting to be shown.
    property var notificationQueue: []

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

        // History keeps plain data only, so it never holds dead objects.
        var hist = notifications.slice()
        var plain = Object.assign({}, entry)
        delete plain.ref
        hist.push(plain)
        if (hist.length > historyLimit) hist = hist.slice(hist.length - historyLimit)
        notifications = hist

        // If the app withdraws it (or it is replaced/closed elsewhere), drop it.
        notification.closed.connect(function() { root.forget(entry.id) })

        if (current === null) {
            current = entry
        } else if (entry.urgency === NotificationUrgency.Critical) {
            notificationQueue = [entry].concat(notificationQueue)  // critical jumps the queue
        } else {
            notificationQueue = notificationQueue.concat([entry])
        }
    }

    // How long the popup should stay up for an entry; 0 = until dismissed.
    function timeoutFor(entry) {
        if (!entry) return 0
        if (entry.urgency === NotificationUrgency.Critical) return 0
        var t = entry.ref ? entry.ref.expireTimeout : -1   // seconds; <= 0 = server default
        return t > 0 ? Math.round(t * 1000) : defaultTimeoutMs
    }

    // User closed the popup.
    function dismissCurrent() {
        if (current && current.ref) current.ref.dismiss()
        showNext()
    }

    // Popup timed out.
    function expireCurrent() {
        if (current && current.ref) current.ref.expire()
        showNext()
    }

    // User clicked one of the notification's action buttons.
    function invokeAction(action) {
        action.invoke()   // the server closes the notification after invoking
        showNext()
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
        notificationQueue = notificationQueue.filter(n => n.id !== notifId)
        if (current && current.id === notifId) showNext()
    }

    function removeNotification(notifId) {
        notifications = notifications.filter(n => n.id !== notifId)
    }
}

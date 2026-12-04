import Foundation

extension NotificationCenter {
    /// Runs `action` on the main actor for every notification named `name` posted from now on, until the returned
    /// task is cancelled. The observer is in place when this returns: it is registered when the sequence and its
    /// iterator are made, not when the task first runs, so a notification posted right after the call is not missed.
    /// The action must not hold its owner strongly.
    func follow(_ name: Notification.Name, perform action: @escaping (Notification) -> Void) -> Task<Void, Never> {
        var posted = notifications(named: name).makeAsyncIterator()
        return Task {
            while let notification = await posted.next(isolation: #isolation), !Task.isCancelled { action(notification) }
        }
    }
}

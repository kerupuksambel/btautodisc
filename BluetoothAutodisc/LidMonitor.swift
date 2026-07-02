import Foundation
import IOKit

/// Streams clamshell (lid) state changes from `IOPMrootDomain`.
/// `events()` emits the current state once on subscription, then a new
/// value on every clamshell transition (`true` = closed, `false` = open).
///
/// The class is `nonisolated` end-to-end and `@unchecked Sendable`:
/// mutable state is guarded by `lock`, and IOKit callbacks land on a
/// private serial queue, not on the main thread.
final class LidMonitor: @unchecked Sendable {
    private let lock = NSLock()
    private var notifyPort: IONotificationPortRef?
    private var notification: io_object_t = 0
    private var rootDomain: io_service_t = 0
    private var continuations: [UUID: AsyncStream<Bool>.Continuation] = [:]
    private var onLidClose: (() -> Void)?
    private var onLidOpen: (() -> Void)?
    private var previousClosed: Bool?
    private let callbackQueue = DispatchQueue(label: "io.bluetoothautodisc.lidmonitor")

    nonisolated init?() {
        let matching = IOServiceMatching("IOPMrootDomain")
        let domain = IOServiceGetMatchingService(kIOMainPortDefault, matching)
        guard domain != 0 else { return nil }
        self.rootDomain = domain

        guard let port = IONotificationPortCreate(kIOMainPortDefault) else {
            IOObjectRelease(domain)
            return nil
        }
        self.notifyPort = port
        IONotificationPortSetDispatchQueue(port, callbackQueue)

        let context = Unmanaged.passUnretained(self).toOpaque()
        let kr = IOServiceAddInterestNotification(
            port,
            domain,
            kIOGeneralInterest,
            { refCon, _, _, _ in
                guard let refCon else { return }
                Unmanaged<LidMonitor>.fromOpaque(refCon)
                    .takeUnretainedValue()
                    .handleInterestNotification()
            },
            context,
            &notification
        )
        guard kr == KERN_SUCCESS else {
            IONotificationPortDestroy(port)
            IOObjectRelease(domain)
            return nil
        }
    }

    deinit {
        if notification != 0 { IOObjectRelease(notification) }
        if let port = notifyPort { IONotificationPortDestroy(port) }
        if rootDomain != 0 { IOObjectRelease(rootDomain) }
    }

    nonisolated var isLidClosed: Bool {
        guard rootDomain != 0,
              let value = IORegistryEntryCreateCFProperty(
                rootDomain,
                "AppleClamshellState" as CFString,
                kCFAllocatorDefault,
                0
              )?.takeRetainedValue() as? Bool
        else { return false }
        return value
    }

    nonisolated func events() -> AsyncStream<Bool> {
        AsyncStream { continuation in
            let id = UUID()
            self.lock.lock()
            self.continuations[id] = continuation
            self.lock.unlock()

            continuation.yield(self.isLidClosed)

            continuation.onTermination = { [weak self] _ in
                guard let self else { return }
                self.lock.lock()
                self.continuations[id] = nil
                self.lock.unlock()
            }
        }
    }

    nonisolated func setOnLidClose(_ handler: (() -> Void)?) {
        lock.lock()
        onLidClose = handler
        lock.unlock()
    }

    nonisolated func setOnLidOpen(_ handler: (() -> Void)?) {
        lock.lock()
        onLidOpen = handler
        lock.unlock()
    }

    nonisolated private func handleInterestNotification() {
        let closed = isLidClosed
        lock.lock()
        let prev = previousClosed
        previousClosed = closed
        let closeHandler = onLidClose
        let openHandler = onLidOpen
        let snapshot = Array(continuations.values)
        lock.unlock()

        // Only fire transition callbacks on actual state changes —
        // IOPMrootDomain kIOGeneralInterest fires for many reasons.
        if prev != closed {
            NSLog("[BluetoothAutodisc] lid event — closed: %@", closed ? "true" : "false")
            if closed { closeHandler?() } else { openHandler?() }
        }
        for c in snapshot { c.yield(closed) }
    }
}

import AppKit

// macOS 27 stopped reflowing the bar around an oversized item, so the wide-separator trick hides nothing.
// It does ship a private allowlist (exam "assessment mode"): MenuBarAgent conceals every app not on it.
final class Concealer {
    private static let frameworkPath = "/System/Library/PrivateFrameworks/MenuBarClientCore.framework/MenuBarClientCore"
    private static let configure = NSSelectorFromString("initWithAllowedSystemItems:allowedBundleIdentifiers:")
    private static let activate = NSSelectorFromString("activateWithConfiguration:completionHandler:")
    private static let invalidate = NSSelectorFromString("invalidate")

    private static let classes: (config: AnyClass, assertion: AnyClass)? = {
        guard dlopen(frameworkPath, RTLD_NOW) != nil,
              let config = NSClassFromString("MBAssessmentModeConfiguration"),
              let assertion = NSClassFromString("MBAssessmentModeAssertion"),
              config.instancesRespond(to: configure),
              assertion.instancesRespond(to: activate),
              assertion.instancesRespond(to: invalidate)
        else { return nil }
        return (config, assertion)
    }()

    static var isAvailable: Bool { classes != nil }

    private var token: AnyObject?
    private(set) var isActive = false

    func conceal(hiding hidden: Set<String>) {
        isActive = true
        lastHidden = hidden
        guard !isSuspended else { return }
        let running = Set(NSWorkspace.shared.runningApplications.compactMap(\.bundleIdentifier))
        apply(allowed: running.subtracting(hidden))
    }

    func reveal() {
        isActive = false
        isSuspended = false
        _ = token?.perform(Self.invalidate)
        token = nil
    }

    // While hidden, MenuBarAgent ignores clicks on the clock, so the hiding is lifted while the pointer is over it.
    private(set) var isSuspended = false
    private var lastHidden: Set<String> = []

    func suspend() {
        guard isActive, !isSuspended else { return }
        isSuspended = true
        _ = token?.perform(Self.invalidate)
        token = nil
    }

    func resume() {
        guard isSuspended else { return }
        isSuspended = false
        if isActive { conceal(hiding: lastHidden) }
    }

    private func apply(allowed: Set<String>) {
        guard let classes = Self.classes,
              let config = (classes.config.alloc() as AnyObject)
                .perform(Self.configure, with: (0...8).map { NSNumber(value: $0) } as NSArray, with: allowed.sorted() as NSArray)?
                .takeUnretainedValue(),
              let assertion = (classes.assertion.alloc() as AnyObject).perform(NSSelectorFromString("init"))?.takeUnretainedValue()
        else { return }

        let handler: @convention(block) (Any?) -> Void = { [weak self] error in
            DispatchQueue.main.async {
                guard let self, error == nil, self.isActive, !self.isSuspended else {
                    _ = assertion.perform(Self.invalidate)
                    if let error { NSLog("TuckBar: assertion rejected: \(error)") }
                    return
                }
                // Raise the new assertion before dropping the old one so nothing flickers.
                let previous = self.token
                self.token = assertion
                _ = previous?.perform(Self.invalidate)
            }
        }
        _ = assertion.perform(Self.activate, with: config, with: handler)
    }
}

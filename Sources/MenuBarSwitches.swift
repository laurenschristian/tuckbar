import AppKit

// macOS 27 broke the wide-separator trick. Flipping the "Allow in the Menu Bar" switches hides apps without
// the private concealment assertion, which also blocks clicks on the clock and hides Focus.
final class MenuBarSwitches {
    private typealias CopyFn = @convention(c) (CFString, CFString, CFString) -> Unmanaged<CFPropertyList>?
    private typealias SetFn = @convention(c) (CFString, CFPropertyList?, CFString, CFString) -> Void
    private typealias SyncFn = @convention(c) (CFString, CFString) -> DarwinBoolean

    private static let domain = "group.com.apple.controlcenter" as CFString
    private static let key = "trackedApplications" as CFString
    // cfprefsd treats the container path without its trailing slash as a different source.
    private static let container = (NSHomeDirectory() + "/Library/Group Containers/group.com.apple.controlcenter/") as CFString
    private static let switchedOffKey = "switchedOffInMenuBar"

    private static let functions: (copy: CopyFn, set: SetFn, sync: SyncFn)? = {
        let handle = dlopen(nil, RTLD_NOW)
        // The assessment-mode framework only exists on macOS 27, where the Menu Bar switches live.
        guard dlopen("/System/Library/PrivateFrameworks/MenuBarClientCore.framework/MenuBarClientCore", RTLD_NOW) != nil,
              let copy = dlsym(handle, "_CFPreferencesCopyAppValueWithContainer"),
              let set = dlsym(handle, "_CFPreferencesSetAppValueWithContainer"),
              let sync = dlsym(handle, "_CFPreferencesAppSynchronizeWithContainer")
        else { return nil }
        return (unsafeBitCast(copy, to: CopyFn.self), unsafeBitCast(set, to: SetFn.self), unsafeBitCast(sync, to: SyncFn.self))
    }()

    static var isAvailable: Bool { functions != nil }

    private static let bookmarkKey = "menuBarSwitchesBookmark"
    private static let file = NSHomeDirectory() + "/Library/Group Containers/group.com.apple.controlcenter/Library/Preferences/group.com.apple.controlcenter.plist"
    private var accessedURL: URL?

    // cfprefsd refuses another app's group container until the user picks the file in an Open panel once.
    var hasAccess: Bool {
        if accessedURL == nil, let data = UserDefaults.standard.data(forKey: Self.bookmarkKey) {
            var stale = false
            if let url = try? URL(resolvingBookmarkData: data, options: .withSecurityScope, relativeTo: nil, bookmarkDataIsStale: &stale),
               url.startAccessingSecurityScopedResource() {
                accessedURL = url
            }
        }
        return Self.readItems() != nil
    }

    func requestAccess() -> Bool {
        NSApp.activate(ignoringOtherApps: true)
        let panel = NSOpenPanel()
        panel.directoryURL = URL(fileURLWithPath: Self.file).deletingLastPathComponent()
        panel.nameFieldStringValue = (Self.file as NSString).lastPathComponent
        panel.message = "To hide menu bar apps on macOS 27, TuckBar flips the Allow in the Menu Bar switches. Select \u{201C}group.com.apple.controlcenter.plist\u{201D} and click Allow."
        panel.prompt = "Allow"
        guard panel.runModal() == .OK, let url = panel.url,
              url.resolvingSymlinksInPath().path == URL(fileURLWithPath: Self.file).resolvingSymlinksInPath().path,
              url.startAccessingSecurityScopedResource(),
              let bookmark = try? url.bookmarkData(options: .withSecurityScope, includingResourceValuesForKeys: nil, relativeTo: nil)
        else { return false }
        accessedURL = url
        UserDefaults.standard.set(bookmark, forKey: Self.bookmarkKey)
        return hasAccess
    }

    private(set) var isActive = false

    // Only switches TuckBar turned off are ever turned back on; one the user turned off stays off.
    private var switchedOff: Set<String> {
        get { Set(UserDefaults.standard.stringArray(forKey: Self.switchedOffKey) ?? []) }
        set { UserDefaults.standard.set(newValue.sorted(), forKey: Self.switchedOffKey) }
    }

    var trackedApps: Set<String> {
        guard let items = Self.readItems() else { return [] }
        return Set(stride(from: 0, to: items.count - 1, by: 2).compactMap { Self.bundleID(in: items[$0]) })
    }

    func conceal(hiding hidden: Set<String>) {
        isActive = true
        apply(hiding: hidden)
    }

    func reveal() {
        isActive = false
        apply(hiding: [])
    }

    private func apply(hiding hidden: Set<String>) {
        guard let functions = Self.functions, var items = Self.readItems() else { return }
        var off = switchedOff
        var changed = false
        for index in stride(from: 0, to: items.count - 1, by: 2) {
            guard let owner = Self.bundleID(in: items[index]), var entry = items[index + 1] as? [String: Any],
                  let allowed = entry["isAllowed"] as? Bool else { continue }
            if hidden.contains(owner) {
                guard allowed else { continue }
                entry["isAllowed"] = false
                off.insert(owner)
            } else if !allowed, off.contains(owner) {
                entry["isAllowed"] = true
                off.remove(owner)
            } else {
                if allowed { off.remove(owner) }
                continue
            }
            items[index + 1] = entry
            changed = true
        }
        // Recorded before the write so a crash mid-way is put right on the next launch.
        switchedOff = switchedOff.union(off)
        if changed, let data = try? PropertyListSerialization.data(fromPropertyList: items, format: .binary, options: 0) {
            functions.set(Self.key, data as CFData, Self.domain, Self.container)
            _ = functions.sync(Self.domain, Self.container)
        }
        switchedOff = off
    }

    private static func readItems() -> [Any]? {
        guard let functions, let raw = functions.copy(key, domain, container)?.takeRetainedValue() as? Data else { return nil }
        return (try? PropertyListSerialization.propertyList(from: raw, format: nil)) as? [Any]
    }

    private static func bundleID(in value: Any) -> String? {
        ((value as? [String: Any])?["bundle"] as? [String: Any])?["_0"] as? String
    }
}

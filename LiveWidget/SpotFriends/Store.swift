// Copied from github.com/notgabry/SpotFriends (46c4f7f). LiveContainer changes are marked "LiveContainer:".
import Foundation

// MARK: - Shared storage (App Group)

enum Store {
    /// Sideload tools (Sideloadly/AltStore) rename the App Group, so read the real one
    /// from the provisioning profile embedded at signing time.
    static let group: String = {
        if let url = Bundle.main.url(forResource: "embedded", withExtension: "mobileprovision"),
           let raw = try? Data(contentsOf: url),
           let text = String(data: raw, encoding: .isoLatin1),
           let start = text.range(of: "<?xml"), let end = text.range(of: "</plist>"),
           let xml = text[start.lowerBound..<end.upperBound].data(using: .isoLatin1),
           let plist = try? PropertyListSerialization.propertyList(from: xml, format: nil) as? [String: Any],
           let ents = plist["Entitlements"] as? [String: Any],
           let group = (ents["com.apple.security.application-groups"] as? [String])?.first {
            return group
        }
        return "group.com.spotfriends.app"
    }()

    // LiveContainer: `group` is LC's own group here, shared with LC and SideStore, so keep the widget's
    // token/friends/history cache in the extension's private defaults instead.
    static var defaults: UserDefaults { .standard }

    // LiveContainer: the guest app's App Group is redirected to <LC group>/LiveContainer/Data/AppGroup/<its group>
    // (NSFileManager+GuestHooks.m). Scan it because sideload tools may have renamed the guest's group.
    // Not found if "Isolate App Group" is on for SpotFriends in LC: that path is outside the App Group.
    private static var cookieFile: URL? {
        let fm = FileManager.default
        guard let root = fm.containerURL(forSecurityApplicationGroupIdentifier: group)?
            .appendingPathComponent("LiveContainer/Data/AppGroup") else { return nil }
        let dirs = (try? fm.contentsOfDirectory(at: root, includingPropertiesForKeys: nil)) ?? []
        return dirs.map { $0.appendingPathComponent("sp_dc") }.first { fm.fileExists(atPath: $0.path) }
    }

    /// sp_dc is a full-account session cookie: kept only in the App Group container
    /// (sandboxed to app + widget, encrypted at rest). Readable after first unlock so the widget can refresh.
    static var spDc: String? {
        get { cookieFile.flatMap { try? String(contentsOf: $0, encoding: .utf8) } }
        set {
            guard let file = cookieFile else { return }
            if let value = newValue {
                try? Data(value.utf8).write(to: file, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
            } else {
                try? FileManager.default.removeItem(at: file)
                defaults.removeObject(forKey: "token")
                defaults.removeObject(forKey: "tokenExp")
            }
        }
    }

    static func load<T: Decodable>(_ key: String) -> T? {
        defaults.data(forKey: key).flatMap { try? JSONDecoder().decode(T.self, from: $0) }
    }

    static func save<T: Encodable>(_ value: T, _ key: String) {
        defaults.set(try? JSONEncoder().encode(value), forKey: key)
    }

    /// buddylist only returns each friend's latest track: build "Last listened" locally, newest first.
    static func record(_ friends: [Friend]) {
        var history: [String: [Track]] = load("history") ?? [:]
        for f in friends {
            let key = f.user.uri ?? f.user.name
            var list = history[key] ?? []
            if list.first != f.track { list.insert(f.track, at: 0) }
            history[key] = Array(list.prefix(10))
        }
        save(history, "history")
    }
}

// Copied from github.com/notgabry/SpotFriends (46c4f7f). LiveContainer changes are marked "LiveContainer:".
import SwiftUI
import WidgetKit

// MARK: - Data

struct Entry: TimelineEntry {
    var date = Date()
    var friend: Friend?
    var recent: [Track] = []
    var images: [String: Data] = [:]
    var message: String?

    func image(_ t: Track) -> Data? { t.imageUrl.flatMap { images[$0] } }

    static let sample = Entry(friend: Friend(
        timestamp: 0, user: Named(uri: nil, name: "Marisa"),
        track: Track(uri: "spotify:track:sample", name: "Happier Than Ever", imageUrl: nil, artist: Named(uri: nil, name: "Billie Eilish"))))
}

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> Entry { .sample }

    func getSnapshot(in context: Context, completion: @escaping (Entry) -> Void) {
        if context.isPreview { completion(.sample) } else { Task { completion(await load()) } }
    }

    // ponytail: ~15 min refresh is the WidgetKit budget, not real time.
    func getTimeline(in context: Context, completion: @escaping (Timeline<Entry>) -> Void) {
        Task { completion(Timeline(entries: [await load()], policy: .after(.now.addingTimeInterval(15 * 60)))) }
    }

    func load() async -> Entry {
        guard Store.spDc != nil else { return Entry(message: "Apri SpotFriends e accedi") }
        let fresh = try? await Spotify.friends()
        if let fresh {
            Store.save(fresh, "friends")
            Store.record(fresh)
        }
        // Offline or token failure: keep showing the last good list.
        let friends: [Friend] = fresh ?? Store.load("friends") ?? []
        guard let friend = friends.first else {
            return Entry(message: fresh == nil ? "Impossibile caricare gli amici" : "Nessun amico ha ascoltato di recente")
        }
        let history: [String: [Track]] = Store.load("history") ?? [:]
        let recent = Array((history[friend.user.uri ?? friend.user.name] ?? []).filter { $0 != friend.track }.prefix(2))
        var images: [String: Data] = [:]
        for t in [friend.track] + recent {
            if let u = t.imageUrl, images[u] == nil { images[u] = await Spotify.image(u) }
        }
        return Entry(friend: friend, recent: recent, images: images)
    }
}


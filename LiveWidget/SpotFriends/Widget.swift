// Copied from github.com/notgabry/SpotFriends (46c4f7f). LiveContainer changes are marked "LiveContainer:".
import SwiftUI
import WidgetKit

// MARK: - Medium: latest friend track

struct MediumView: View {
    let e: Entry
    var body: some View {
        if let f = e.friend {
            HStack(spacing: 14) {
                Cover(data: e.image(f.track))
                VStack(alignment: .leading, spacing: 2) {
                    SpotifyLogo().frame(width: 18, height: 18)
                    Spacer(minLength: 4)
                    Text(f.track.name).font(.subheadline.bold()).foregroundStyle(.white).lineLimit(1)
                    Text(f.track.artist.name).font(.caption).foregroundStyle(.gray).lineLimit(1)
                    Spacer(minLength: 4)
                    Text(f.user.name).font(.subheadline.bold()).foregroundStyle(.white).lineLimit(1)
                    Listened()
                }
                Spacer(minLength: 0)
            }
            .widgetURL(playURL(f.track))
        } else {
            Message(text: e.message)
        }
    }
}

// MARK: - Large: friend + last listened

struct LargeView: View {
    let e: Entry
    var body: some View {
        if let f = e.friend {
            VStack(alignment: .leading, spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(f.user.name).font(.title3.bold()).foregroundStyle(.white).lineLimit(1)
                    Listened()
                }
                TrackRow(track: f.track, image: e.image(f.track), size: 56, logo: true)
                HStack(spacing: 10) {
                    Link(destination: playURL(f.track)) {
                        Label("Play last song", systemImage: "person.badge.plus")
                            .font(.subheadline.bold())
                            .foregroundStyle(.black)
                            .frame(maxWidth: .infinity, minHeight: 40)
                            .background(spotifyGreen, in: RoundedRectangle(cornerRadius: 10))
                    }
                    // ponytail: visual only; liking a track needs the official OAuth API.
                    Image(systemName: "heart")
                        .font(.body.bold())
                        .foregroundStyle(.white)
                        .frame(width: 44, height: 40)
                        .background(Color.white.opacity(0.15), in: RoundedRectangle(cornerRadius: 10))
                }
                Text("Last listened").font(.headline).foregroundStyle(.white)
                ForEach(Array(e.recent.enumerated()), id: \.offset) { _, t in
                    TrackRow(track: t, image: e.image(t), size: 32)
                }
                Spacer(minLength: 0)
            }
        } else {
            Message(text: e.message)
        }
    }
}

// MARK: - Widgets

struct LatestWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "Latest", provider: Provider()) {
            MediumView(e: $0).containerBackground(cardBackground, for: .widget)
        }
        .configurationDisplayName("Ultimo ascolto")
        .description("L'ultima canzone ascoltata da un amico.")
        .supportedFamilies([.systemMedium])
    }
}

struct FriendWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "Friend", provider: Provider()) {
            LargeView(e: $0).containerBackground(cardBackground, for: .widget)
        }
        .configurationDisplayName("Amico")
        .description("L'amico più recente e i suoi ultimi ascolti.")
        .supportedFamilies([.systemLarge])
    }
}

// LiveContainer: SpotFriendsWidgets bundle removed, LiveWidgetBundle (LCActivityWidget.swift) lists these widgets.

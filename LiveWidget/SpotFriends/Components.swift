// Copied from github.com/notgabry/SpotFriends (46c4f7f). LiveContainer changes are marked "LiveContainer:".
import SwiftUI
import WidgetKit

let spotifyGreen = Color(red: 0.11, green: 0.73, blue: 0.33)
let cardBackground = Color(white: 0.07)

func playURL(_ t: Track) -> URL {
    var c = URLComponents(string: "spotifriends://open")!
    c.queryItems = [.init(name: "uri", value: t.uri)]
    // LiveContainer: widget taps go to LC, whose open-url host launches the guest that owns spotifriends://.
    var lc = URLComponents(string: "livecontainer://open-url")!
    lc.queryItems = [.init(name: "url", value: Data(c.url!.absoluteString.utf8).base64EncodedString())]
    return lc.url!
}

// MARK: - Pieces

struct Cover: View {
    let data: Data?
    var body: some View {
        Color.gray.opacity(0.3)
            .aspectRatio(1, contentMode: .fit)
            .overlay {
                if let data, let img = UIImage(data: data) { Image(uiImage: img).resizable().scaledToFill() }
            }
            .clipShape(RoundedRectangle(cornerRadius: 4))
    }
}

struct SpotifyLogo: View {
    var body: some View {
        Circle().fill(.white).overlay {
            GeometryReader { g in
                let s = g.size.width
                Path { p in
                    for (y, w, bend) in [(0.34, 0.60, 0.10), (0.51, 0.52, 0.08), (0.67, 0.44, 0.06)] {
                        p.move(to: CGPoint(x: s * (0.5 - w / 2), y: s * y))
                        p.addQuadCurve(to: CGPoint(x: s * (0.5 + w / 2), y: s * (y + 0.04)),
                                       control: CGPoint(x: s * 0.5, y: s * (y - bend)))
                    }
                }
                .stroke(.black, style: StrokeStyle(lineWidth: s * 0.09, lineCap: .round))
            }
        }
    }
}

struct Listened: View {
    var body: some View {
        HStack(spacing: 3) {
            Image(systemName: "headphones")
            Text("listened")
        }
        .font(.caption)
        .foregroundStyle(.gray)
    }
}

struct TrackRow: View {
    let track: Track
    let image: Data?
    let size: CGFloat
    var logo = false

    var body: some View {
        Link(destination: playURL(track)) {
            HStack(spacing: 10) {
                Cover(data: image).frame(width: size, height: size)
                VStack(alignment: .leading, spacing: 1) {
                    if logo { SpotifyLogo().frame(width: 12, height: 12) }
                    Text(track.name).font(.caption.bold()).foregroundStyle(.white).lineLimit(1)
                    Text(track.artist.name).font(.caption2).foregroundStyle(.gray).lineLimit(1)
                }
                Spacer(minLength: 0)
                Image(systemName: "play.circle").font(.title2).foregroundStyle(.white)
            }
        }
    }
}

struct Message: View {
    let text: String?
    var body: some View { Text(text ?? "").font(.caption).foregroundStyle(.gray).multilineTextAlignment(.center) }
}


// Copied from github.com/notgabry/SpotFriends (46c4f7f). LiveContainer changes are marked "LiveContainer:".
import CryptoKit
import Foundation

// MARK: - Models (shape of the private buddylist endpoint)

struct Buddylist: Codable { var friends: [Friend] }
struct Friend: Codable { var timestamp: Double; var user: Named; var track: Track }
struct Named: Codable, Equatable { var uri: String?; var name: String }
struct Track: Codable, Equatable {
    var uri: String
    var name: String
    var imageUrl: String?
    var artist: Named
}

// MARK: - TOTP (web-player token needs it)

enum TOTP {
    /// ponytail: Spotify rotates this secret. The current list is fetched from the community mirror at runtime;
    /// this is only the fallback. If tokens fail, update it from the web-player bundle (`let ej=[{secret:`).
    static let fallback = (version: "61", secret: [44, 55, 47, 42, 70, 40, 34, 114, 76, 74, 50, 111, 120, 97, 75, 76, 94, 102, 43, 69, 49, 120, 118, 80, 64, 78])
    static let secretsURL = URL(string: "https://raw.githubusercontent.com/xyloflake/spot-secrets-go/main/secrets/secretDict.json")!

    static func key(_ secret: [Int]) -> Data {
        Data(secret.enumerated().map { String($1 ^ ($0 % 33 + 9)) }.joined().utf8)
    }

    /// RFC 6238: HMAC-SHA1, 30 s step, 6 digits.
    static func code(key: Data, time: TimeInterval) -> String {
        var counter = UInt64(time / 30).bigEndian
        let message = withUnsafeBytes(of: &counter) { Data($0) }
        let mac = Array(HMAC<Insecure.SHA1>.authenticationCode(for: message, using: SymmetricKey(data: key)))
        let o = Int(mac[mac.count - 1] & 0x0f)
        let n = (UInt32(mac[o]) << 24 | UInt32(mac[o + 1]) << 16 | UInt32(mac[o + 2]) << 8 | UInt32(mac[o + 3])) & 0x7fff_ffff
        return String(format: "%06d", n % 1_000_000)
    }
}

// MARK: - Network

enum SpotifyError: Error { case notLoggedIn, http(Int) }

enum Spotify {
    static let userAgent = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36"

    static func get(_ url: URL, headers: [String: String] = [:]) async throws -> Data {
        var req = URLRequest(url: url)
        req.setValue(userAgent, forHTTPHeaderField: "User-Agent")
        req.setValue("application/json", forHTTPHeaderField: "Accept")
        headers.forEach { req.setValue($1, forHTTPHeaderField: $0) }
        let (data, resp) = try await URLSession.shared.data(for: req)
        let status = (resp as? HTTPURLResponse)?.statusCode ?? 0
        guard status == 200 else { throw SpotifyError.http(status) }
        return data
    }

    static func currentSecret() async -> (version: String, secret: [Int]) {
        guard let data = try? await get(TOTP.secretsURL),
              let dict = try? JSONDecoder().decode([String: [Int]].self, from: data),
              let latest = dict.keys.compactMap(Int.init).max(),
              let secret = dict[String(latest)] else { return TOTP.fallback }
        return (String(latest), secret)
    }

    /// Web-player access token from the sp_dc cookie. Cached until ~1 min before expiry (~1 h).
    static func token() async throws -> String {
        guard let spDc = Store.spDc else { throw SpotifyError.notLoggedIn }
        let d = Store.defaults
        if let t = d.string(forKey: "token"), d.double(forKey: "tokenExp") > Date().timeIntervalSince1970 * 1000 + 60_000 {
            return t
        }
        let (version, secret) = await currentSecret()
        let totp = TOTP.code(key: TOTP.key(secret), time: Date().timeIntervalSince1970)
        var url = URLComponents(string: "https://open.spotify.com/api/token")!
        url.queryItems = [
            .init(name: "reason", value: "transport"), .init(name: "productType", value: "web-player"),
            .init(name: "totp", value: totp), .init(name: "totpServer", value: totp), .init(name: "totpVer", value: version),
        ]
        struct Token: Decodable { var accessToken: String; var accessTokenExpirationTimestampMs: Double }
        let data = try await get(url.url!, headers: ["Cookie": "sp_dc=\(spDc)", "Referer": "https://open.spotify.com/"])
        let t = try JSONDecoder().decode(Token.self, from: data)
        d.set(t.accessToken, forKey: "token")
        d.set(t.accessTokenExpirationTimestampMs, forKey: "tokenExp")
        return t.accessToken
    }

    /// Friends sorted newest first.
    static func friends() async throws -> [Friend] {
        let url = URL(string: "https://guc-spclient.spotify.com/presence-view/v1/buddylist")!
        let bearer = try await token()
        let data = try await get(url, headers: ["Authorization": "Bearer \(bearer)"])
        return try JSONDecoder().decode(Buddylist.self, from: data).friends.sorted { $0.timestamp > $1.timestamp }
    }

    static func image(_ urlString: String?) async -> Data? {
        // 300px variant of the 640px cover: widgets have a tight memory budget.
        guard let s = urlString?.replacingOccurrences(of: "ab67616d0000b273", with: "ab67616d00001e02"),
              let url = URL(string: s.replacingOccurrences(of: "http://", with: "https://")) else { return nil }
        return try? await get(url)
    }
}

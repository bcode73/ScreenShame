import Foundation

/// The block screen's words for apps over their limit, and for sites picked in the blocker.
///
/// Popular apps get lines of their own in three stages: the first block of the day, coming
/// back 2 to 10 times, and 11 tries or more (where every other screen counts the tries
/// instead). Every other app gets general lines that get more desperate with each try that
/// day, in tiers up to 50+. For an app without its own lines, the first block of the day
/// uses the picked style about half the time.
///
/// The lines come from content/block_lines.json: built into the app
/// (ShieldLines+BuiltIn.swift, generated) and, when newer, downloaded from the website
/// (`LineUpdates`). Placeholders: `{app}` the app's name (uppercase in titles), `{count}`
/// today's tries. The copy is listed in docs/BLOCK_SCREEN_COPY.md.
enum ShieldLines {

    struct Line: Equatable, Codable {
        let title: String
        let text: String
        let button: String
        /// Used instead of `title` when the filled-in title runs past `maxTitle`.
        let shortTitle: String?

        init(_ title: String, _ text: String, _ button: String, short: String? = nil) {
            self.title = title
            self.text = text
            self.button = button
            self.shortTitle = short
        }

        private enum CodingKeys: String, CodingKey {
            case title, text, button, shortTitle = "short"
        }
    }

    /// What the block screen shows.
    struct Screen: Equatable {
        let title: String
        let subtitle: String
        let button: String
    }

    static let maxTitle = 25

    /// Apps with lines of their own. The raw values are the keys in the lines file.
    enum App: String, CaseIterable {
        case tiktok, instagram, youtube, snapchat, x, reddit, facebook, streaming, games, dating, shopping

        init?(_ kind: AppRoast.Kind?) {
            switch kind {
            case .tiktok: self = .tiktok
            case .instagram: self = .instagram
            case .youtube: self = .youtube
            case .snapchat: self = .snapchat
            case .x: self = .x
            case .reddit: self = .reddit
            case .facebook: self = .facebook
            case .streaming: self = .streaming
            case .games: self = .games
            case .dating: self = .dating
            case .shopping: self = .shopping
            default: return nil
            }
        }
    }

    /// The first block of the day, coming back 2 to 10 times, then 11 tries or more.
    enum Stage: String, CaseIterable {
        case first, back, deep

        init(attempt: Int) {
            switch attempt {
            case ...1: self = .first
            case 2...10: self = .back
            default: self = .deep
            }
        }
    }

    /// The block screen for one app or site.
    /// - Parameters:
    ///   - appName: the name iOS gives the shield; nil or empty reads as "this app".
    ///   - kind: what the app is, from its bundle ID or name. Nil for anything else.
    ///   - attempt: today's try number, starting at 1.
    ///   - salt: varies the pick between apps. Use `salt(for:)` so it stays the same per app.
    ///   - downloaded: newer lines from the website, if any. Defaults to what's saved on the phone.
    static func screen(
        persona: Persona,
        limitMinutes: Int,
        appName: String?,
        kind: AppRoast.Kind?,
        attempt: Int,
        date: Date = .now,
        salt: Int = 0,
        downloaded: LinePack? = LineUpdates.current()
    ) -> Screen {
        let attempt = max(1, attempt)
        let name = displayName(appName)
        let day = Calendar.current.ordinality(of: .day, in: .year, for: date) ?? 1
        // Moves one step per try, so the same line never shows twice in a row.
        let seed = day &* 31 &+ salt &+ attempt

        let line: Line
        if let app = App(kind) {
            let stage = Stage(attempt: attempt)
            line = stage == .deep && attempt % 2 == 0
                ? pick(general(attempt: attempt, downloaded: downloaded), seed: seed)
                : pick(lines(for: app, stage: stage, downloaded: downloaded), seed: seed)
        } else if attempt == 1, seed % 2 == 0 {
            // Unknown app, first block today: the picked style speaks.
            return Screen(
                title: RoastEngine.shieldTitle(persona: persona, date: date, salt: salt, attempt: 1),
                subtitle: RoastEngine.shieldSubtitle(
                    persona: persona, limitMinutes: limitMinutes, appName: name, attempt: 1, date: date, salt: salt
                ),
                button: RoastEngine.shieldButton(attempt: 1)
            )
        } else {
            line = pick(general(attempt: attempt, downloaded: downloaded), seed: seed)
        }
        return fill(line, name: name, count: attempt)
    }

    /// A stable number from 0 to 96 for an app or site name. `hashValue` changes every
    /// time the extension starts, which could swap the line while the screen is showing.
    static func salt(for name: String?) -> Int {
        var hash: UInt32 = 2_166_136_261
        for byte in (name ?? "").utf8 {
            hash = (hash ^ UInt32(byte)) &* 16_777_619
        }
        return Int(hash % 97)
    }

    static func displayName(_ name: String?) -> String {
        let trimmed = (name ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "this app" : trimmed
    }

    static func fill(_ line: Line, name: String, count: Int) -> Screen {
        func apply(_ text: String, upper: Bool) -> String {
            text.replacingOccurrences(of: "{app}", with: upper ? name.uppercased() : name)
                .replacingOccurrences(of: "{count}", with: "\(count)")
        }
        var title = apply(line.title, upper: true)
        if title.count > maxTitle, let short = line.shortTitle {
            title = apply(short, upper: true)
        }
        return Screen(title: title, subtitle: apply(line.text, upper: false), button: apply(line.button, upper: false))
    }

    private static func pick(_ pool: [Line], seed: Int) -> Line {
        pool[((seed % pool.count) + pool.count) % pool.count]
    }

    // MARK: - Pools

    /// General lines for today's try number. Downloaded lines win when they have that tier.
    static func general(attempt: Int, downloaded: LinePack? = nil) -> [Line] {
        let tier = generalTier(attempt: attempt)
        if let pool = downloaded?.general(tier: tier), !pool.isEmpty { return pool }
        return builtInGeneral[tier]
    }

    /// 1, 2, 3, 4 to 5, 6 to 10, 11 to 20, 21 to 30, 31 to 49, 50 and up.
    static func generalTier(attempt: Int) -> Int {
        switch attempt {
        case ...1: 0
        case 2: 1
        case 3: 2
        case 4...5: 3
        case 6...10: 4
        case 11...20: 5
        case 21...30: 6
        case 31...49: 7
        default: 8
        }
    }

    /// A popular app's lines for a stage. Downloaded lines win when they have that pool.
    static func lines(for app: App, stage: Stage, downloaded: LinePack? = nil) -> [Line] {
        if let pool = downloaded?.lines(for: app, stage: stage), !pool.isEmpty { return pool }
        return builtInLines(for: app, stage: stage)
    }
}

import Foundation
#if canImport(CryptoKit)
import CryptoKit
#else
import Crypto
#endif

/// Newer block screen lines from the website, so wording can change without an app update.
///
/// Text only: Apple doesn't allow downloading code. The website serves
/// `{"payload": base64, "signature": base64}`. The payload must be signed with the Ed25519
/// key whose public half is built into the app (`publicKeyBase64`), so a hacked website or
/// domain can't put its own words on anyone's block screen. Every line is checked again
/// here, and anything that fails falls back to the lines built into the app.
///
/// The main app downloads (`refreshIfDue`, app target only) and saves the checked payload in
/// the App Group. The shield extension, which has no network access, reads it from there.
enum LineUpdates {
    static let url = URL(string: "https://doomroast.samsec-studio.com/lines/v1.json")!
    static let maxBytes = 256 * 1024
    static let checkInterval: TimeInterval = 6 * 60 * 60

    private struct Envelope: Decodable {
        let payload: String
        let signature: String
    }

    /// The checked lines from a downloaded file, or nil if the signature or the format is wrong.
    static func verify(_ file: Data, publicKey: String = publicKeyBase64) -> (payload: Data, pack: LinePack)? {
        guard file.count <= maxBytes,
              let envelope = try? JSONDecoder().decode(Envelope.self, from: file),
              let payload = Data(base64Encoded: envelope.payload),
              let signature = Data(base64Encoded: envelope.signature),
              let keyData = Data(base64Encoded: publicKey),
              let key = try? Curve25519.Signing.PublicKey(rawRepresentation: keyData),
              key.isValidSignature(signature, for: payload),
              let pack = LinePack.decode(payload)
        else { return nil }
        return (payload, pack)
    }

    /// Saves a downloaded file's lines when they're signed and newer than what the phone has.
    @discardableResult
    static func accept(_ file: Data, store: UserDefaults = AppGroup.defaults, publicKey: String = publicKeyBase64) -> Bool {
        guard let (payload, pack) = verify(file, publicKey: publicKey) else { return false }
        let saved = store.integer(forKey: SharedKeys.linesRevision)
        guard pack.revision > max(ShieldLines.builtInRevision, saved) else { return false }
        store.set(payload, forKey: SharedKeys.linesPayload)
        store.set(pack.revision, forKey: SharedKeys.linesRevision)
        return true
    }

    /// The saved lines, when they're newer than the ones built into this version of the app.
    static func current(store: UserDefaults = AppGroup.defaults) -> LinePack? {
        guard store.integer(forKey: SharedKeys.linesRevision) > ShieldLines.builtInRevision,
              let payload = store.data(forKey: SharedKeys.linesPayload),
              let pack = LinePack.decode(payload),
              pack.revision > ShieldLines.builtInRevision
        else { return nil }
        return pack
    }
}

/// One set of block screen lines, in the shape of content/block_lines.json's app blocker part.
struct LinePack: Equatable {
    typealias Line = ShieldLines.Line

    static let schema = 1
    private static let maxPerPool = 50

    let revision: Int
    private let generalTiers: [[Line]]
    private let apps: [String: [String: [Line]]]

    /// General lines for a tier (see `ShieldLines.generalTier`), if the file has it.
    func general(tier: Int) -> [Line]? {
        generalTiers.indices.contains(tier) ? generalTiers[tier] : nil
    }

    func lines(for app: ShieldLines.App, stage: ShieldLines.Stage) -> [Line]? {
        apps[app.rawValue]?[stage.rawValue]
    }

    /// Decodes a payload and drops every line that breaks a rule. A pool left empty falls back
    /// to the built-in one. Nil if the payload isn't this format at all.
    static func decode(_ payload: Data) -> LinePack? {
        struct Raw: Decodable {
            let schema: Int
            let revision: Int
            let general: [[Line]]
            let apps: [String: [String: [Line]]]
        }
        guard payload.count <= LineUpdates.maxBytes,
              let raw = try? JSONDecoder().decode(Raw.self, from: payload),
              raw.schema == schema, raw.revision > 0
        else { return nil }
        var apps: [String: [String: [Line]]] = [:]
        for app in ShieldLines.App.allCases {
            for stage in ShieldLines.Stage.allCases {
                if let pool = raw.apps[app.rawValue]?[stage.rawValue] {
                    apps[app.rawValue, default: [:]][stage.rawValue] = clean(pool)
                }
            }
        }
        return LinePack(
            revision: raw.revision,
            generalTiers: raw.general.prefix(ShieldLines.builtInGeneral.count).map(clean),
            apps: apps
        )
    }

    private static func clean(_ pool: [Line]) -> [Line] {
        Array(pool.filter(isValid).prefix(maxPerPool))
    }

    /// A safety net behind tools/lines/lines.py, which checks the lines properly before
    /// they're signed: plain one-line text, only `{app}` and `{count}`, and short enough
    /// to fit the block screen.
    static func isValid(_ line: Line) -> Bool {
        let parts = [line.title, line.text, line.button] + (line.shortTitle.map { [$0] } ?? [])
        for part in parts {
            if part.trimmingCharacters(in: .whitespaces).isEmpty { return false }
            if part.unicodeScalars.contains(where: CharacterSet.controlCharacters.contains) { return false }
            if part.contains("://") { return false }
            let rest = part.replacingOccurrences(of: "{app}", with: "").replacingOccurrences(of: "{count}", with: "")
            if rest.contains("{") || rest.contains("}") { return false }
        }
        let sample = ShieldLines.fill(line, name: "App", count: 99)
        return sample.title.count <= ShieldLines.maxTitle && sample.subtitle.count <= 140 && sample.button.count <= 24
    }
}

import Foundation

extension LineUpdates {
    /// Checks the website for newer block screen lines, at most every 6 hours. The request is a
    /// plain download of one file: no cookies, no cache, nothing about the user. Failures are
    /// silent, and the block screen keeps the lines it already has.
    static func refreshIfDue(now: Date = .now, store: UserDefaults = AppGroup.defaults) async {
        let last = store.double(forKey: SharedKeys.linesCheckedAt)
        let elapsed = now.timeIntervalSince1970 - last
        guard elapsed >= checkInterval || elapsed < 0 else { return }

        let config = URLSessionConfiguration.ephemeral
        config.requestCachePolicy = .reloadIgnoringLocalCacheData
        config.urlCache = nil
        config.httpCookieStorage = nil
        config.httpShouldSetCookies = false
        config.timeoutIntervalForRequest = 15
        let session = URLSession(configuration: config)
        defer { session.finishTasksAndInvalidate() }

        guard let (data, response) = try? await session.data(from: url),
              let http = response as? HTTPURLResponse
        else { return }  // Offline: try again next time the app opens.
        store.set(now.timeIntervalSince1970, forKey: SharedKeys.linesCheckedAt)
        guard http.statusCode == 200, data.count <= maxBytes else { return }
        accept(data, store: store)
    }
}

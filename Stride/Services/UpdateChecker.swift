import Foundation
import UIKit

/// Asks Apple's App Store lookup service whether a newer RunCheck is out.
///
/// The request sends only the app's App Store ID and a country code. No Health
/// data, settings or identifiers leave the device.
@Observable
@MainActor
final class UpdateChecker {
    static let appStoreID = "6838771772"
    static let appStoreURL = URL(string: "itms-apps://apps.apple.com/app/id\(appStoreID)")!
    /// Opens the App Store page with its Write a Review form.
    static let writeReviewURL = URL(string: "https://apps.apple.com/app/id\(appStoreID)?action=write-review")!

    /// The newer version on the App Store, if there is one this device can install.
    private(set) var availableVersion: String?
    /// True when a newer version is out and the user hasn't skipped it.
    var showsPrompt = false

    /// Result of the last check the person started from Settings.
    enum Status: Equatable {
        case idle
        case checking
        case upToDate
        case failed
    }

    private(set) var status: Status = .idle

    let currentVersion: String

    private let defaults: UserDefaults
    private let session: URLSession
    private let checkInterval: TimeInterval = 60 * 60 * 24

    private enum Key {
        static let lastCheck = "updateChecker.lastCheck"
        static let skippedVersion = "updateChecker.skippedVersion"
    }

    init(defaults: UserDefaults = .standard, session: URLSession = .shared) {
        self.defaults = defaults
        self.session = session
        self.currentVersion = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0"
    }

    /// Checks at most once a day unless `force` is true. Failures are silent.
    func check(force: Bool = false) async {
        if !force, let last = defaults.object(forKey: Key.lastCheck) as? Date,
           Date().timeIntervalSince(last) < checkInterval {
            return
        }

        if force { status = .checking }
        guard let release = await fetchRelease() else {
            if force { status = .failed }
            return
        }
        defaults.set(Date(), forKey: Key.lastCheck)

        guard Self.isVersion(release.version, newerThan: currentVersion),
              Self.canInstall(minimumOS: release.minimumOsVersion) else {
            availableVersion = nil
            if force { status = .upToDate }
            return
        }

        availableVersion = release.version
        status = .idle
        if force || defaults.string(forKey: Key.skippedVersion) != release.version {
            showsPrompt = true
        }
    }

    func skipAvailableVersion() {
        if let availableVersion {
            defaults.set(availableVersion, forKey: Key.skippedVersion)
        }
        showsPrompt = false
    }

    func openAppStore() {
        showsPrompt = false
        UIApplication.shared.open(Self.appStoreURL)
    }

    // MARK: - Lookup

    private struct LookupResponse: Decodable {
        let results: [Release]
    }

    struct Release: Decodable {
        let version: String
        let minimumOsVersion: String?
    }

    private func fetchRelease() async -> Release? {
        var components = URLComponents(string: "https://itunes.apple.com/lookup")!
        var items = [URLQueryItem(name: "id", value: Self.appStoreID)]
        if let country = Locale.current.region?.identifier, country.count == 2 {
            items.append(URLQueryItem(name: "country", value: country.lowercased()))
        }
        components.queryItems = items

        var request = URLRequest(url: components.url!, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 15)
        request.httpShouldHandleCookies = false

        do {
            let (data, response) = try await session.data(for: request)
            guard (response as? HTTPURLResponse)?.statusCode == 200 else { return nil }
            return try JSONDecoder().decode(LookupResponse.self, from: data).results.first
        } catch {
            return nil
        }
    }

    // MARK: - Version comparison

    nonisolated static func isVersion(_ candidate: String, newerThan current: String) -> Bool {
        candidate.compare(current, options: .numeric) == .orderedDescending
    }

    nonisolated static func canInstall(minimumOS: String?) -> Bool {
        guard let minimumOS else { return true }
        let parts = minimumOS.split(separator: ".").compactMap { Int($0) }
        let required = OperatingSystemVersion(
            majorVersion: parts.first ?? 0,
            minorVersion: parts.count > 1 ? parts[1] : 0,
            patchVersion: parts.count > 2 ? parts[2] : 0
        )
        return ProcessInfo.processInfo.isOperatingSystemAtLeast(required)
    }
}

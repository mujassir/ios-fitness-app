import StoreKit
import SwiftUI
import UIKit

/// Settings → More from Mujassir: the developer's other apps. Tapping one opens
/// its App Store page inside RunCheck, so it can be downloaded without leaving.
struct MoreAppsView: View {
    struct App: Identifiable {
        /// The App Store Apple ID.
        let id: Int
        let name: String
        let subtitle: LocalizedStringResource
        /// An image in Assets.xcassets.
        let icon: String
    }

    static let apps: [App] = [
        App(id: 6838230184, name: "Cassette", subtitle: "Offline music player", icon: "MoreAppsCassette"),
        App(id: 6838749858, name: "Offload", subtitle: "Move videos to the cloud", icon: "MoreAppsOffload"),
    ]

    var body: some View {
        List(Self.apps) { app in
            Button {
                AppStorePage.show(appID: app.id)
            } label: {
                HStack(spacing: 12) {
                    Image(app.icon)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 48, height: 48)
                        .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                        .overlay {
                            RoundedRectangle(cornerRadius: 11, style: .continuous)
                                .strokeBorder(.quaternary, lineWidth: 0.5)
                        }
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: app.name)
                            .font(.body.weight(.semibold))
                            .foregroundStyle(Color.primary)
                        Text(app.subtitle)
                            .font(.subheadline)
                            .foregroundStyle(Color.secondary)
                    }
                    Spacer()
                    Image(systemName: "arrow.up.forward")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Color(uiColor: .tertiaryLabel))
                        .accessibilityHidden(true)
                }
            }
            .accessibilityHint(Text("Opens in the App Store"))
        }
        .navigationTitle("More from Mujassir")
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// Shows an app's App Store page over the current screen, or opens the
/// App Store if the page can't load.
@MainActor
enum AppStorePage {
    private static let delegate = Delegate()

    static func show(appID: Int) {
        let storeURL = URL(string: "https://apps.apple.com/app/id\(appID)")!
        guard let presenter = topViewController() else {
            UIApplication.shared.open(storeURL)
            return
        }
        // A second tap while a store page is already up does nothing.
        guard !(presenter is SKStoreProductViewController) else { return }
        let store = SKStoreProductViewController()
        store.delegate = delegate
        presenter.present(store, animated: true)
        store.loadProduct(withParameters: [SKStoreProductParameterITunesItemIdentifier: NSNumber(value: appID)]) { loaded, _ in
            guard !loaded else { return }
            Task { @MainActor in
                // If the person already closed the page, leave it closed.
                guard store.presentingViewController != nil, !store.isBeingDismissed else { return }
                store.dismiss(animated: true) { UIApplication.shared.open(storeURL) }
            }
        }
    }

    private static func topViewController() -> UIViewController? {
        let window = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap(\.windows)
            .first { $0.isKeyWindow }
        var top = window?.rootViewController
        while let presented = top?.presentedViewController, !presented.isBeingDismissed {
            top = presented
        }
        return top
    }

    private final class Delegate: NSObject, SKStoreProductViewControllerDelegate {
        func productViewControllerDidFinish(_ viewController: SKStoreProductViewController) {
            viewController.dismiss(animated: true)
        }
    }
}

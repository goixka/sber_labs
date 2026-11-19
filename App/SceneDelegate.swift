import UIKit

final class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?
    private let storage = LocalStorage()

    func scene(
        _ scene: UIScene,
        willConnectTo session: UISceneSession,
        options connectionOptions: UIScene.ConnectionOptions
    ) {
        guard let windowScene = scene as? UIWindowScene else { return }

        let window = UIWindow(windowScene: windowScene)
        self.window = window
        showAuth()
        window.makeKeyAndVisible()
    }

    private func showAuth() {
        window?.rootViewController = AuthViewController(storage: storage) { [weak self] in
            self?.showCatalog()
        }
    }

    private func showCatalog() {
        window?.rootViewController = CatalogViewController(storage: storage) { [weak self] in
            self?.showAuth()
        }
    }
}

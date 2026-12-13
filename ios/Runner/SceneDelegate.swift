import Flutter
import UIKit

class SceneDelegate: FlutterSceneDelegate {
  override func scene(_ scene: UIScene, willConnectTo session: UISceneSession,
                      options connectionOptions: UIScene.ConnectionOptions) {
    super.scene(scene, willConnectTo: session, options: connectionOptions)
    // The approved launch is charcoal in every appearance. Flutter carries
    // this exact frame into Home, then blends into the saved app appearance.
    // Scope the native style to the placeholder; the app still follows its
    // own light/dark/system preference after startup.
    (window?.rootViewController as? FlutterViewController)?
      .splashScreenView?.overrideUserInterfaceStyle = .dark
  }
}

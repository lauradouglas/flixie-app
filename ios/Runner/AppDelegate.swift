import Flutter
import UIKit
import WidgetKit
import AppIntents
import FirebaseMessaging
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate, MessagingDelegate {
  private let badgeChannelName = "flixie/app_badge"
  private let pushTapChannelName = "flixie/push_taps"
  private var widgetRevision = UUID()
  private var widgetChannel: FlutterMethodChannel?
  private var appIconChannel: FlutterMethodChannel?
  private var badgeChannel: FlutterMethodChannel?
  private var pushTapChannel: FlutterMethodChannel?
  private var pendingPushTap: [String: String]?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // Request authorisation for remote notifications; the actual permission
    // prompt is shown by firebase_messaging / flutter_local_notifications.
    if #available(iOS 10.0, *) {
      UNUserNotificationCenter.current().delegate = self
    }

    // Explicitly register for APNs so iOS can issue a device token.
    application.registerForRemoteNotifications()

    // Surface native FCM token updates for diagnostics.
    Messaging.messaging().delegate = self

    let didFinish = super.application(application, didFinishLaunchingWithOptions: launchOptions)

    if badgeChannel == nil,
       let controller = window?.rootViewController as? FlutterViewController {
      registerChannels(with: controller.binaryMessenger)
    }

    if #available(iOS 16.0, *) {
      FlixieAppShortcuts.updateAppShortcutParameters()
    }

    return didFinish
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    engineBridge.applicationRegistrar.register(
      FlixieGlassNavigationFactory(messenger: engineBridge.applicationRegistrar.messenger()),
      withId: "flixie/glass-navigation")
    let glassChannel = FlutterMethodChannel(name: "flixie/glass-availability",
      binaryMessenger: engineBridge.applicationRegistrar.messenger())
    glassChannel.setMethodCallHandler { _, result in
      if #available(iOS 26.0, *) { result(true) } else { result(false) }
    }
    registerChannels(with: engineBridge.applicationRegistrar.messenger())
  }

  private func registerAppIconChannel(with messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "flixie/app_icon", binaryMessenger: messenger)
    appIconChannel = channel
    channel.setMethodCallHandler { call, result in
      let app = UIApplication.shared
      switch call.method {
      case "status":
        result(["supported": app.supportsAlternateIcons,
                "selected": app.alternateIconName == "PipPeeksIn" ? "pipPeeksIn" :
                  app.alternateIconName == "PipHoodie" ? "pipHoodie" :
                  (app.alternateIconName == "PipGlasses" ? "pipGlasses" : "default")])
      case "set":
        guard let name = call.arguments as? String,
              name == "default" || name == "pipGlasses" || name == "pipHoodie" || name == "pipPeeksIn",
              app.supportsAlternateIcons else {
          result(FlutterError(code: "ICON_UNAVAILABLE", message: "App icon unavailable", details: nil))
          return
        }
        let target: String? = name == "default" ? nil :
          (name == "pipPeeksIn" ? "PipPeeksIn" : (name == "pipHoodie" ? "PipHoodie" : "PipGlasses"))
        if app.alternateIconName == target { result(nil); return }
        app.setAlternateIconName(target) { error in
          DispatchQueue.main.async {
            if let error = error {
              result(FlutterError(code: "ICON_FAILED", message: error.localizedDescription, details: nil))
            } else { result(nil) }
          }
        }
      default: result(FlutterMethodNotImplemented)
      }
    }
  }

  private func registerChannels(with messenger: FlutterBinaryMessenger) {
    FlutterMethodChannel(name: "flixie/recap_image", binaryMessenger: messenger)
      .setMethodCallHandler { call, result in
        guard call.method == "copy" else {
          result(FlutterMethodNotImplemented)
          return
        }
        guard let png = call.arguments as? FlutterStandardTypedData else {
          result(FlutterError(code: "IMAGE_REQUIRED", message: "Expected PNG data", details: nil))
          return
        }
        UIPasteboard.general.setData(png.data, forPasteboardType: "public.png")
        result(nil)
      }
    registerAppIconChannel(with: messenger)
    registerWatchlistWidgetChannel(with: messenger)
    registerBadgeChannel(with: messenger)
    registerPushTapChannel(with: messenger)
  }

  private func registerWatchlistWidgetChannel(with messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "flixie/watchlist_widget", binaryMessenger: messenger)
    channel.setMethodCallHandler { [weak self] call, result in
      guard call.method == "sync", let self = self else {
        result(FlutterMethodNotImplemented); return
      }
      let group = "group.com.flixie.flixieApp"
      guard let container = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group),
            let defaults = UserDefaults(suiteName: group) else {
        result(FlutterError(code: "app_group_unavailable", message: "Watchlist widget sharing is unavailable.", details: nil)); return
      }
      let args = call.arguments as? [String: Any] ?? [:]
      let revision = UUID()
      self.widgetRevision = revision
      let directory = container.appendingPathComponent("watchlist", isDirectory: true)
      try? FileManager.default.removeItem(at: directory)
      try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
      var items = Array((args["items"] as? [[String: Any]] ?? []).prefix(4)).map { $0.filter { !($0.value is NSNull) } }
      // Publish the new account immediately; never keep the previous user's posters.
      defaults.set(items, forKey: "watchlistItems")
      defaults.set(args["account"] as? String != nil, forKey: "watchlistSignedIn")
      WidgetCenter.shared.reloadTimelines(ofKind: "FlixieWatchlistWidget")
      result(nil)
      Task { @MainActor in
        for index in items.indices {
          guard self.widgetRevision == revision else { return }
          guard let path = items[index]["poster"] as? String, path.hasPrefix("/"),
                let url = URL(string: "https://image.tmdb.org/t/p/w185" + path) else { continue }
          var request = URLRequest(url: url)
          request.timeoutInterval = 12
          guard let (data, response) = try? await URLSession.shared.data(for: request),
                self.widgetRevision == revision,
                (response as? HTTPURLResponse)?.statusCode == 200,
                data.count < 2_000_000, UIImage(data: data) != nil else { continue }
          let name = "poster-\(index).jpg"
          if (try? data.write(to: directory.appendingPathComponent(name), options: .atomic)) != nil {
            items[index]["file"] = name
          }
        }
        guard self.widgetRevision == revision else { return }
        defaults.set(items, forKey: "watchlistItems")
        WidgetCenter.shared.reloadTimelines(ofKind: "FlixieWatchlistWidget")
      }
    }
    widgetChannel = channel
  }

  private func registerBadgeChannel(with messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(
      name: badgeChannelName,
      binaryMessenger: messenger
    )
    channel.setMethodCallHandler { [weak self] call, result in
      self?.handleBadgeMethodCall(call, result: result)
    }
    badgeChannel = channel
  }

  private func registerPushTapChannel(with messenger: FlutterBinaryMessenger) {
    guard pushTapChannel == nil else { return }
    let channel = FlutterMethodChannel(name: pushTapChannelName, binaryMessenger: messenger)
    channel.setMethodCallHandler { [weak self] call, result in
      guard call.method == "getInitialPushTap" else {
        result(FlutterMethodNotImplemented)
        return
      }
      let payload = self?.pendingPushTap
      self?.pendingPushTap = nil
      result(payload)
    }
    pushTapChannel = channel
  }

  override func userNotificationCenter(
    _ center: UNUserNotificationCenter,
    didReceive response: UNNotificationResponse,
    withCompletionHandler completionHandler: @escaping () -> Void
  ) {
    let payload = response.notification.request.content.userInfo.reduce(into: [String: String]()) {
      result, entry in
      guard let key = entry.key as? String, key != "aps" else { return }
      result[key] = String(describing: entry.value)
    }
    print("[FCM][iOS] Native notification tap payload: \(payload)")
    if let channel = pushTapChannel {
      channel.invokeMethod("notificationTapped", arguments: payload)
    } else {
      pendingPushTap = payload
    }
    super.userNotificationCenter(
      center,
      didReceive: response,
      withCompletionHandler: completionHandler
    )
  }

  // Forward APNs device tokens to Firebase Messaging so FCM can work on iOS.
  override func application(
    _ application: UIApplication,
    didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data
  ) {
    Messaging.messaging().apnsToken = deviceToken
    print("[FCM][iOS] APNs device token received (\(deviceToken.count) bytes)")
    super.application(application, didRegisterForRemoteNotificationsWithDeviceToken: deviceToken)
  }

  override func application(
    _ application: UIApplication,
    didFailToRegisterForRemoteNotificationsWithError error: Error
  ) {
    print("[FCM][iOS] Failed to register for remote notifications: \(error.localizedDescription)")
    super.application(application, didFailToRegisterForRemoteNotificationsWithError: error)
  }

  func messaging(_ messaging: Messaging, didReceiveRegistrationToken fcmToken: String?) {
    print("[FCM][iOS] Native Messaging delegate token update: \(fcmToken ?? "<null>")")
  }

  private func handleBadgeMethodCall(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "setCount":
      let args = call.arguments as? [String: Any]
      let count = args?["count"] as? Int ?? 0
      DispatchQueue.main.async {
        UIApplication.shared.applicationIconBadgeNumber = max(0, count)
        result(nil)
      }
    case "clear":
      DispatchQueue.main.async {
        UIApplication.shared.applicationIconBadgeNumber = 0
        result(nil)
      }
    default:
      result(FlutterMethodNotImplemented)
    }
  }

}

// Keep App Intents in Runner's existing compiled source so Xcode extracts their
// metadata for Shortcuts. The Action Button assignment remains the user's choice.
@available(iOS 16.0, *)
struct SearchFlixieIntent: AppIntent {
  static var title: LocalizedStringResource = "Search Flixie"
  static var description = IntentDescription("Open Discover with search ready to type.")
  static var openAppWhenRun: Bool = true

  @MainActor
  func perform() async throws -> some IntentResult {
    try await openFlixieDestination("flixie:///search?focus=1")
    return .result()
  }
}

@available(iOS 16.0, *)
struct OpenFlixieSocialIntent: AppIntent {
  static var title: LocalizedStringResource = "Open Flixie Social"
  static var description = IntentDescription("Open the Social page in Flixie.")
  static var openAppWhenRun: Bool = true

  @MainActor
  func perform() async throws -> some IntentResult {
    try await openFlixieDestination("flixie:///social")
    return .result()
  }
}

@available(iOS 16.0, *)
struct OpenFlixieWatchlistIntent: AppIntent {
  static var title: LocalizedStringResource = "Open Flixie Watchlist"
  static var description = IntentDescription("Open your saved films and shows in Flixie.")
  static var openAppWhenRun: Bool = true

  @MainActor
  func perform() async throws -> some IntentResult {
    try await openFlixieDestination("flixie:///watchlist")
    return .result()
  }
}

@available(iOS 16.0, *)
struct FlixieAppShortcuts: AppShortcutsProvider {
  static var appShortcuts: [AppShortcut] {
    AppShortcut(
      intent: SearchFlixieIntent(),
      phrases: ["Search in \(.applicationName)"],
      shortTitle: "Search Flixie",
      systemImageName: "magnifyingglass"
    )
    AppShortcut(
      intent: OpenFlixieWatchlistIntent(),
      phrases: ["Open my watchlist in \(.applicationName)"],
      shortTitle: "Open Watchlist",
      systemImageName: "bookmark"
    )
    AppShortcut(
      intent: OpenFlixieSocialIntent(),
      phrases: ["Open Social in \(.applicationName)"],
      shortTitle: "Open Flixie Social",
      systemImageName: "person.2"
    )
  }
}

// UIApplication supports our registered custom scheme. OpenURLIntent requires
// a universal link, so it cannot be used for these existing internal URLs.
@available(iOS 16.0, *)
@MainActor
private func openFlixieDestination(_ value: String) async throws {
  guard let url = URL(string: value), await UIApplication.shared.open(url) else {
    throw NSError(domain: "com.flixie.shortcuts", code: 1,
                  userInfo: [NSLocalizedDescriptionKey: "Flixie could not open this page. Please open the app and try again."])
  }
}


/// Native glass surface; routing remains owned by Flutter's navigation shell.
private final class FlixieGlassNavigationFactory: NSObject, FlutterPlatformViewFactory {
  let messenger: FlutterBinaryMessenger
  init(messenger: FlutterBinaryMessenger) { self.messenger = messenger }
  func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol { FlutterStandardMessageCodec.sharedInstance() }
  func create(withFrame frame: CGRect, viewIdentifier viewId: Int64, arguments args: Any?) -> FlutterPlatformView {
    FlixieGlassNavigation(frame: frame, id: viewId, args: args, messenger: messenger)
  }
}

/// Match the radius to the live height, including the compact scroll state.
private final class FlixieGlassNavigationSurface: UIVisualEffectView {
  override func layoutSubviews() {
    super.layoutSubviews()
    layer.cornerRadius = bounds.height / 2
    layer.cornerCurve = .continuous
  }
}

private final class FlixieGlassNavigation: NSObject, FlutterPlatformView {
  private let root = UIView()
  private let stack = UIStackView()
  private var surface: FlixieGlassNavigationSurface!
  private let channel: FlutterMethodChannel
  private var buttons: [UIButton] = []
  private var verticalInsets: [NSLayoutConstraint] = []
  private var selected = 0
  init(frame: CGRect, id: Int64, args: Any?, messenger: FlutterBinaryMessenger) {
    channel = FlutterMethodChannel(name: "flixie/glass-navigation/\(id)", binaryMessenger: messenger)
    super.init()
    root.frame = frame
    let effect: UIVisualEffect
    if #available(iOS 26.0, *) {
      let glass = UIGlassEffect(style: .regular)
      glass.isInteractive = true
      effect = glass
    } else { effect = UIBlurEffect(style: .systemMaterialDark) }
    let surface = FlixieGlassNavigationSurface(effect: effect)
    self.surface = surface
    surface.translatesAutoresizingMaskIntoConstraints = false
    surface.clipsToBounds = true
    root.addSubview(surface)
    stack.axis = .horizontal
    stack.distribution = .fillEqually
    stack.spacing = 2
    stack.translatesAutoresizingMaskIntoConstraints = false
    surface.contentView.addSubview(stack)
    verticalInsets = [
      stack.topAnchor.constraint(equalTo: surface.contentView.topAnchor, constant: 5),
      stack.bottomAnchor.constraint(equalTo: surface.contentView.bottomAnchor, constant: -5)
    ]
    NSLayoutConstraint.activate([
      surface.leadingAnchor.constraint(equalTo: root.leadingAnchor),
      surface.trailingAnchor.constraint(equalTo: root.trailingAnchor),
      surface.topAnchor.constraint(equalTo: root.topAnchor),
      surface.bottomAnchor.constraint(equalTo: root.bottomAnchor),
      stack.leadingAnchor.constraint(equalTo: surface.contentView.leadingAnchor, constant: 5),
      stack.trailingAnchor.constraint(equalTo: surface.contentView.trailingAnchor, constant: -5)
    ] + verticalInsets)
    update(args as? [String: Any] ?? [:])
    channel.setMethodCallHandler { [weak self] call, result in
      if call.method == "update" { self?.update(call.arguments as? [String: Any] ?? [:]) }
      result(nil)
    }
  }
  func view() -> UIView { root }
  private func color(_ value: Any?, fallback: UIColor) -> UIColor {
    guard let number = value as? NSNumber else { return fallback }
    let argb = number.uint32Value
    return UIColor(red: CGFloat((argb >> 16) & 0xff) / 255,
                   green: CGFloat((argb >> 8) & 0xff) / 255,
                   blue: CGFloat(argb & 0xff) / 255,
                   alpha: CGFloat((argb >> 24) & 0xff) / 255)
  }
  private func update(_ args: [String: Any]) {
    selected = args["selected"] as? Int ?? 0
    let guest = args["guest"] as? Bool ?? false
    let unread = args["unread"] as? Int ?? 0
    let compact = args["compact"] as? Bool ?? false
    let dark = args["dark"] as? Bool ?? true
    root.overrideUserInterfaceStyle = dark ? .dark : .light
    if #available(iOS 26.0, *) {
      // The regular glass effect follows the explicit app appearance above.
    } else {
      surface.effect = UIBlurEffect(style: dark ? .systemMaterialDark : .systemMaterialLight)
    }
    surface.contentView.backgroundColor = dark
      ? UIColor(red: 0.098039, green: 0.101961, blue: 0.152941, alpha: 0.52)
      : UIColor(red: 0.976471, green: 0.964706, blue: 1.0, alpha: 0.90)
    let foreground = UIColor(red: 0.215686, green: 0.176471, blue: 0.274510, alpha: 1.0)
    let selectedBackground = color(args["selectedBackground"], fallback: dark
      ? UIColor(red: 41/255, green: 43/255, blue: 62/255, alpha: 1)
      : UIColor(red: 238/255, green: 231/255, blue: 246/255, alpha: 1))
    let selectedForeground = color(args["selectedForeground"], fallback: dark
      ? UIColor(red: 245/255, green: 247/255, blue: 250/255, alpha: 1)
      : UIColor(red: 38/255, green: 23/255, blue: 53/255, alpha: 1))
    verticalInsets[0].constant = compact ? 1 : 5
    verticalInsets[1].constant = compact ? -1 : -5
    let labels = guest ? ["Home", "Search", "You"] : ["Home", "Search", "Watchlist", "Social", "Profile"]
    let symbols = guest ? ["house", "magnifyingglass", "person"] : ["house", "magnifyingglass", "bookmark", "person.2", "person"]
    buttons.forEach { stack.removeArrangedSubview($0); $0.removeFromSuperview() }
    buttons = []
    for (index, label) in labels.enumerated() {
      let button = UIButton(type: .system)
      var config = UIButton.Configuration.plain()
      config.image = UIImage(systemName: symbols[index], withConfiguration: UIImage.SymbolConfiguration(pointSize: compact ? 20 : 22, weight: .medium))
      config.preferredSymbolConfigurationForImage = UIImage.SymbolConfiguration(pointSize: compact ? 20 : 22, weight: .medium)
      config.imagePlacement = .top
      config.imagePadding = compact ? 0 : 3
      config.contentInsets = .zero
      config.title = compact ? nil : label
      let titleWeight: UIFont.Weight = index == selected ? .semibold : .medium
      config.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { attributes in
        var attributes = attributes
        attributes.font = UIFont.systemFont(ofSize: 11, weight: titleWeight)
        return attributes
      }
      config.baseForegroundColor = index == selected
        ? selectedForeground : (dark ? .white : foreground)
      config.background.backgroundColor = index == selected
        ? selectedBackground
        : .clear
      config.background.cornerRadius = compact ? 22 : 24
      button.configuration = config
      button.accessibilityLabel = label == "Social" && unread > 0 ? "Social, \(unread) unread messages" : label
      button.accessibilityTraits = index == selected ? [.button, .selected] : [.button]
      button.addAction(UIAction { [weak self] _ in self?.channel.invokeMethod("select", arguments: index) }, for: .touchUpInside)
      stack.addArrangedSubview(button)
      buttons.append(button)
      if label == "Social" && unread > 0 {
        let dot = UIView()
        dot.backgroundColor = UIColor(red: 1, green: 173/255, blue: 102/255, alpha: 1)
        dot.layer.cornerRadius = 3
        dot.isUserInteractionEnabled = false
        dot.isAccessibilityElement = false
        dot.translatesAutoresizingMaskIntoConstraints = false
        button.addSubview(dot)
        NSLayoutConstraint.activate([
          dot.widthAnchor.constraint(equalToConstant: 6),
          dot.heightAnchor.constraint(equalToConstant: 6),
          dot.centerXAnchor.constraint(equalTo: button.centerXAnchor, constant: 11),
          dot.topAnchor.constraint(equalTo: button.centerYAnchor, constant: -12)
        ])
      }
    }
  }
  deinit { channel.setMethodCallHandler(nil) }
}

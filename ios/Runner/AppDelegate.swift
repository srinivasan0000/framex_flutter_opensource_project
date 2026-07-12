import Flutter
import UIKit

/// Wrapper around the private LSApplicationWorkspace / LSApplicationProxy API.
/// Uses dlopen + runtime reflection to stay decoupled from private headers.
///
/// ⚠️ Private API — App Store will reject. Use for TestFlight / enterprise / sideload.
private final class PrivateAppEnumerator {

  /// Loads MobileCoreServices and returns installed-app proxies via
  /// `[LSApplicationWorkspace defaultWorkspace] allInstalledApplications]`.
  /// Returns nil if the private framework is unavailable.
  static func enumerate() -> [AnyObject]? {
    guard let handle = dlopen(
      "/System/Library/PrivateFrameworks/MobileCoreServices.framework/MobileCoreServices",
      RTLD_NOW
    ) else {
      return nil
    }
    defer { dlclose(handle) }

    guard
      let workspaceClass = NSClassFromString("LSApplicationWorkspace") as? NSObject.Type,
      let workspace = workspaceClass
        .perform(NSSelectorFromString("defaultWorkspace"))?
        .takeUnretainedValue() as? NSObject,
      let apps = workspace
        .perform(NSSelectorFromString("allInstalledApplications"))?
        .takeUnretainedValue() as? [AnyObject]
    else {
      return nil
    }
    return apps
  }

  /// Resolves the workspace singleton.
  static func workspace() -> NSObject? {
    guard let cls = NSClassFromString("LSApplicationWorkspace") as? NSObject.Type else { return nil }
    return cls
      .perform(NSSelectorFromString("defaultWorkspace"))?
      .takeUnretainedValue() as? NSObject
  }

  /// Calls a no-argument selector on an LSApplicationProxy and returns the string result.
  private static func callSelector(_ selector: String, on proxy: AnyObject) -> String? {
    (proxy as? NSObject)?
      .perform(NSSelectorFromString(selector))?
      .takeUnretainedValue() as? String
  }

  static func bundleIdentifier(_ proxy: AnyObject) -> String? {
    callSelector("bundleIdentifier", on: proxy)
  }

  static func localizedName(_ proxy: AnyObject) -> String? {
    if let name = (proxy as? NSObject)?.perform(
      NSSelectorFromString("localizedNameForContext:"),
      with: nil as NSString?
    )?.takeUnretainedValue() as? String, !name.isEmpty {
      return name
    }
    return callSelector("localizedName", on: proxy)
  }

  static func shortVersionString(_ proxy: AnyObject) -> String? {
    callSelector("shortVersionString", on: proxy)
  }

  static func applicationType(_ proxy: AnyObject) -> String? {
    callSelector("applicationType", on: proxy)
  }

  static func bundleURL(_ proxy: AnyObject) -> URL? {
    (proxy as? NSObject)?.value(forKey: "bundleURL") as? URL
  }

  static func vendorName(_ proxy: AnyObject) -> String? {
    callSelector("vendorName", on: proxy)
  }

  static func teamID(_ proxy: AnyObject) -> String? {
    callSelector("teamID", on: proxy)
  }
}

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private let channelName = "framex/apps"
  private let prefsThemeKey = "framex_theme_mode"

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    let channel = FlutterMethodChannel(
      name: channelName,
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    channel.setMethodCallHandler { [weak self] call, result in
      self?.handle(call, result)
    }
  }

  private func handle(_ call: FlutterMethodCall, _ result: @escaping FlutterResult) {
    switch call.method {
    case "getInstalledApps":
      let includeSystem = (call.arguments as? [String: Any])?["includeSystem"] as? Bool ?? false
      result(getInstalledApps(includeSystem: includeSystem))

    case "scanEvidence":
      let packageName = (call.arguments as? [String: Any])?["packageName"] as? String ?? ""
      result(scanEvidence(packageName: packageName))

    case "getAppIcon":
      result(nil)

    case "getThemeMode":
      result(UserDefaults.standard.string(forKey: prefsThemeKey) ?? "dark")

    case "setThemeMode":
      let args = call.arguments as? [String: Any]
      let mode = args?["themeMode"] as? String ?? "dark"
      UserDefaults.standard.set(mode, forKey: prefsThemeKey)
      result(true)

    case "launchUrl":
      let args = call.arguments as? [String: Any]
      guard let urlString = args?["url"] as? String, let url = URL(string: urlString) else {
        result(FlutterError(code: "INVALID_URL", message: "url is required", details: nil))
        return
      }
      UIApplication.shared.open(url, options: [:], completionHandler: nil)
      result(true)

    case "shareText":
      let args = call.arguments as? [String: Any]
      guard let text = args?["text"] as? String else {
        result(FlutterError(code: "INVALID_TEXT", message: "text is required", details: nil))
        return
      }
      self.presentShare(text: text)
      result(true)

    case "launchApp":
      let args = call.arguments as? [String: Any]
      guard let bundleID = args?["packageName"] as? String else {
        result(false)
        return
      }
      result(launchApp(bundleID: bundleID))

    case "openPlayStore":
      let args = call.arguments as? [String: Any]
      let bundleID = args?["packageName"] as? String ?? ""
      openAppStore(bundleID: bundleID)
      result(true)

    default:
      result(nil)
    }
  }

  // MARK: - App Enumeration

  private func getInstalledApps(includeSystem: Bool) -> [[String: Any?]] {
    guard let proxies = PrivateAppEnumerator.enumerate() else { return [] }

    var results: [[String: Any?]] = []

    for proxy in proxies {
      guard let bundleID = PrivateAppEnumerator.bundleIdentifier(proxy), !bundleID.isEmpty
      else { continue }

      let type = PrivateAppEnumerator.applicationType(proxy) ?? ""
      let isSystem = (type == "System") || bundleID.hasPrefix("com.apple.")

      if !includeSystem && isSystem { continue }

      let name = PrivateAppEnumerator.localizedName(proxy) ?? bundleID
      let version = PrivateAppEnumerator.shortVersionString(proxy) ?? ""

      results.append([
        "packageName": bundleID,
        "appName": name,
        "versionName": version,
        "versionCode": 0,
        "isSystemApp": isSystem,
        "apkPath": "",
        "apkSizeBytes": 0,
        "firstInstallTime": 0,
        "lastUpdateTime": 0,
        "minSdk": nil,
        "targetSdk": nil,
        "hasSplits": false,
      ])
    }

    return results
  }

  // MARK: - Framework Detection

  private func scanEvidence(packageName: String) -> [String: Any?]? {
    guard let proxies = PrivateAppEnumerator.enumerate() else { return nil }

    for proxy in proxies {
      guard let bid = PrivateAppEnumerator.bundleIdentifier(proxy), bid == packageName
      else { continue }

      let bundleURL = PrivateAppEnumerator.bundleURL(proxy)
      let framework = detectFrameworkInBundle(url: bundleURL)
      let hasFramework = !framework.isEmpty

      return [
        "libCandidates": [] as [String],
        "matchedLibs": [] as [String],
        "matchedMarkers": [] as [String],
        "matchedComponents": [] as [String],
        "matchedDexPrefixes": [] as [String],
        "error": hasFramework ? nil : "unknown_framework",
        "frameworkHint": hasFramework ? framework : nil,
      ]
    }

    return nil
  }

  private func detectFrameworkInBundle(url: URL?) -> String {
    guard let url = url else { return "" }
    let fm = FileManager.default

    let markers: [(framework: String, paths: [String])] = [
      ("Flutter", ["Frameworks/Flutter.framework", "Frameworks/App.framework"]),
      ("React Native", ["Frameworks/React.framework", "Frameworks/hermes.framework"]),
      ("Unity", ["Frameworks/UnityFramework.framework"]),
    ]

    for (framework, paths) in markers {
      for subpath in paths {
        if fm.fileExists(atPath: url.appendingPathComponent(subpath).path) {
          return framework
        }
      }
    }

    return ""
  }

  // MARK: - App Launch & Store

  private func launchApp(bundleID: String) -> Bool {
    guard let workspace = PrivateAppEnumerator.workspace() else { return false }
    _ = workspace.perform(
      NSSelectorFromString("openApplicationWithBundleID:"),
      with: bundleID
    )
    return true
  }

  private func openAppStore(bundleID: String) {
    let encoded = bundleID.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? bundleID
    if let url = URL(string: "itms-apps://itunes.apple.com/search?term=\(encoded)") {
      UIApplication.shared.open(url, options: [:], completionHandler: nil)
    }
  }

  // MARK: - Helpers

  private func presentShare(text: String) {
    guard let root = rootViewController() else { return }
    let activity = UIActivityViewController(activityItems: [text], applicationActivities: nil)
    if let popover = activity.popoverPresentationController {
      popover.sourceView = root.view
      popover.sourceRect = CGRect(x: root.view.bounds.midX, y: root.view.bounds.midY, width: 0, height: 0)
      popover.permittedArrowDirections = []
    }
    root.present(activity, animated: true, completion: nil)
  }

  private func rootViewController() -> UIViewController? {
    let scenes = UIApplication.shared.connectedScenes
    for scene in scenes {
      guard let windowScene = scene as? UIWindowScene else { continue }
      for window in windowScene.windows where window.isKeyWindow {
        return window.rootViewController
      }
    }
    return nil
  }
}

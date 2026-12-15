import Flutter
import GoogleMaps
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // Google Maps key for iOS: MAPS_API_KEY in ios/Flutter/Keys.xcconfig (not in
    // git, see Keys.xcconfig.example); Info.plist passes it on as GMSApiKey.
    let key = mapsApiKey()
    if !key.isEmpty {
      GMSServices.provideAPIKey(key)
    }
    GeneratedPluginRegistrant.register(with: self)

    // The same key for the route on the Dart side (no --dart-define needed).
    if let controller = window?.rootViewController as? FlutterViewController {
      FlutterMethodChannel(name: "massar/app_config", binaryMessenger: controller.binaryMessenger)
        .setMethodCallHandler { [weak self] call, result in
          guard call.method == "mapsConfig" else {
            result(FlutterMethodNotImplemented)
            return
          }
          result([
            "apiKey": self?.mapsApiKey() ?? "",
            "iosBundleId": Bundle.main.bundleIdentifier ?? "",
          ])
        }
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  private func mapsApiKey() -> String {
    guard let key = Bundle.main.object(forInfoDictionaryKey: "GMSApiKey") as? String,
          !key.isEmpty, !key.hasPrefix("$(") else { return "" }
    return key
  }
}

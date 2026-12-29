import Flutter
import GoogleMaps
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    if let key = dartDefine("GOOGLE_MAPS_IOS_KEY"), !key.isEmpty {
      GMSServices.provideAPIKey(key)
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
  }

  /// The value given to Flutter with --dart-define-from-file. Info.plist holds them all, each one
  /// as NAME=value in Base64.
  private func dartDefine(_ name: String) -> String? {
    let defines = Bundle.main.object(forInfoDictionaryKey: "DartDefines") as? String ?? ""
    return defines.split(separator: ",")
      .compactMap { Data(base64Encoded: String($0)) }
      .compactMap { String(data: $0, encoding: .utf8) }
      .first { $0.hasPrefix("\(name)=") }
      .map { String($0.dropFirst(name.count + 1)) }
  }
}

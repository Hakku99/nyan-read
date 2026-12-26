import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate {
  // "Open with Nyan Read": iOS copies the document into Documents/Inbox; the
  // copy waits here until Dart is ready to take it.
  private var pendingOpenUrl: URL?
  private var systemChannel: FlutterMethodChannel?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)
    if let registrar = self.registrar(forPlugin: "NyanSystemChannel") {
      let channel = FlutterMethodChannel(
        name: "com.example.nyan_read/system", binaryMessenger: registrar.messenger())
      channel.setMethodCallHandler { [weak self] call, result in
        switch call.method {
        case "setKeepScreenOn":
          let args = call.arguments as? [String: Any]
          UIApplication.shared.isIdleTimerDisabled = args?["on"] as? Bool ?? false
          result(nil)
        case "takeOpenedDocument":
          let url = self?.pendingOpenUrl
          self?.pendingOpenUrl = nil
          result(url.map { ["path": $0.path, "name": $0.lastPathComponent] })
        default:
          result(FlutterMethodNotImplemented)
        }
      }
      systemChannel = channel
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  override func application(
    _ app: UIApplication, open url: URL,
    options: [UIApplication.OpenURLOptionsKey: Any] = [:]
  ) -> Bool {
    guard url.isFileURL else { return super.application(app, open: url, options: options) }
    pendingOpenUrl = url
    systemChannel?.invokeMethod("documentOpened", arguments: nil)
    return true
  }
}

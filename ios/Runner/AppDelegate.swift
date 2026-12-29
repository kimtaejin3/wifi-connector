import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    // Register only the factory. Opening History starts the eligibility checks.
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "HistoryBanner") {
      registrar.register(HistoryBannerFactory(registrar), withId: "wifi_lens/history_banner")
    }
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "WifiConnectorPlugin") {
      WifiConnectorPlugin.register(with: registrar)
    }
  }
}

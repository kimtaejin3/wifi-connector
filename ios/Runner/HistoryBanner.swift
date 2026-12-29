import AppTrackingTransparency
import Flutter
import GoogleMobileAds
import UIKit
import UserMessagingPlatform

final class HistoryBannerFactory: NSObject, FlutterPlatformViewFactory {
  private let registrar: FlutterPluginRegistrar

  init(_ registrar: FlutterPluginRegistrar) {
    self.registrar = registrar
  }

  func create(withFrame frame: CGRect, viewIdentifier viewId: Int64, arguments args: Any?) -> FlutterPlatformView {
    HistoryBanner(id: viewId, registrar: registrar)
  }
}

// One platform view per visible History tab. No scanner data crosses this channel.
private final class HistoryBanner: NSObject, FlutterPlatformView, BannerViewDelegate {
  private let container = UIView()
  private weak var controller: UIViewController?
  private let channel: FlutterMethodChannel
  private var banner: BannerView?
  private var active = false
  private var regionCheck: URLSessionDataTask?

  init(id: Int64, registrar: FlutterPluginRegistrar) {
    controller = registrar.viewController
    channel = FlutterMethodChannel(
      name: "wifi_lens/history_banner/\(id)", binaryMessenger: registrar.messenger())
    super.init()
    channel.setMethodCallHandler { [weak self] call, result in
      switch call.method {
      case "load":
        self?.load()
      case "dispose":
        self?.stop()
      default:
        result(FlutterMethodNotImplemented)
        return
      }
      result(nil)
    }
  }

  func view() -> UIView { container }

  deinit {
    regionCheck?.cancel()
    channel.setMethodCallHandler(nil)
  }

  private func stop() {
    active = false
    regionCheck?.cancel()
    banner?.delegate = nil
    banner?.removeFromSuperview()
    banner = nil
  }

  private func load() {
    guard !active, controller != nil, ATTrackingManager.trackingAuthorizationStatus != .authorized else { return }
    active = true
    // UMP .notRequired alone does not establish geography (e.g. unpublished message).
    let url = URL(string: "https://wifi-lens.vercel.app/api/ad-region")!
    let config = URLSessionConfiguration.ephemeral
    config.httpCookieStorage = nil
    config.urlCache = nil
    config.timeoutIntervalForResource = 6
    let session = URLSession(configuration: config)
    regionCheck = session.dataTask(with: url) { [weak self] _, response, error in
      guard error == nil, let http = response as? HTTPURLResponse, http.url == url,
            http.statusCode == 204, http.value(forHTTPHeaderField: "X-Ad-Region") == "allowed" else { return }
      DispatchQueue.main.async { self?.checkConsent() }
    }
    regionCheck?.resume()
    session.finishTasksAndInvalidate()
  }

  private func checkConsent() {
    guard active else { return }
    let info = ConsentInformation.shared
    info.requestConsentInfoUpdate(with: RequestParameters()) { [weak self] error in
      guard error == nil, self?.active == true,
            info.consentStatus == .notRequired,
            info.privacyOptionsRequirementStatus == .notRequired,
            info.canRequestAds else { return }
      // No consent, privacy options or ATT form is ever presented.
      Task { @MainActor [weak self] in
        guard self?.active == true else { return }
        await Self.startAds.value
        self?.requestBanner()
      }
    }
  }

  // Swift static properties are lazy. Only eligible History views reach this task.
  private static let startAds = Task { @MainActor in
    let ads = MobileAds.shared
    ads.disableMediationInitialization()
    ads.disableSDKCrashReporting()
    let config = ads.requestConfiguration
    config.setPublisherFirstPartyIDEnabled(false)
    config.coarseLocationCollectionEnabled = false
    config.publisherPrivacyPersonalizationState = .disabled
    _ = await ads.start()
  }

  @MainActor private func requestBanner() {
    guard active, let controller, banner == nil,
          UIApplication.shared.applicationState == .active,
          let unit = Bundle.main.object(forInfoDictionaryKey: "HistoryBannerUnitID") as? String else { return }
    let ad = BannerView(adSize: AdSizeBanner)
    banner = ad
    ad.adUnitID = unit
    ad.rootViewController = controller
    ad.delegate = self
    let extras = Extras()
    extras.additionalParameters = ["npa": "1"]
    let request = Request()
    request.register(extras)
    ad.load(request)
  }

  func bannerViewDidReceiveAd(_ bannerView: BannerView) {
    guard active, banner === bannerView else { return }
    container.addSubview(bannerView)
    channel.invokeMethod("loaded", arguments: nil)
  }

  func bannerView(_ bannerView: BannerView, didFailToReceiveAdWithError error: Error) {
    guard active, banner === bannerView else { return }
    stop()
    channel.invokeMethod("failed", arguments: nil)
  }
}

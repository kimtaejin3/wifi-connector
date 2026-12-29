import AppTrackingTransparency
import Flutter
import GoogleMobileAds
import StoreKit
import UIKit
import UserMessagingPlatform

// Flutter creates platform views synchronously on the main thread.
@MainActor
final class HistoryBannerFactory: NSObject, @preconcurrency FlutterPlatformViewFactory {
  private let registrar: FlutterPluginRegistrar

  init(_ registrar: FlutterPluginRegistrar) {
    self.registrar = registrar
  }

  func create(withFrame frame: CGRect, viewIdentifier viewId: Int64, arguments args: Any?) -> FlutterPlatformView {
    HistoryBanner(id: viewId, registrar: registrar)
  }
}

// One platform view per visible History tab. No scanner data crosses this channel.
@MainActor
private final class HistoryBanner: NSObject, @preconcurrency FlutterPlatformView, BannerViewDelegate {
  private let container = UIView()
  private weak var controller: UIViewController?
  private let channel: FlutterMethodChannel
  private var banner: BannerView?
  private var loadTask: Task<Void, Never>?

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
    loadTask?.cancel()
    channel.setMethodCallHandler(nil)
  }

  private func stop() {
    loadTask?.cancel()
    loadTask = nil
    banner?.delegate = nil
    banner?.removeFromSuperview()
    banner = nil
  }

  // Foundation can preserve legacy names. Match them without guessing from UTC offsets.
  private static let timeZoneAliases = [
    "CET": "Europe/Brussels", "MET": "Europe/Brussels", "EET": "Europe/Athens",
    "WET": "Europe/Lisbon", "GB": "Europe/London", "GB-Eire": "Europe/London",
    "Eire": "Europe/Dublin", "Poland": "Europe/Warsaw", "Portugal": "Europe/Lisbon",
    "Iceland": "Atlantic/Reykjavik", "Turkey": "Europe/Istanbul",
    "Asia/Istanbul": "Europe/Istanbul", "W-SU": "Europe/Moscow",
  ]

  private static let blockedTimeZones: Set<String> = [
    "Atlantic/Azores", "Atlantic/Madeira", "Atlantic/Canary", "Atlantic/Reykjavik",
    "Atlantic/Jan_Mayen", "Arctic/Longyearbyen", "Asia/Nicosia", "Asia/Famagusta",
    "America/Cayenne", "America/Guadeloupe", "America/Martinique", "America/Marigot",
    "America/St_Barthelemy", "Indian/Mayotte", "Indian/Reunion",
  ]

  private static func allowsTimeZone(_ identifier: String) -> Bool {
    let zone = timeZoneAliases[identifier] ?? identifier
    return !zone.isEmpty && !zone.hasPrefix("Europe/") && !blockedTimeZones.contains(zone)
  }

  private var canLoad: Bool {
    controller != nil && ATTrackingManager.trackingAuthorizationStatus != .authorized
      && Self.allowsTimeZone(TimeZone.current.identifier)
  }

  private func load() {
    guard loadTask == nil, canLoad else { return }
    loadTask = Task { @MainActor [weak self] in
      guard let storefront = await Storefront.current,
            !Task.isCancelled, self?.canLoad == true,
            storefront.countryCode == "KOR" || storefront.countryCode == "USA" else { return }

      // UMP alone cannot establish geography. Never present a consent or privacy form.
      let info = ConsentInformation.shared
      do {
        try await info.requestConsentInfoUpdate(with: RequestParameters())
      } catch {
        return
      }
      guard !Task.isCancelled, self?.canLoad == true,
            info.consentStatus == .notRequired,
            info.privacyOptionsRequirementStatus == .notRequired,
            info.canRequestAds else { return }

      await Self.startAds.value
      guard !Task.isCancelled else { return }
      self?.requestBanner()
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

  private func requestBanner() {
    guard canLoad, let controller, banner == nil,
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
    guard banner === bannerView else { return }
    container.addSubview(bannerView)
    channel.invokeMethod("loaded", arguments: nil)
  }

  func bannerView(_ bannerView: BannerView, didFailToReceiveAdWithError error: Error) {
    guard banner === bannerView else { return }
    stop()
    channel.invokeMethod("failed", arguments: nil)
  }
}

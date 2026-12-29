package com.kimtaejin.wifi_connector

import android.app.Activity
import android.content.Context
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.telephony.TelephonyManager
import android.view.View
import android.widget.FrameLayout
import com.android.billingclient.api.BillingClient
import com.android.billingclient.api.BillingClientStateListener
import com.android.billingclient.api.BillingResult
import com.android.billingclient.api.GetBillingConfigParams
import com.android.billingclient.api.PendingPurchasesParams
import com.google.ads.mediation.admob.AdMobAdapter
import com.google.android.gms.ads.AdListener
import com.google.android.gms.ads.AdRequest
import com.google.android.gms.ads.AdSize
import com.google.android.gms.ads.AdView
import com.google.android.gms.ads.LoadAdError
import com.google.android.gms.ads.MobileAds
import com.google.android.gms.ads.RequestConfiguration
import com.google.android.ump.ConsentInformation
import com.google.android.ump.ConsentRequestParameters
import com.google.android.ump.UserMessagingPlatform
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StandardMessageCodec
import io.flutter.plugin.platform.PlatformView
import io.flutter.plugin.platform.PlatformViewFactory
import java.util.TimeZone

// Registered at engine start. Registration alone does not start the ads SDK or send anything.
class HistoryBannerFactory(
    private val activity: Activity,
    private val messenger: BinaryMessenger,
) : PlatformViewFactory(StandardMessageCodec.INSTANCE) {
    override fun create(context: Context, viewId: Int, args: Any?): PlatformView =
        HistoryBannerView(activity, messenger, viewId)
}

// One platform view per visible History tab. No scanner data crosses this channel.
private class HistoryBannerView(
    private val activity: Activity,
    messenger: BinaryMessenger,
    id: Int,
) : PlatformView {
    private val container = FrameLayout(activity)
    private val channel = MethodChannel(messenger, "wifi_lens/history_banner/$id")
    private val main = Handler(Looper.getMainLooper())
    private var banner: AdView? = null
    private var billing: BillingClient? = null
    private var stopped = false
    private var started = false

    init {
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "load" -> safely { load() }
                "dispose" -> safely { stop() }
                else -> {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
            }
            result.success(null)
        }
    }

    override fun getView(): View = container

    override fun dispose() {
        safely { stop() }
        channel.setMethodCallHandler(null)
    }

    // Any ad failure stays invisible and never reaches the rest of the app.
    private inline fun safely(block: () -> Unit) {
        try {
            block()
        } catch (_: Throwable) {
            safelyStop()
        }
    }

    private fun safelyStop() {
        try {
            stop()
        } catch (_: Throwable) {
        }
    }

    private fun stop() {
        stopped = true
        main.removeCallbacksAndMessages(null)
        billing?.let { runCatching { it.endConnection() } }
        billing = null
        banner?.let {
            it.adListener = object : AdListener() {}
            container.removeView(it)
            it.destroy()
        }
        banner = null
    }

    private fun fail() {
        safelyStop()
        if (!activity.isFinishing) runCatching { channel.invokeMethod("failed", null) }
    }

    private val alive: Boolean
        get() = !stopped && !activity.isFinishing && !activity.isDestroyed

    private fun load() {
        if (started || stopped) return
        started = true
        if (!alive || !localChecksPass()) return
        playCountry { country ->
            safely {
                if (!alive || country == null || country !in allowedCountries || !localChecksPass()) return@safely
                consentThenStart()
            }
        }
    }

    private fun localChecksPass(): Boolean =
        allowsTimeZone(TimeZone.getDefault().id) && !simOrNetworkInRegulatedRegion()

    // Foundation can preserve legacy names. Match them without guessing from UTC offsets.
    private fun allowsTimeZone(identifier: String): Boolean {
        val zone = timeZoneAliases[identifier] ?: identifier
        return zone.isNotEmpty() && !zone.startsWith("Europe/") && zone !in blockedTimeZones
    }

    // A European SIM or roaming network blocks ads even when the Play account is KR/US.
    private fun simOrNetworkInRegulatedRegion(): Boolean {
        val telephony = activity.getSystemService(Context.TELEPHONY_SERVICE) as? TelephonyManager ?: return false
        val sim = runCatching { telephony.simCountryIso }.getOrNull().orEmpty().uppercase()
        val network = runCatching { telephony.networkCountryIso }.getOrNull().orEmpty().uppercase()
        return sim in regulatedCountries || network in regulatedCountries
    }

    // Google Play account country. Needs no location permission. Failure or timeout means no ads.
    private fun playCountry(done: (String?) -> Unit) {
        var finished = false
        fun finish(country: String?) {
            if (finished) return
            finished = true
            timeout?.let { main.removeCallbacks(it) }
            billing?.let { runCatching { it.endConnection() } }
            billing = null
            done(country)
        }
        timeout = Runnable { safely { finish(null) } }
        main.postDelayed(timeout!!, 10_000)
        val client = BillingClient.newBuilder(activity.applicationContext)
            .setListener { _, _ -> }
            .enablePendingPurchases(PendingPurchasesParams.newBuilder().enableOneTimeProducts().build())
            .build()
        billing = client
        client.startConnection(object : BillingClientStateListener {
            override fun onBillingSetupFinished(result: BillingResult) {
                main.post {
                    safely {
                        if (finished) return@safely
                        if (!alive || result.responseCode != BillingClient.BillingResponseCode.OK) {
                            finish(null)
                            return@safely
                        }
                        client.getBillingConfigAsync(GetBillingConfigParams.newBuilder().build()) { configResult, config ->
                            main.post {
                                safely {
                                    val code = if (configResult.responseCode == BillingClient.BillingResponseCode.OK) {
                                        config?.countryCode?.uppercase()
                                    } else {
                                        null
                                    }
                                    finish(code?.takeIf { it.isNotEmpty() })
                                }
                            }
                        }
                    }
                }
            }

            override fun onBillingServiceDisconnected() {
                main.post { safely { finish(null) } }
            }
        })
    }

    private var timeout: Runnable? = null

    private fun consentThenStart() {
        // UMP alone cannot establish geography. Never present a consent or privacy form.
        val info = UserMessagingPlatform.getConsentInformation(activity)
        val params = ConsentRequestParameters.Builder().build()
        info.requestConsentInfoUpdate(
            activity,
            params,
            {
                main.post {
                    safely {
                        if (!alive || !localChecksPass()) return@safely
                        if (info.consentStatus != ConsentInformation.ConsentStatus.NOT_REQUIRED ||
                            info.privacyOptionsRequirementStatus !=
                            ConsentInformation.PrivacyOptionsRequirementStatus.NOT_REQUIRED ||
                            !info.canRequestAds()
                        ) {
                            return@safely
                        }
                        startAdsThenRequest()
                    }
                }
            },
            { main.post { safely { /* consent check failed: show nothing */ } } },
        )
    }

    private fun startAdsThenRequest() {
        if (!started2) {
            started2 = true
            val context = activity.applicationContext
            MobileAds.disableMediationAdapterInitialization(context)
            MobileAds.putPublisherFirstPartyIdEnabled(false)
            MobileAds.setRequestConfiguration(
                RequestConfiguration.Builder()
                    .setPublisherPrivacyPersonalizationState(
                        RequestConfiguration.PublisherPrivacyPersonalizationState.DISABLED,
                    )
                    .build(),
            )
            MobileAds.initialize(context) {
                main.post { safely { requestBanner() } }
            }
        } else {
            requestBanner()
        }
    }

    private fun requestBanner() {
        if (!alive || banner != null || !localChecksPass()) return
        val unit = activity.getString(R.string.history_banner_unit_id)
        if (unit.isBlank()) return
        val ad = AdView(activity)
        banner = ad
        ad.setAdSize(AdSize.BANNER)
        ad.adUnitId = unit
        ad.adListener = object : AdListener() {
            override fun onAdLoaded() {
                safely {
                    if (!alive || banner !== ad) return@safely
                    if (ad.parent == null) {
                        container.addView(
                            ad,
                            FrameLayout.LayoutParams(
                                FrameLayout.LayoutParams.MATCH_PARENT,
                                FrameLayout.LayoutParams.MATCH_PARENT,
                            ),
                        )
                    }
                    channel.invokeMethod("loaded", null)
                }
            }

            override fun onAdFailedToLoad(error: LoadAdError) {
                if (banner !== ad) return
                fail()
            }
        }
        val extras = Bundle().apply { putString("npa", "1") }
        val request = AdRequest.Builder()
            .addNetworkExtrasBundle(AdMobAdapter::class.java, extras)
            .build()
        ad.loadAd(request)
    }

    companion object {
        private var started2 = false
        private val allowedCountries = setOf("KR", "US")

        private val timeZoneAliases = mapOf(
            "CET" to "Europe/Brussels", "MET" to "Europe/Brussels", "EET" to "Europe/Athens",
            "WET" to "Europe/Lisbon", "GB" to "Europe/London", "GB-Eire" to "Europe/London",
            "Eire" to "Europe/Dublin", "Poland" to "Europe/Warsaw", "Portugal" to "Europe/Lisbon",
            "Iceland" to "Atlantic/Reykjavik", "Turkey" to "Europe/Istanbul",
            "Asia/Istanbul" to "Europe/Istanbul", "W-SU" to "Europe/Moscow",
        )

        private val blockedTimeZones = setOf(
            "Atlantic/Azores", "Atlantic/Madeira", "Atlantic/Canary", "Atlantic/Reykjavik",
            "Atlantic/Jan_Mayen", "Arctic/Longyearbyen", "Asia/Nicosia", "Asia/Famagusta",
            "America/Cayenne", "America/Guadeloupe", "America/Martinique", "America/Marigot",
            "America/St_Barthelemy", "Indian/Mayotte", "Indian/Reunion",
        )

        // EU/EEA, UK, Switzerland, plus EU outermost regions that use their own ISO codes.
        private val regulatedCountries = setOf(
            "AT", "BE", "BG", "HR", "CY", "CZ", "DK", "EE", "FI", "FR", "DE", "GR", "HU", "IE",
            "IT", "LV", "LT", "LU", "MT", "NL", "PL", "PT", "RO", "SK", "SI", "ES", "SE",
            "IS", "LI", "NO", "GB", "UK", "CH",
            "AX", "GF", "GP", "MQ", "RE", "YT", "MF",
        )
    }
}

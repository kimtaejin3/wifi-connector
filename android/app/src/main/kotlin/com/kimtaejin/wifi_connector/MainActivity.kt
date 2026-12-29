package com.kimtaejin.wifi_connector

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        flutterEngine.plugins.add(WifiConnectorPlugin())
        // Register only the factory. Opening History starts the eligibility checks.
        flutterEngine.platformViewsController.registry.registerViewFactory(
            "wifi_lens/history_banner",
            HistoryBannerFactory(this, flutterEngine.dartExecutor.binaryMessenger),
        )
    }
}

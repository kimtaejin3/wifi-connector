import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final manifest = File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
  final gradle = File('android/app/build.gradle.kts').readAsStringSync();
  final ads = File('android/ads.properties').readAsStringSync();
  final kotlin = File(
    'android/app/src/main/kotlin/com/kimtaejin/wifi_connector/HistoryBanner.kt',
  ).readAsStringSync();
  final activity = File(
    'android/app/src/main/kotlin/com/kimtaejin/wifi_connector/MainActivity.kt',
  ).readAsStringSync();

  test('Android 광고 SDK는 앱 시작 때 초기화되지 않고 광고 ID 권한을 쓰지 않는다', () {
    expect(manifest, contains('com.google.android.gms.ads.MobileAdsInitProvider'));
    final provider = manifest.split('MobileAdsInitProvider').last.split('/>').first;
    expect(provider, contains('tools:node="remove"'));
    for (final permission in [
      'com.google.android.gms.permission.AD_ID',
      'android.permission.ACCESS_ADSERVICES_AD_ID',
    ]) {
      final line = manifest.split('\n').firstWhere((l) => l.contains(permission));
      expect(line, contains('tools:node="remove"'), reason: permission);
    }
    expect(manifest, isNot(contains('ACCESS_FINE_LOCATION')));
    expect(manifest, isNot(contains('ACCESS_COARSE_LOCATION')));
    expect(manifest, contains(r'${admobAppId}'));
    expect(activity, contains('registerViewFactory'));
    expect(activity, isNot(contains('MobileAds')));
  });

  test('Android debug·profile은 테스트 ID, release는 ads.properties의 실제 ID만 쓴다', () {
    expect(gradle, contains('ca-app-pub-3940256099942544~3347511713'));
    expect(gradle, contains('ca-app-pub-3940256099942544/6300978111'));
    final debug = gradle.split('debug {').last.split('}').first;
    expect(debug, contains('admobTestAppId'));
    expect(debug, contains('admobTestBannerId'));
    final release = gradle.split('release {').last.split('proguardFiles').first;
    expect(release, contains('admobReleaseAppId'));
    expect(release, contains('admobReleaseBannerId'));
    expect(release, isNot(contains('admobTest')));
    expect(gradle, contains('it.name == "profile"'));
    expect(gradle, contains('dependsOn(checkReleaseAdmobIds)'));
    expect(gradle, contains('preReleaseBuild'));
    expect(
      RegExp(r'^WIFI_ANDROID_RELEASE_APP_ID=(.*)$', multiLine: true).firstMatch(ads)?.group(1)?.trim(),
      'ca-app-pub-4525261509519201~7585255517',
    );
    expect(
      RegExp(r'^WIFI_ANDROID_RELEASE_BANNER_ID=(.*)$', multiLine: true).firstMatch(ads)?.group(1)?.trim(),
      'ca-app-pub-4525261509519201/5697458779',
    );
    final values = ads.split('\n').where((l) => !l.trimLeft().startsWith('#')).join('\n');
    expect(values, isNot(contains('3940256099942544')));
  });

  test('Android 배너는 비개인 맞춤이고 동의 창을 띄우지 않으며 우리 서버를 부르지 않는다', () {
    expect(kotlin, contains('putString("npa", "1")'));
    expect(kotlin, contains('PublisherPrivacyPersonalizationState.DISABLED'));
    expect(kotlin, contains('putPublisherFirstPartyIdEnabled(false)'));
    expect(kotlin, isNot(contains('loadAndShowConsentFormIfRequired')));
    expect(kotlin, isNot(contains('loadConsentForm')));
    expect(kotlin, isNot(contains('showPrivacyOptionsForm')));
    expect(kotlin, isNot(matches(RegExp(r'https?://|HttpURLConnection|OkHttp'))));
    expect(kotlin, contains('getBillingConfigAsync'));
    expect(kotlin, contains('allowedCountries = setOf("KR", "US")'));
    expect(kotlin, contains('ConsentInformation.ConsentStatus.NOT_REQUIRED'));
    expect(kotlin, isNot(contains('Log.')));
    // iOS와 같은 시간대 규칙
    final swift = File('ios/Runner/HistoryBanner.swift').readAsStringSync();
    for (final zone in ['Atlantic/Azores', 'Indian/Reunion', 'Asia/Famagusta', 'America/Marigot']) {
      expect(swift, contains(zone));
      expect(kotlin, contains(zone));
    }
    expect(kotlin, contains('startsWith("Europe/")'));
  });

  test('광고 플러그인을 쓰지 않고 버전은 1.0.16+20이다', () {
    expect(File('pubspec.yaml').readAsStringSync(), isNot(contains('google_mobile_ads')));
    expect(File('pubspec.yaml').readAsStringSync(), contains('version: 1.0.16+20'));
    expect(gradle, contains('play-services-ads:25.4.0'));
  });
}

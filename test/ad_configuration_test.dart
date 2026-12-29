import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final settings = {
    for (final line in File('ios/Flutter/Ads.xcconfig').readAsLinesSync())
      if (line.startsWith('WIFI_')) line.split('=').first.trim(): line.split('=').last.trim(),
  };
  final app = settings['WIFI_TEST_APP_ID']!;
  final unit = settings['WIFI_TEST_BANNER_ID']!;
  const fakePublisher = 'ca-app-pub-0000000000000000';
  const fakeApp = '$fakePublisher~1111111111';
  const fakeUnit = '$fakePublisher/2222222222';

  int check(String configuration, String appId, String bannerId) => Process.runSync(
    '/bin/sh',
    ['ios/check_ad_ids.sh'],
    environment: {
      ...settings,
      'CONFIGURATION': configuration,
      'WIFI_AD_APP_ID': appId,
      'WIFI_AD_BANNER_ID': bannerId,
    },
  ).exitCode;

  test('Debug는 테스트 앱과 테스트 배너만 허용한다', () {
    final debug = File('ios/Flutter/Debug.xcconfig').readAsStringSync();
    expect(debug, contains(r'WIFI_AD_APP_ID = $(WIFI_TEST_APP_ID)'));
    expect(debug, contains(r'WIFI_AD_BANNER_ID = $(WIFI_TEST_BANNER_ID)'));
    expect(check('Debug', app, unit), 0);
    expect(check('Profile', app, unit), 0);
    expect(check('Debug', fakeApp, fakeUnit), isNot(0));
  });

  test('Release는 등록된 앱과 기록 탭 배너 ID를 사용한다', () {
    final release = File('ios/Flutter/Release.xcconfig').readAsStringSync();
    final releaseApp = settings['WIFI_RELEASE_APP_ID']!;
    final releaseUnit = settings['WIFI_RELEASE_BANNER_ID']!;
    expect(releaseApp, 'ca-app-pub-4525261509519201~1750329112');
    expect(releaseUnit, 'ca-app-pub-4525261509519201/1262197775');
    expect(release, contains(r'WIFI_AD_APP_ID = $(WIFI_RELEASE_APP_ID)'));
    expect(release, contains(r'WIFI_AD_BANNER_ID = $(WIFI_RELEASE_BANNER_ID)'));
    expect(check('Release', releaseApp, releaseUnit), 0);
  });

  test('Xcode 빌드 단계가 Release 테스트 ID, 빈 설정과 혼합 설정을 차단한다', () {
    final project = File('ios/Runner.xcodeproj/project.pbxproj').readAsStringSync();
    expect(project, contains('check_ad_ids.sh'));
    expect(check('Release', app, unit), isNot(0));
    expect(check('Release', '', ''), isNot(0));
    expect(check('Release', fakeApp, unit), isNot(0));
    expect(check('Release', app, fakeUnit), isNot(0));
    expect(check('Release', fakeApp, fakeUnit), 0);
  });

  test('광고 SDK는 iOS Runner에만 연결하고 추적 허용 설명을 넣지 않는다', () {
    expect(File('pubspec.yaml').readAsStringSync(), isNot(contains('google_mobile_ads')));
    expect(
      File('ios/Runner.xcodeproj/project.pbxproj').readAsStringSync(),
      contains('GoogleMobileAds in Frameworks'),
    );
    final plist = File('ios/Runner/Info.plist').readAsStringSync();
    expect(plist, isNot(contains('NSUserTrackingUsageDescription')));
    expect(plist, contains(r'$(WIFI_AD_APP_ID)'));
    expect(plist, contains(r'$(WIFI_AD_BANNER_ID)'));
  });

  test('기록 배너는 UMP 요청 전에 기기에서 App Store 지역과 시간대를 확인한다', () {
    final swift = File('ios/Runner/HistoryBanner.swift').readAsStringSync();
    expect(swift, isNot(matches(RegExp('http|vercel|URLSession', caseSensitive: false))));
    final beforeConsent = swift.split('ConsentInformation.shared').first;
    expect(swift, contains('ConsentInformation.shared'));
    expect(beforeConsent, contains('await Storefront.current'));
    expect(beforeConsent, contains('countryCode == "KOR"'));
    expect(beforeConsent, contains('countryCode == "USA"'));
    expect(beforeConsent, contains('TimeZone.current.identifier'));
    expect(beforeConsent, contains('hasPrefix("Europe/")'));
    final removedEndpoint = ['ad', 'region'].join('-');
    expect(File('web/api/$removedEndpoint.js').existsSync(), isFalse);
  });

  test('app-ads.txt에는 직접 판매자 한 줄만 있다', () {
    expect(
      File('web/app-ads.txt').readAsStringSync(),
      'google.com, pub-4525261509519201, DIRECT, f08c47fec0942fa0\n',
    );
  });
}

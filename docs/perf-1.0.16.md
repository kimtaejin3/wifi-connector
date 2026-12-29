# 와이파이 렌즈 1.0.16 (20) 성능 및 광고 검증

## 측정 방법

기준은 1.0.15 (19) `5c79b20`이다. `b7d2fbf`는 앱 코드가 같은 벤치마크 추가 커밋이고, `c7e41ad`에서 최적화와 함께 카메라 카드의 갱신 조건을 벤치마크에도 반영했다. Linux x86_64, Flutter 3.47.2 stable (d3b14c8769), Dart 3.13.2의 테스트 VM에서 비교했다. SDK 원본 캐시가 읽기 전용이라 같은 리비전의 쓰기 가능한 복사본을 썼다.

각 버전에서 의존성을 준비한 뒤 아래 명령을 독립적으로 세 번 실행한다. 항목마다 5회 예열하고 9회 측정한 회당 평균의 중앙값을 구했다. 표에는 세 프로세스의 중앙값을 적었다. 입력 생성, fixture 파일 읽기, OCR 엔진 실행은 시간에서 제외한다. 벤치마크는 횟수와 시간만 출력한다.

```sh
flutter test --no-pub tool/perf_benchmark.dart -r expanded
```

| 작업 | 수정 전 | 수정 후 | 해석 |
|---|---:|---:|---|
| 1080×1920 BGRA 선명도, 1,000장씩 | 64.59 µs/장 | 45.14 µs/장 | 약 30% 감소 |
| 레이아웃 파싱, fixture 93개 | 108.32 µs/개 | 112.98 µs/개 | 파서 규칙 유지. 중앙값 약 4% 증가 |
| 이름·비밀번호의 불확실한 글자 대조, 93개 × 5 | 15.07 µs/쌍 | 5.33 µs/쌍 | 약 65% 감소 |
| 파싱을 포함한 전체 추출, 93개 | 110.25 µs/개 | 101.12 µs/개 | 실행 간 변동 큼. 아래 참고 |
| 같은 판독 추가·투표·카드 유지 판단, 1,000회씩 | 11.63 µs/회 | 0.71 µs/회 | 동일한 입력에서 약 94% 감소 |
| 위 반복 중 카메라 카드 갱신 조건이 참인 횟수 | 998 / 1,000 | 1 / 1,000 | 실제 렌더링 프레임 수는 미측정 |
| 메모리 저장소에서 기록 50건 읽기·JSON 변환, 100회씩 | 352.05 µs/목록 | 340.32 µs/목록 | 저장소 변경 없음. Keychain 비용 제외 |
| 비iOS 사진 한 장당 Dart EXIF용 전체 파일 읽기 | 1회 | 0회 | ML Kit 경로 전달은 양쪽 모두 1회 |

전체 추출은 수정 전 108.30~159.86 µs, 후 99.42~118.71 µs였다. 파서 단독은 전 102.54~131.18 µs, 후 109.14~126.75 µs였다. 별도 루프의 JIT 최적화, GC와 시스템 부하가 달라 각 시간을 더하거나 차감할 수 없다. 파서, 기록 로딩, 실제 스캔 속도 향상은 주장하지 않는다. 파일 읽기 횟수는 새 `test/ocr_file_io_test.dart`를 원본과 수정본에서 같은 방식으로 실행해 비교했다. Linux에서 Android와 같은 비iOS 분기를 사용했고 파일과 ML Kit 채널을 대체했다.

## 바꾼 이유와 유지한 동작

- 선명도 계산은 같은 좌표와 채널을 읽되 행마다 시작 오프셋을 한 번 구하고 샘플 간격만큼 전진한다. 행 끝 패딩이 있는 NV21 밝기 평면과 BGRA를 좌표식과 비교했다. 350 ms 간격, 한 번에 한 프레임, 흐림 필터와 최대 대기 900 ms를 유지했다.
- `inputImageFromFrame`은 이미 첫 평면 바이트를 직접 전달한다. 회전 보정이 없으면 단어와 좌표 목록을 재사용하고, 간격 표시가 없는 줄은 두 번째 문자열 대조를 생략한다. 한 글자 ASCII 정규화에 버퍼를 만들지 않는다. iOS 사진의 EXIF 회전 처리와 별도 isolate에서 하는 JPEG 크롭은 유지했다.
- 최근 8회 중 한 필드의 모든 판독이 같고 가중치가 양수이면 글자 위치별 맵 없이 지지 수와 일치율을 구한다. 다른 판독이 섞이면 기존 투표를 쓴다. 연속 일치 시험은 모든 프레임이 다른 경우의 성능을 뜻하지 않는다.
- 안정된 결과가 다시 들어올 때마다 새 객체를 비교하던 코드를 화면에 보이는 이름과 비밀번호 유무 비교로 바꿨다. 확인 버튼은 비밀번호, 불확실한 위치와 신뢰도를 포함한 최신 투표를 계속 읽는다. 카메라가 해제된 뒤 완료된 비동기 OCR 결과는 버린다.
- `HomeShell`은 선택한 탭만 만들고, 카메라 탭 이탈 시 dispose, 결과 진입과 초기화된 카메라의 inactive 시 해제, 필요 시 resumed에서 재개하는 구조를 유지한다. 앱 시작 시 광고 뷰 팩토리만 등록한다. 앱 초기화와 기록 저장에는 캐시를 추가하지 않았다.
- 기존 테스트와 기대값을 수정하지 않았다. 원본 653개, 수정 후 670개가 통과했다. 두 버전 모두 기존의 알려진 OCR 실패 17개만 건너뛰었다. 최종 정적 분석에서 문제는 없었다. 93개 fixture의 실패 집합 일치 검사와 파서 회귀 검사를 그대로 사용한다. 새 테스트도 인식 내용을 로그에 쓰지 않는다.

## 기록 탭 배너

- [google_mobile_ads 9.3.0](https://pub.dev/packages/google_mobile_ads)과 [Flutter 설정](https://developers.google.com/admob/flutter/quick-start)을 확인했다. 양 플랫폼 플러그인은 Android 앱 ID와 시작 시 네이티브 등록이 수반된다. [iOS 공식 설치법](https://developers.google.com/admob/ios/quick-start)에 따라 iOS Runner에만 GoogleMobileAds 13.13.0을 Swift Package Manager로 연결했다. [패키지](https://github.com/googleads/swift-package-manager-google-mobile-ads/blob/13.13.0/Package.swift)가 UMP를 포함한다. Android의 Gradle, 매니페스트와 Flutter 의존성은 그대로다.
- 기록 경로가 최상단이고 앱이 활성 상태일 때만 iOS 플랫폼 뷰를 만든다. 실패·로드 전 높이는 0이다. 성공하면 스크롤 목록 아래 별도 영역에 [고정 320×50](https://developers.google.com/admob/ios/banner/fixed-size) 한 개를 두고 위아래 24pt를 비운다. 안전 영역 폭이 320 미만이거나 가용 높이가 200 미만이면 요청하지 않는다. 탭·경로 이탈이나 비활성화 시 해제한다.
- [Flutter UMP 문제 해결](https://developers.google.com/admob/flutter/privacy#troubleshoot_consent_status)과 [iOS UMP](https://developers.google.com/admob/ios/privacy)에 따르면 메시지 미게시·계정 미승인도 `notRequired`가 될 수 있다. 그래서 기존 웹 도메인의 `GET /api/ad-region`으로 국가를 먼저 확인한다. [Vercel IP 국가 헤더](https://vercel.com/docs/headers/request-headers#x-vercel-ip-country) 기준으로 EEA 30개국, 영국, 스위스 및 관련 특별 지역을 제외했다. 허용 목록, 204 응답과 전용 헤더가 모두 필요하다. 함수는 기록을 저장하지 않으며 응답 캐시를 금지한다. VPN·프록시와 IP 오분류 한계가 있다. **배포 전에는 테스트 광고도 차단된다.**
- 허용 시에만 UMP를 새로 갱신한다. 갱신 성공, 동의 및 개인정보 옵션 모두 불필요, `canRequestAds` 참일 때만 SDK를 최초 한 번 시작한다. 이미 동의를 얻은 상태도 제외한다. 오류 시 이전 세션으로 우회하지 않는다. 어떤 폼도 호출하지 않는다. [유럽 규정 메시지](https://developers.google.com/admob/ios/privacy/gdpr)를 실제 앱에 연결하고 대상 지역을 검증해야 한다. 다른 지역에서도 옵션 제공 의무가 생기는 메시지를 켜려면 먼저 제품 정책을 재검토한다.
- [요청 구성](https://developers.google.com/admob/ios/api/reference/Classes/GADRequestConfiguration)에서 게시자 자체 ID, 위치 권한 기반 대략적 위치 수집, 개인 맞춤을 끄고 요청에는 `npa=1`만 넣는다. 중재 초기화와 SDK 자동 충돌 보고도 끈다. ATT 권한을 요청하지 않으며 이미 허용된 기기에서도 요청을 차단한다. [Apple 추적 기준](https://developer.apple.com/support/user-privacy-and-data-use/)에 따라 IDFA 외 식별자 사용도 검토한다. [Google의 SKAdNetwork 가이드](https://developers.google.com/admob/ios/privacy/strategies)에 따라 IDFA 없이 설치 기여도를 측정할 수 있도록 Google 항목만 넣었다. 추가 구매자 목록은 넣지 않았다.
- [공식 테스트 ID](https://developers.google.com/admob/ios/test-ads)와 샘플 앱 ID의 출처는 각각 고정 배너 표와 iOS 설치 문서다. `ios/Flutter/Ads.xcconfig` 한 곳에서 관리한다. Debug와 Profile은 테스트 전용이다. Release는 실제 ID 두 개를 채울 때까지 의도적으로 실패한다. `ios/check_ad_ids.sh`가 Flutter 빌드 직전에 빈 값, 형식 오류, 게시자 불일치와 테스트 게시자를 거부한다.
- [Google 수집 안내](https://developers.google.com/admob/ios/privacy/data-disclosure)와 배포된 GMA·UMP의 개인정보 매니페스트를 대조했다. SDK 자체 매니페스트를 앱에 중복 선언하지 않았다. [App Store 답안과 확인 조건](app-store.md#앱-개인정보-app-privacy)을 참고한다.

## 확인 범위와 출시 전 점검

- Linux에서 `flutter analyze`, `flutter test -r expanded`, `node tool/ad_region_test.js`, Swift 구문 분석, Xcode 프로젝트와 Info.plist 구문 해석을 수행했다. Flutter 테스트는 플랫폼 채널을 대체한다. 광고 서버나 사용자 데이터에 연결하지 않는다. Android SDK가 없어 APK 빌드와 실제 기동은 미확인이다.
- **iPhone 확인 필요** — 같은 기기와 조명에서 두 버전을 Profile로 각각 여러 번 콜드 스타트하고 첫 카메라 프리뷰까지 시간을 잰다. 카메라 프레임 전송·복사, ML Kit 처리 시간, JPEG 크롭, 카드 표시 지연, 실제 빌드·렌더 프레임, 기록 50건 Keychain 지연을 구분한다. Instruments에서 메모리 최고점, 장시간 스캔 시 에너지·발열과 배터리, 탭 왕복·잠금·권한 창·결과 화면 전환 시 카메라 정지와 재개를 확인한다. 시간·횟수만 남긴다.
- **Mac과 iPhone 확인 필요** — SPM 해석·Swift 컴파일·서명, 테스트 ID로 Release 실패, Archive 개인정보 보고서, ATT·동의 폼 없음, 최초 기록 진입 전 네트워크와 SDK 시작 없음, 허용 지역 한 개 표시, 차단 지역·오프라인·오류·복귀·빠른 탭 전환, 화면 크기별 터치 간격을 확인한다. AdMob 자동 새로고침은 끄고 테스트 광고로 검증한다.
- **배포 여부 미확정** — `web/vercel.json`에는 URL 정리와 베타 리디렉션만 있다. 별도 배포 workflow는 없고 Git 연결, Root Directory가 `web`인지, 운영 브랜치가 `main`인지와 자동 배포 설정은 저장소에서 확인되지 않는다. [Vercel Git 배포 조건](https://vercel.com/docs/git)이 맞으면 머지 후 개인정보 페이지와 지역 API가 함께 배포될 수 있다. 여기서는 배포하지 않았다.

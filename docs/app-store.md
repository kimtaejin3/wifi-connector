# App Store 등록 정보 (와이파이 렌즈)

App Store Connect에 그대로 붙여 넣을 수 있게 정리한 문구입니다. 글자 수 제한은 괄호에 적었습니다.

## 앱 정보

| 항목 | 값 |
|---|---|
| 이름 (30자) | 와이파이 렌즈 |
| 부제 (30자) | 안내문 비추면 Wi-Fi 자동 연결 |
| 기본 카테고리 | 유틸리티 |
| 보조 카테고리 | 생산성 |
| 저작권 | 2026 Taejin Kim |
| 지원 URL | https://github.com/kimtaejin3/wifi-connector |
| 개인정보 처리방침 URL | https://wifi-lens.vercel.app/privacy |
| 마케팅 URL | 비워 둠 |

## 1.0.16 새로운 기능

같은 안내문을 계속 비출 때 중복 계산과 화면 갱신을 줄였어요. 기록 탭 아래에만 비개인 맞춤 배너 광고가 표시될 수 있어요.

## 프로모션 텍스트 (170자, 심사 없이 수정 가능)

카페와 식당 벽의 Wi-Fi 안내문, 이제 비밀번호를 따라 치지 마세요. 카메라로 비추면 Wi-Fi 이름과 비밀번호를 읽고 바로 연결해 드려요.

## 설명 (4000자)

긴 Wi-Fi 비밀번호를 한 글자씩 옮겨 치던 번거로움을 없앴습니다.
카페, 식당, 숙소에 붙은 Wi-Fi 안내문을 카메라로 비추면 와이파이 렌즈가 네트워크 이름과 비밀번호를 찾아 바로 연결해 드립니다.

■ 비추기만 하면 끝
안내문을 화면 가운데 영역에 맞추면 셔터를 누르지 않아도 글자를 읽기 시작합니다. 여러 장면을 비교해 가장 정확한 값을 고르기 때문에 흔들려도 잘 읽습니다.

■ 다양한 안내문 형식
"Wi-Fi : 카페모모", "ID / PW", "비밀번호는 abc12345 입니다" 처럼 가게마다 다른 표기를 알아봅니다. 한글과 영문, 특수문자, 대소문자를 그대로 인식합니다.

■ 확인하고 연결
찾은 Wi-Fi 이름과 비밀번호를 보여 드리고, 틀린 글자가 있으면 바로 고칠 수 있습니다. 헷갈리기 쉬운 글자는 다른 후보로 함께 제안합니다.

■ 사진으로도 연결
미리 찍어 둔 안내문 사진을 갤러리에서 골라도 됩니다.

■ 연결한 Wi-Fi는 기록에
연결한 Wi-Fi 이름과 비밀번호가 기록 탭에 남아 언제든 다시 확인할 수 있습니다. 기록은 기기의 키체인에만 암호화되어 저장됩니다.

■ 사진과 Wi-Fi 정보는 기기 안에서 처리합니다
글자 인식은 기기에서 하고 촬영한 사진은 인식 직후 지웁니다. 위치 권한을 요청하지 않습니다. 기록 탭 아래에 비개인 맞춤 배너 광고가 하나 표시될 수 있습니다. 사진과 Wi-Fi 정보는 광고에 쓰지 않습니다.

※ Wi-Fi 연결은 iOS가 보여 주는 "Wi-Fi 네트워크에 연결하겠습니까?" 확인을 거쳐 이루어집니다.
※ 브라우저 로그인이 필요한 Wi-Fi는 연결 후 로그인 화면이 따로 나타납니다.

## 키워드 (100자, 쉼표로 구분, 띄어쓰기 없이)

와이파이,wifi,비밀번호,자동연결,카메라,OCR,카페,인식,스캔,무선인터넷,공유기,핫스팟,연결,QR

## 스크린샷

6.5″ 디스플레이용(1284×2778) 4장이 `store/`에 있습니다. App Store Connect의 "iPhone 6.5 디스플레이"에 순서대로 올립니다.

| 순서 | 파일 | 상단 문구 | 화면 |
|---|---|---|---|
| 1 | `store/s1.png` | 와이파이 안내문을 비추면 바로 연결할 수 있어요 | 카메라로 안내문을 비추고 "Wi-Fi 정보를 찾았어요" 배너 |
| 2 | `store/s2.png` | 와이파이 이름과 비밀번호를 정확하게 인식해요 | 결과 화면과 Wi-Fi 연결 버튼 |
| 3 | `store/s3.png` | 승인 한 번이면 연결 끝 | "Wi-Fi에 연결되었습니다" |
| 4 | `store/s4.png` | 연결한 와이파이는 기록에 남아요 | 기록 탭 |

모든 화면의 Wi-Fi 이름과 비밀번호는 예시 안내문(MomoCafe_5G / coffee2024!)으로 맞췄습니다.

## 연령 등급 설문

[광고(Advertising)](https://developer.apple.com/help/app-store-connect/reference/app-information/age-ratings-values-and-definitions/)를 **예**로 바꾸고 결과 등급을 다시 확인합니다.

## 앱 개인정보 (App Privacy)

데이터 수집은 **예**를 유지합니다. 아래는 iOS 1.0.16 제출 전 확인할 답안입니다. 기기와 연결해도 사용자와 연결된 것으로 봅니다. 앱에서 직접 보내는 정보 외에 SDK와 지역 확인 서비스도 포함합니다.

| 항목 | 변경 | 용도 | 사용자와 연결 | 추적 |
|---|---|---|---|---|
| 위치 > 대략적인 위치 | 추가 | 타사 광고, 분석, 앱 기능 | 예 | 아니요 |
| 식별자 > 기기 ID | 추가 | 타사 광고, 분석 | 예 | 아니요* |
| 사용 데이터 > 광고 데이터 | 추가 | 타사 광고, 분석 | 예 | 아니요 |
| 사용 데이터 > 제품 상호 작용 | 추가 | 타사 광고, 분석, 앱 기능 | 예 | 아니요 |
| 진단 > 충돌 데이터 | 추가 검토 | 분석 | 아니요 | 아니요 |
| 진단 > 성능 데이터 | 용도와 연결 여부 변경 | 앱 기능, 타사 광고, 분석 | 예* | 아니요 |
| 진단 > 기타 진단 데이터 | 용도 추가 | 앱 기능, 타사 광고, 분석 | 아니요 | 아니요 |

- [Google 공개 문서](https://developers.google.com/admob/ios/privacy/data-disclosure)는 13.12.0 기준입니다. 실제 [GMA 13.13.0](https://github.com/googleads/swift-package-manager-google-mobile-ads/blob/13.13.0/Package.swift)과 [UMP 3.1.0](https://github.com/googleads/swift-package-manager-google-user-messaging-platform/blob/3.1.0/Package.swift) 배포본의 `PrivacyInfo.xcprivacy`를 함께 대조했습니다. UMP는 대략적인 위치·제품 상호 작용·성능을 앱 기능에 사용한다고 선언합니다. 기존 ML Kit 진단 용도도 유지합니다.
- **별표 항목은 출시 전 확인이 필요합니다.** Google 설명은 성능 정보를 사용자와 연결할 수 있다고 하므로 보수적으로 예로 표시했습니다. GMA 매니페스트에서는 연결 안 됨입니다. 기기 ID는 반대로 매니페스트에 추적 가능으로 선언돼 있습니다. 앱은 ATT 요청과 IDFA 사용을 하지 않고 게시자 자체 ID와 개인 맞춤을 끕니다. 비개인 맞춤만으로 추적이 없다고 단정할 수 없습니다. Xcode Archive 개인정보 보고서와 실제 광고 파트너 설정에서 다른 회사의 데이터와 결합해 광고 측정·타기팅을 하지 않는지 확인한 뒤에만 추적 아니요로 제출하세요. 확인할 수 없으면 광고 출시를 보류하세요.
- GMA 자동 충돌 보고는 코드에서 끕니다. 표는 SDK 선언을 포함한 보수적 안입니다. 최종 빌드의 모든 SDK에서 충돌 정보가 전송되지 않는다고 확인하면 충돌 데이터는 제외합니다. SDK 선언에 있는 ‘개발자의 광고 또는 마케팅’은 자사 광고·마케팅을 하지 않는 구성이라 선택하지 않습니다. 제품 개인 맞춤, 정밀 위치, 사진·비디오, Wi-Fi 이름·비밀번호 및 인식 글자도 추가하지 않습니다.
- [Apple 개인정보 라벨 정의](https://developer.apple.com/app-store/app-privacy-details/)와 [추적 기준](https://developer.apple.com/support/user-privacy-and-data-use/)에 따라 Vercel의 IP 로그 보관과 사용 목적도 확인하세요. 국가 확인 함수 자체에는 저장 코드가 없습니다.

## 심사 정보 (App Review 메모)

로그인 없음 (데모 계정 불필요)

메모 (2026-09-26 Guideline 2.1 요청에 따라 보강):

```
PURPOSE
Wi-Fi Lens reads a printed Wi-Fi sign (network name and password) with the camera and asks iOS to join that network, so people do not have to type long passwords at cafes, restaurants, hotels, and offices. No account, no login, no paid content, no user-generated content.

HOW TO TEST
1. Launch the app. The camera opens on the "안내문" (Sign) tab.
2. Point the camera at the attached test image (Wi-Fi : WifiLens_Test / PW : lens2026!). When the banner appears, tap "확인" (OK).
3. Check the name and password, tap "Wi-Fi 연결" (Connect Wi-Fi), and approve the iOS "Join Wi-Fi Network?" alert.
4. Or tap the photo button at the bottom left and choose a photo of a sign.
5. Networks that iOS accepted appear in the "기록" (History) tab.
iOS can only join a network that is in range. To see a successful join, create a hotspot named WifiLens_Test with the password lens2026!.

EXTERNAL SERVICES
- Google ML Kit Text Recognition, on-device only. Images and recognized text never leave the device.
- Apple NEHotspotConfigurationManager to request the join (the system alert always asks the user) and NEHotspotNetwork to confirm it. No location permission.
- Keychain for the on-device History list.
- Only on History, Vercel checks the IP country and Google UMP checks whether consent is needed. If eligible, AdMob may show one non-personalized 320x50 banner. No ATT prompt, IDFA or scanner content is used. No login or payments.

REGIONS
Scanning works in all regions and recognizes Korean and Latin text. No ads in the EEA, UK or Switzerland, or when eligibility cannot be confirmed.

REGULATED CONTENT
Not applicable.
```

첨부: `test_signs/sign-hotspot.png`

## 수출 규정

앱은 암호화를 직접 쓰지 않으므로 `Info.plist`에 `ITSAppUsesNonExemptEncryption = NO`를 넣어 두었습니다. 빌드를 올릴 때마다 묻는 수출 규정 질문이 생략됩니다.

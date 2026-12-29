import java.util.Properties
import java.io.FileInputStream

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Play 업로드 키. key.properties와 키 파일은 git에 올리지 않는다 (android/.gitignore).
val keystoreProperties = Properties().apply {
    val f = rootProject.file("key.properties")
    if (f.exists()) load(FileInputStream(f))
}


// AdMob IDs. Debug and profile use Google's official Android test IDs.
// Release reads the real IDs from the single place android/ads.properties.
val admobTestAppId = "ca-app-pub-3940256099942544~3347511713"
val admobTestBannerId = "ca-app-pub-3940256099942544/6300978111"
val admobTestPublisher = "ca-app-pub-3940256099942544"
val admobReleaseIds = Properties().apply {
    val f = rootProject.file("ads.properties")
    if (f.exists()) f.inputStream().use { load(it) }
}
val admobReleaseAppId = (admobReleaseIds["WIFI_ANDROID_RELEASE_APP_ID"] as String?).orEmpty().trim()
val admobReleaseBannerId = (admobReleaseIds["WIFI_ANDROID_RELEASE_BANNER_ID"] as String?).orEmpty().trim()

fun admobReleaseIdProblem(): String? {
    val app = admobReleaseAppId
    val unit = admobReleaseBannerId
    if (!Regex("^ca-app-pub-[0-9]{16}~[0-9]{10}$").matches(app)) return "WIFI_ANDROID_RELEASE_APP_ID is missing or malformed."
    if (!Regex("^ca-app-pub-[0-9]{16}/[0-9]{10}$").matches(unit)) return "WIFI_ANDROID_RELEASE_BANNER_ID is missing or malformed."
    if (app.substringBefore("~") == admobTestPublisher || unit.substringBefore("/") == admobTestPublisher) {
        return "Google test publisher is forbidden in release."
    }
    if (app.substringBefore("~") != unit.substringBefore("/")) return "App ID and banner ID belong to different publishers."
    return null
}

android {
    namespace = "com.kimtaejin.wifi_connector"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    buildFeatures {
        // 기록 탭 배너 광고 단위 ID를 빌드 종류별로 resValue로 넣는다 (AGP 9는 기본 꺼짐).
        resValues = true
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.kimtaejin.wifi_connector"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        // Placeholder default; every build type below sets its own value.
        manifestPlaceholders["admobAppId"] = admobTestAppId
    }

    signingConfigs {
        create("release") {
            keyAlias = keystoreProperties["keyAlias"] as String?
            keyPassword = keystoreProperties["keyPassword"] as String?
            storeFile = (keystoreProperties["storeFile"] as String?)?.let { file(it) }
            storePassword = keystoreProperties["storePassword"] as String?
        }
    }

    buildTypes {
        debug {
            manifestPlaceholders["admobAppId"] = admobTestAppId
            resValue("string", "history_banner_unit_id", admobTestBannerId)
        }
        release {
            manifestPlaceholders["admobAppId"] = admobReleaseAppId
            resValue("string", "history_banner_unit_id", admobReleaseBannerId)
            // key.properties가 없으면(다른 개발자 PC) 디버그 키로 서명해 flutter run --release는 계속 동작한다.
            signingConfig = if (keystoreProperties.containsKey("storeFile")) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}

dependencies {
    // ML Kit 한국어 텍스트 인식 모델 (앱에 번들, 온디바이스). 라틴 문자도 함께 인식한다.
    implementation("com.google.mlkit:text-recognition-korean:16.0.1")
}

// Flutter creates the profile build type from debug. Pin it to the test IDs explicitly.
android.buildTypes.matching { it.name == "profile" }.configureEach {
    manifestPlaceholders["admobAppId"] = admobTestAppId
    resValue("string", "history_banner_unit_id", admobTestBannerId)
}

// Release builds with test, missing or mismatched AdMob IDs fail loudly.
val checkReleaseAdmobIds = tasks.register("checkReleaseAdmobIds") {
    doLast {
        admobReleaseIdProblem()?.let {
            throw GradleException("Invalid Android AdMob release IDs in android/ads.properties. $it")
        }
    }
}
tasks.configureEach {
    val n = name
    val releaseArtifact = n == "preReleaseBuild" ||
        ((n.startsWith("assemble") || n.startsWith("bundle") || n.startsWith("package")) && n.endsWith("Release"))
    if (releaseArtifact) dependsOn(checkReleaseAdmobIds)
}

dependencies {
    // 기록 탭 배너 전용. 기록 탭을 열고 지역·동의 조건을 통과한 뒤에만 초기화한다.
    implementation("com.google.android.gms:play-services-ads:25.4.0")
    // Google Play 계정 국가 확인(getBillingConfigAsync)에만 쓴다. 결제 기능은 쓰지 않는다.
    implementation("com.android.billingclient:billing:8.3.0")
}

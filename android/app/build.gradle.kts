import java.io.File
import java.security.KeyStore
import java.security.MessageDigest
import java.util.Base64

/// SHA-256 of the certificate this build is signed with, baked in so the app
/// can check at startup that it is still the copy we built. Empty when the
/// keystore is not on the machine (tests, a plain compile).
fun signingCertSha256(): String {
    val home = System.getProperty("user.home") ?: return ""
    val file = File(home, ".android/debug.keystore")
    if (!file.exists()) return ""
    return try {
        val store = KeyStore.getInstance(KeyStore.getDefaultType())
        file.inputStream().use { store.load(it, "android".toCharArray()) }
        val cert = store.getCertificate("androiddebugkey") ?: return ""
        MessageDigest.getInstance("SHA-256").digest(cert.encoded)
            .joinToString("") { "%02x".format(it) }
    } catch (e: Exception) {
        ""
    }
}

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.madar.router.madar_app"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.madar.router.madar_app"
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
    }

    buildFeatures {
        buildConfig = true
    }

    buildTypes {
        release {
            // Signing with the same key every build, so an update installs over
            // the old copy and the signature check keeps passing.
            signingConfig = signingConfigs.getByName("debug")
            buildConfigField(
                "String",
                "EXPECTED_SIGNATURE",
                "\"${signingCertSha256()}\"",
            )
            // Shrink and obfuscate the release code so it cannot be read back.
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )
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

// --- Madar launcher icon (decoded from tools/*.b64) ---
// Pre-scaled icon PNGs are stored as base64 in tools/ (pushes to this repo
// are text-only) and decoded into res/mipmap-* while this script is
// evaluated, before any task runs, so the adaptive icon fills its shape
// with the house centered as chosen. Plain base64 decode + file write:
// no AWT/ImageIO, no custom task, no preBuild hook.
run {
    val toolsDir = File(projectDir, "../../tools")
    val resDir = File(projectDir, "src/main/res")
    for (density in listOf("mdpi", "hdpi", "xhdpi", "xxhdpi", "xxxhdpi")) {
        val dir = File(resDir, "mipmap-$density")
        dir.mkdirs()
        val legacy = Base64.getDecoder().decode(
            File(toolsDir, "icon_legacy_$density.b64").readText().trim()
        )
        File(dir, "ic_launcher.png").writeBytes(legacy)
        val foreground = Base64.getDecoder().decode(
            File(toolsDir, "icon_foreground_$density.b64").readText().trim()
        )
        File(dir, "ic_launcher_foreground.png").writeBytes(foreground)
    }
}

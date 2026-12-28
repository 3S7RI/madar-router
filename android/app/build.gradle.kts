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

    buildTypes {
        release {
            // TODO: Add your own signing config for the release build.
            // Signing with the debug keys for now, so `flutter run --release` works.
            signingConfig = signingConfigs.getByName("debug")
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
    val toolsDir = java.io.File(projectDir, "../../tools")
    val resDir = java.io.File(projectDir, "src/main/res")
    for (density in listOf("mdpi", "hdpi", "xhdpi", "xxhdpi", "xxxhdpi")) {
        val dir = java.io.File(resDir, "mipmap-$density")
        dir.mkdirs()
        val legacy = java.util.Base64.getDecoder().decode(
            java.io.File(toolsDir, "icon_legacy_$density.b64").readText().trim()
        )
        java.io.File(dir, "ic_launcher.png").writeBytes(legacy)
        val foreground = java.util.Base64.getDecoder().decode(
            java.io.File(toolsDir, "icon_foreground_$density.b64").readText().trim()
        )
        java.io.File(dir, "ic_launcher_foreground.png").writeBytes(foreground)
    }
}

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

// --- Madar launcher icon (generated at build time from tools/*.b64) ---
// The icon PNGs are generated into res/mipmap-* before every build so the
// launcher icon always fills its shape (adaptive icon, house centered).
val generateLauncherIcon by tasks.registering {
    doLast {
        val sizes = mapOf(
            "mipmap-mdpi" to 48, "mipmap-hdpi" to 72, "mipmap-xhdpi" to 96,
            "mipmap-xxhdpi" to 144, "mipmap-xxxhdpi" to 192
        )
        fun decode(path: String): java.awt.image.BufferedImage {
            val bytes = java.util.Base64.getDecoder().decode(file(path).readText().trim())
            return javax.imageio.ImageIO.read(java.io.ByteArrayInputStream(bytes))
        }
        fun writeScaled(src: java.awt.image.BufferedImage, out: java.io.File, size: Int, alpha: Boolean) {
            val img = java.awt.image.BufferedImage(
                size, size,
                if (alpha) java.awt.image.BufferedImage.TYPE_INT_ARGB
                else java.awt.image.BufferedImage.TYPE_INT_RGB
            )
            val g = img.createGraphics()
            g.setRenderingHint(java.awt.RenderingHints.KEY_INTERPOLATION, java.awt.RenderingHints.VALUE_INTERPOLATION_BILINEAR)
            g.drawImage(src, 0, 0, size, size, null)
            g.dispose()
            out.parentFile.mkdirs()
            javax.imageio.ImageIO.write(img, "png", out)
        }
        val legacy = decode("../../tools/icon_legacy.b64")
        val foreground = decode("../../tools/icon_foreground.b64")
        for ((folder, size) in sizes) {
            val dir = file("src/main/res/$folder")
            writeScaled(legacy, java.io.File(dir, "ic_launcher.png"), size, false)
            writeScaled(foreground, java.io.File(dir, "ic_launcher_foreground.png"), size * 2, true)
        }
    }
}
tasks.named("preBuild") { dependsOn(generateLauncherIcon) }

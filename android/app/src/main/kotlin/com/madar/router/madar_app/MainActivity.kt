package com.madar.router.madar_app

import android.app.AlertDialog
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.provider.Settings
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

/// Lets the app hand a downloaded APK to the system installer. Nothing is
/// installed silently: Android shows its own "update this app?" sheet.
class MainActivity : FlutterActivity() {
    private val channelName = "madar/installer"
    private val secureChannel = "madar/secure"
    private val walletChannel = "madar/wallet"

    /// Opens the Etisalat Cash wallet if it is on the phone. False when it is
    /// not, so the screen can fall back to copying the number.
    private fun openEtisalatCash(): Boolean {
        val candidates = listOf(
            "com.etisalat.cash",
            "com.etisalat.cash.wallet",
            "com.etisalat.cashapp",
            "com.etisalatcash",
        )
        for (id in candidates) {
            val intent = packageManager.getLaunchIntentForPackage(id) ?: continue
            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            return try {
                startActivity(intent)
                true
            } catch (_: Exception) {
                false
            }
        }
        for (uri in listOf("etisalatcash://", "etisalat-cash://")) {
            val intent = Intent(Intent.ACTION_VIEW, Uri.parse(uri))
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            if (intent.resolveActivity(packageManager) == null) continue
            return try {
                startActivity(intent)
                true
            } catch (_: Exception) {
                false
            }
        }
        return false
    }

    /// A copy signed with another certificate is not this app, so it does not
    /// start. Nothing is deleted or damaged; it simply refuses to run.
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (!AppSignature.isTrusted(this)) {
            AlertDialog.Builder(this)
                .setTitle("نسخة غير أصلية")
                .setMessage(
                    "التطبيق ده اتغيّر بعد ما اتبنى، فمش هيكمّل. " +
                        "نزّل النسخة الأصلية من صفحة مدار.",
                )
                .setCancelable(false)
                .setPositiveButton("إغلاق") { _, _ -> finish() }
                .show()
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "canInstall" -> result.success(canInstall())
                    "install" -> {
                        val path = call.argument<String>("path")
                        if (path == null) {
                            result.success(false)
                        } else {
                            result.success(install(path))
                        }
                    }
                    "installSettings" -> {
                        openInstallSettings()
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, walletChannel)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "openEtisalatCash" -> result.success(openEtisalatCash())
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, secureChannel)
            .setMethodCallHandler { call, result ->
                try {
                    when (call.method) {
                        "encrypt" -> {
                            val data = call.argument<String>("data") ?: ""
                            result.success(SecureStore.encrypt(data))
                        }
                        "decrypt" -> {
                            val data = call.argument<String>("data") ?: ""
                            result.success(SecureStore.decrypt(data))
                        }
                        "signature" -> result.success(AppSignature.actual(this))
                        else -> result.notImplemented()
                    }
                } catch (e: Exception) {
                    result.error("secure", e.message ?: "failed", null)
                }
            }
    }

    /// Android 8 and newer need the user to allow installs from this app once.
    private fun canInstall(): Boolean =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            packageManager.canRequestPackageInstalls()
        } else {
            true
        }

    private fun install(path: String): Boolean {
        val file = File(path)
        if (!file.exists()) return false
        val uri: Uri = FileProvider.getUriForFile(
            this,
            "$packageName.updates",
            file,
        )
        val intent = Intent(Intent.ACTION_VIEW).apply {
            setDataAndType(uri, "application/vnd.android.package-archive")
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        return try {
            startActivity(intent)
            true
        } catch (_: Exception) {
            false
        }
    }

    private fun openInstallSettings() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            startActivity(
                Intent(
                    Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                    Uri.parse("package:$packageName"),
                ).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
            )
        }
    }
}

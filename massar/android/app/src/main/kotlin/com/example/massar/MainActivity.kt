package com.example.massar

import android.content.pm.PackageManager
import android.os.Build
import android.os.Bundle
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.security.MessageDigest

class MainActivity: FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        
        // إجبار الشاشة على التمدد خلف الثقب والـ Notch
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            window.attributes.layoutInDisplayCutoutMode = 
                WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_SHORT_EDGES
        }
    }

    // Hands the Google Maps key (MAPS_API_KEY in android/local.properties,
    // put in the manifest at build time) to the Dart side, with the package
    // name and signing certificate Google needs for an Android-restricted key.
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "massar/app_config")
            .setMethodCallHandler { call, result ->
                if (call.method == "mapsConfig") {
                    result.success(
                        mapOf(
                            "apiKey" to mapsApiKey(),
                            "androidPackage" to packageName,
                            "androidCert" to signingCertSha1()
                        )
                    )
                } else {
                    result.notImplemented()
                }
            }
    }

    private fun mapsApiKey(): String = try {
        val info = packageManager.getApplicationInfo(packageName, PackageManager.GET_META_DATA)
        info.metaData?.getString("com.google.android.geo.API_KEY") ?: ""
    } catch (e: Exception) {
        ""
    }

    @Suppress("DEPRECATION")
    private fun signingCertSha1(): String = try {
        val signature = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            val info = packageManager.getPackageInfo(packageName, PackageManager.GET_SIGNING_CERTIFICATES)
            info.signingInfo?.apkContentsSigners?.firstOrNull()
        } else {
            packageManager.getPackageInfo(packageName, PackageManager.GET_SIGNATURES).signatures?.firstOrNull()
        }
        if (signature == null) "" else MessageDigest.getInstance("SHA-1")
            .digest(signature.toByteArray())
            .joinToString("") { "%02X".format(it) }
    } catch (e: Exception) {
        ""
    }
}

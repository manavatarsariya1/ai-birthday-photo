package com.aibirthdayphoto.ai_birthday_photo

import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.content.pm.ApplicationInfo
import android.os.Bundle
import android.view.WindowManager
import androidx.core.content.FileProvider
import java.io.File
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugins.googlemobileads.GoogleMobileAdsPlugin

class MainActivity : FlutterActivity() {
    companion object {
        /** Release builds block screenshots / screen recording when true.
         *  Debug builds always allow them. Keep in step with
         *  blockScreenshotsInRelease in lib/constant/app_constant.dart. */
        private const val BLOCK_SCREENSHOTS = true
    }

    private var shortcutChannel: MethodChannel? = null
    private var pendingShortcut: String? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Block screenshots / screen recording from the first frame (the
        // no_screenshot package also does it from Dart, and covers iOS).
        // Release only, and only while BLOCK_SCREENSHOTS is true.
        val isDebuggable =
            (applicationInfo.flags and ApplicationInfo.FLAG_DEBUGGABLE) != 0
        // Our native logs only in debug builds.
        AppLog.enabled = isDebuggable
        if (BLOCK_SCREENSHOTS && !isDebuggable) {
            window.setFlags(
                WindowManager.LayoutParams.FLAG_SECURE,
                WindowManager.LayoutParams.FLAG_SECURE
            )
        }
        pendingShortcut = intent?.getStringExtra("shortcut_type")
        if (!isTaskRoot && intent?.hasCategory(Intent.CATEGORY_LAUNCHER) == true && Intent.ACTION_MAIN == intent?.action) {
            finish()
            return
        }
        // Check install referrer on launch
        GoogleAdsReferrerHelper.checkReferrer(this)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        val shortcut = intent.getStringExtra("shortcut_type")
        if (!shortcut.isNullOrEmpty()) {
            shortcutChannel?.invokeMethod("onShortcutTapped", shortcut)
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        shortcutChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.aibirthdayphoto/shortcuts"
        )
        shortcutChannel?.setMethodCallHandler { call, result ->
            if (call.method == "getInitialShortcut") {
                result.success(pendingShortcut)
                pendingShortcut = null
            } else {
                result.notImplemented()
            }
        }

        // Direct share of a saved file to a specific app (Instagram / Facebook / WhatsApp).
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.aibirthdayphoto/social_share"
        ).setMethodCallHandler { call, result ->
            if (call.method == "shareToApp") {
                val path = call.argument<String>("path")
                val packages = call.argument<List<String>>("packages") ?: emptyList()
                val mime = call.argument<String>("mime") ?: "image/*"
                val text = call.argument<String>("text")
                result.success(shareFileToApp(path, packages, mime, text))
            } else {
                result.notImplemented()
            }
        }

        val pkgName = context.packageName

        // 1. Register Referrer Channels (both package-specific and generic)
        val referrerChannels = listOf("$pkgName/referrer", "flutter_getx_project_structure/referrer")
        for (channelName in referrerChannels) {
            MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName).setMethodCallHandler { call, result ->
                when (call.method) {
                    "isFromGoogleAds" -> {
                        result.success(GoogleAdsReferrerHelper.isFromGoogleAds(context))
                    }
                    "getAttributionType" -> {
                        result.success(GoogleAdsReferrerHelper.getAttributionType(context))
                    }
                    "checkReferrer" -> {
                        GoogleAdsReferrerHelper.checkReferrer(context) { type ->
                            result.success(type != GoogleAdsReferrerHelper.TYPE_ORGANIC)
                        }
                    }
                    "checkAttributionType" -> {
                        GoogleAdsReferrerHelper.checkReferrer(context) { type ->
                            result.success(type)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
        }

        // 2. Register Device Info Channels (both package-specific and generic)
        val deviceInfoChannels = listOf("$pkgName/device_info", "flutter_getx_project_structure/device_info")
        for (channelName in deviceInfoChannels) {
            MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName).setMethodCallHandler { call, result ->
                when (call.method) {
                    "getDeviceInfo" -> {
                        result.success(DeviceInfoHelper.getDeviceInfo(context))
                    }
                    else -> result.notImplemented()
                }
            }
        }

        // 3. Register All Google Mobile Ads Native Ad Factories
        GoogleMobileAdsPlugin.registerNativeAdFactory(
            flutterEngine,
            "nativeAd",
            NativeAdFactoryMedium(context)
        )
        GoogleMobileAdsPlugin.registerNativeAdFactory(
            flutterEngine,
            "listTileNativeAd",
            NativeAdFactorySmall(context)
        )
        GoogleMobileAdsPlugin.registerNativeAdFactory(
            flutterEngine,
            "nativeAdMain",
            NativeAdFactoryLarge(context)
        )
        GoogleMobileAdsPlugin.registerNativeAdFactory(
            flutterEngine,
            "nativeAdMediaSquare",
            NativeAdFactoryMediaSquare(context)
        )
        GoogleMobileAdsPlugin.registerNativeAdFactory(
            flutterEngine,
            "nativeAdExit",
            NativeAdFactoryExit(context)
        )
        GoogleMobileAdsPlugin.registerNativeAdFactory(
            flutterEngine,
            "splashFullNativeAd",
            NativeAdFactorySplashFull(context)
        )
        GoogleMobileAdsPlugin.registerNativeAdFactory(
            flutterEngine,
            "nativeAdSplashFull",
            NativeAdFactorySplashFull(context)
        )
        GoogleMobileAdsPlugin.registerNativeAdFactory(
            flutterEngine,
            "nativeAdLanguageLargeMedia",
            NativeAdFactoryLanguageLargeMedia(context)
        )
    }

    /**
     * Opens [packages] (first installed one wins) with the file attached.
     * Returns "ok", "not_installed" or "error".
     */
    private fun shareFileToApp(
        path: String?,
        packages: List<String>,
        mime: String,
        text: String?
    ): String {
        if (path.isNullOrEmpty()) return "error"
        val source = File(path)
        if (!source.exists()) return "error"
        val uri = try {
            // Saved creations live in app_flutter/ (Flutter documents dir),
            // which FileProvider can't expose. Copy into cache/ first.
            val shareDir = File(cacheDir, "social_share").apply { mkdirs() }
            shareDir.listFiles()?.forEach { it.delete() }
            val file = File(shareDir, source.name)
            source.copyTo(file, overwrite = true)
            FileProvider.getUriForFile(this, "$packageName.social_share_provider", file)
        } catch (e: Exception) {
            return "error"
        }
        for (target in packages) {
            val intent = Intent(Intent.ACTION_SEND).apply {
                type = mime
                setPackage(target)
                putExtra(Intent.EXTRA_STREAM, uri)
                if (!text.isNullOrEmpty()) putExtra(Intent.EXTRA_TEXT, text)
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            }
            try {
                startActivity(intent)
                return "ok"
            } catch (e: ActivityNotFoundException) {
                // Try the next package (e.g. WhatsApp Business).
            } catch (e: Exception) {
                return "error"
            }
        }
        return "not_installed"
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        // Unregister Google Mobile Ads native ad factories
        GoogleMobileAdsPlugin.unregisterNativeAdFactory(flutterEngine, "nativeAd")
        GoogleMobileAdsPlugin.unregisterNativeAdFactory(flutterEngine, "listTileNativeAd")
        GoogleMobileAdsPlugin.unregisterNativeAdFactory(flutterEngine, "nativeAdMain")
        GoogleMobileAdsPlugin.unregisterNativeAdFactory(flutterEngine, "nativeAdMediaSquare")
        GoogleMobileAdsPlugin.unregisterNativeAdFactory(flutterEngine, "nativeAdExit")
        GoogleMobileAdsPlugin.unregisterNativeAdFactory(flutterEngine, "splashFullNativeAd")
        GoogleMobileAdsPlugin.unregisterNativeAdFactory(flutterEngine, "nativeAdSplashFull")
        GoogleMobileAdsPlugin.unregisterNativeAdFactory(flutterEngine, "nativeAdLanguageLargeMedia")

        super.cleanUpFlutterEngine(flutterEngine)
    }
}

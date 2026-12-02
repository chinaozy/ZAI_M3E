package com.chinaozy.zai_m3e

import android.content.Intent
import android.os.Build
import android.os.Bundle
import android.view.KeyEvent
import android.view.WindowManager
import androidx.core.view.WindowCompat
import androidx.core.view.WindowInsetsCompat
import androidx.core.view.WindowInsetsControllerCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity: FlutterActivity() {
    private val volumeKeyChannelName = "zai_x/reader_volume_key"
    private val systemUiChannelName = "zai_x/reader_system_ui"
    private val deepLinkChannelName = "zai_x/deep_link"
    private var readerVolumeKeyEnabled = false
    private var readerVolumeKeyChannel: MethodChannel? = null
    private var deepLinkChannel: MethodChannel? = null
    private var pendingInitialLink: String? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        extractViewLink(intent)?.let { pendingInitialLink = it }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        extractViewLink(intent)?.let { link ->
            val channel = deepLinkChannel
            if (channel != null) {
                channel.invokeMethod("onLink", link)
            } else {
                pendingInitialLink = link
            }
        }
    }

    private fun extractViewLink(intent: Intent?): String? {
        if (intent?.action != Intent.ACTION_VIEW) {
            return null
        }
        val link = intent.dataString
        return if (link.isNullOrBlank()) null else link
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        readerVolumeKeyChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            volumeKeyChannelName
        ).also { channel ->
            channel.setMethodCallHandler { call, result ->
                when (call.method) {
                    "setEnabled" -> {
                        readerVolumeKeyEnabled = call.arguments as? Boolean ?: false
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
        }

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            systemUiChannelName
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "setStatusBarHidden" -> {
                    val hidden = call.arguments as? Boolean ?: false
                    setStatusBarHidden(hidden)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }

        deepLinkChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            deepLinkChannelName
        ).also { channel ->
            channel.setMethodCallHandler { call, result ->
                when (call.method) {
                    "getInitialLink" -> {
                        val link = pendingInitialLink
                        pendingInitialLink = null
                        result.success(link)
                    }
                    else -> result.notImplemented()
                }
            }
        }
    }

    private fun setStatusBarHidden(hidden: Boolean) {
        // Keep edge-to-edge layout and avoid deprecated setSystemUiVisibility / HIDE_NAVIGATION,
        // which causes OEM display managers to throttle LTPO refresh rate or degrade composition.
        WindowCompat.setDecorFitsSystemWindows(window, false)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            val attrs = window.attributes
            if (attrs.layoutInDisplayCutoutMode !=
                WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_SHORT_EDGES
            ) {
                attrs.layoutInDisplayCutoutMode =
                    WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_SHORT_EDGES
                window.attributes = attrs
            }
        }
        val controller = WindowCompat.getInsetsController(window, window.decorView)
        controller.systemBarsBehavior =
            WindowInsetsControllerCompat.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE
        if (hidden) {
            controller.hide(WindowInsetsCompat.Type.statusBars())
        } else {
            controller.show(WindowInsetsCompat.Type.statusBars())
        }
    }

    override fun onKeyUp(keyCode: Int, event: KeyEvent?): Boolean {
        if (readerVolumeKeyEnabled) {
            when (keyCode) {
                KeyEvent.KEYCODE_VOLUME_UP -> {
                    readerVolumeKeyChannel?.invokeMethod("volumeUp", null)
                    return true
                }
                KeyEvent.KEYCODE_VOLUME_DOWN -> {
                    readerVolumeKeyChannel?.invokeMethod("volumeDown", null)
                    return true
                }
            }
        }
        return super.onKeyUp(keyCode, event)
    }

    override fun onKeyDown(keyCode: Int, event: KeyEvent?): Boolean {
        if (readerVolumeKeyEnabled &&
            (keyCode == KeyEvent.KEYCODE_VOLUME_UP ||
                keyCode == KeyEvent.KEYCODE_VOLUME_DOWN)
        ) {
            return true
        }
        return super.onKeyDown(keyCode, event)
    }
}

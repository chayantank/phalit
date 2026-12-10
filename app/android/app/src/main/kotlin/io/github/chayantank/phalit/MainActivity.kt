package io.github.chayantank.phalit

import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/// Quick intake (lib/platform/intake.dart): text shared to the app and the launcher shortcuts reach Flutter as
/// {kind: "share" | "shortcut", value}. The launch intent waits until Flutter asks ("initial"); later ones are sent.
class MainActivity : FlutterActivity() {
    private var channel: MethodChannel? = null
    private var pending: Map<String, String>? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        pending = intake(intent)
        channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "phalit/intake").apply {
            setMethodCallHandler { call, result ->
                if (call.method == "initial") {
                    result.success(pending)
                    pending = null
                } else {
                    result.notImplemented()
                }
            }
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        intake(intent)?.let { channel?.invokeMethod("intake", it) }
    }

    private fun intake(i: Intent?): Map<String, String>? = when (i?.action) {
        Intent.ACTION_SEND -> i?.getStringExtra(Intent.EXTRA_TEXT)?.let { mapOf("kind" to "share", "value" to it) }
        "$packageName.NEW_CHART" -> mapOf("kind" to "shortcut", "value" to "new")
        "$packageName.HORARY" -> mapOf("kind" to "shortcut", "value" to "horary")
        else -> null
    }
}

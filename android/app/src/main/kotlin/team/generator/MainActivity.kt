package team.generator

import android.content.Intent
import android.net.Uri
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channelName = "team.generator/local"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "readSaved" -> {
                        val prefs = getSharedPreferences("saved_groups", MODE_PRIVATE)
                        result.success(prefs.getString("groups", "[]"))
                    }
                    "writeSaved" -> {
                        val value = call.arguments as? String
                        if (value == null) {
                            result.error("INVALID_DATA", "Expected JSON string", null)
                        } else {
                            val prefs = getSharedPreferences("saved_groups", MODE_PRIVATE)
                            if (prefs.edit().putString("groups", value).commit()) {
                                result.success(null)
                            } else {
                                result.error("SAVE_FAILED", "Could not save groups", null)
                            }
                        }
                    }
                    "shareText" -> {
                        val value = call.arguments as? String
                        if (value.isNullOrBlank()) {
                            result.error("INVALID_DATA", "Nothing to share", null)
                        } else {
                            val intent = Intent(Intent.ACTION_SEND).apply {
                                type = "text/plain"
                                putExtra(Intent.EXTRA_TEXT, value)
                            }
                            startActivity(Intent.createChooser(intent, "Share teams"))
                            result.success(null)
                        }
                    }
                    "openUrl" -> {
                        val value = call.arguments as? String
                        val uri = value?.let(Uri::parse)
                        if (uri == null || uri.scheme !in listOf("https", "mailto", "tel", "geo")) {
                            result.error("INVALID_URL", "Unsupported link", null)
                        } else {
                            try {
                                startActivity(Intent(Intent.ACTION_VIEW, uri))
                                result.success(null)
                            } catch (e: Exception) {
                                result.error("NO_APP", "No app can open this link", null)
                            }
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }
}

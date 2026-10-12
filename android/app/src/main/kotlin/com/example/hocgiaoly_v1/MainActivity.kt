package com.example.hocgiaoly_v1

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Kênh cập nhật widget "Lời Chúa hôm nay" (#81). Dữ liệu chỉ lưu trong máy.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, VerseWidgetProvider.CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "update" -> {
                        VerseWidgetProvider.save(
                            applicationContext,
                            call.argument<String>("verse"),
                            call.argument<String>("ref"),
                            call.argument<String>("title"),
                        )
                        VerseWidgetProvider.updateAll(applicationContext)
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }
    }
}

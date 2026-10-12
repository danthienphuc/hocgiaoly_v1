package com.csavietnam.hocgiaoly

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews

/**
 * Widget "Lời Chúa hôm nay" (#81) — không dùng gói ngoài.
 *
 * Đọc dữ liệu từ SharedPreferences riêng ("HocGiaoLyWidget", do MainActivity ghi qua MethodChannel),
 * dự phòng bằng "FlutterSharedPreferences" (khoá "flutter.widget_*" của gói shared_preferences).
 * Chạm vào widget là mở app.
 */
class VerseWidgetProvider : AppWidgetProvider() {

    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray) {
        val views = buildViews(context)
        for (id in appWidgetIds) {
            appWidgetManager.updateAppWidget(id, views)
        }
    }

    companion object {
        const val CHANNEL = "hocgiaoly/widget"
        private const val PREFS = "HocGiaoLyWidget"
        private const val FLUTTER_PREFS = "FlutterSharedPreferences"

        fun save(context: Context, verse: String?, ref: String?, title: String?) {
            context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
                .edit()
                .putString("verse", verse)
                .putString("ref", ref)
                .putString("title", title)
                .apply()
        }

        fun updateAll(context: Context) {
            val manager = AppWidgetManager.getInstance(context) ?: return
            val ids = manager.getAppWidgetIds(ComponentName(context, VerseWidgetProvider::class.java))
            if (ids == null || ids.isEmpty()) return
            val views = buildViews(context)
            for (id in ids) {
                manager.updateAppWidget(id, views)
            }
        }

        private fun read(context: Context, key: String): String? {
            val own = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).getString(key, null)
            if (!own.isNullOrBlank()) return own
            return try {
                context.getSharedPreferences(FLUTTER_PREFS, Context.MODE_PRIVATE)
                    .getString("flutter.widget_$key", null)
                    ?.takeIf { it.isNotBlank() }
            } catch (e: ClassCastException) {
                null
            }
        }

        private fun buildViews(context: Context): RemoteViews {
            val verse = read(context, "verse")
            val ref = read(context, "ref")
            val title = read(context, "title")

            val views = RemoteViews(context.packageName, R.layout.verse_widget)
            views.setTextViewText(R.id.widget_title, "\uD83D\uDCD6 " + (title ?: context.getString(R.string.widget_title_default)))
            views.setTextViewText(
                R.id.widget_verse,
                "“" + (verse ?: context.getString(R.string.widget_default_verse)) + "”",
            )
            views.setTextViewText(R.id.widget_ref, if (verse == null) context.getString(R.string.widget_default_ref) else (ref ?: ""))

            val launch = context.packageManager.getLaunchIntentForPackage(context.packageName)
                ?: Intent(context, MainActivity::class.java)
            launch.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_RESET_TASK_IF_NEEDED)
            val pending = PendingIntent.getActivity(
                context,
                0,
                launch,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            views.setOnClickPendingIntent(R.id.widget_root, pending)
            return views
        }
    }
}

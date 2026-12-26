package com.salahpath.app.salah_path

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews
import java.util.Calendar

/** The "now" card on the home screen: one tap back into this hour's adhkar. */
class NowWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        ids.forEach { manager.updateAppWidget(it, views(context)) }
    }

    companion object {
        fun refresh(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(ComponentName(context, NowWidget::class.java))
            ids.forEach { manager.updateAppWidget(it, views(context)) }
        }

        private fun views(context: Context): RemoteViews {
            val hour = Calendar.getInstance().get(Calendar.HOUR_OF_DAY)
            val (category, label, title) = when (hour) {
                in 3..14 -> Triple(1, "وقت الصبح", context.getString(R.string.morning))
                in 15..20 -> Triple(2, "وقت المسا", context.getString(R.string.evening))
                else -> Triple(11, "قبل ما تنام", context.getString(R.string.sleep))
            }
            val (done, total) = State.progress(context, category)
            val finished = total > 0 && done >= total
            return RemoteViews(context.packageName, R.layout.widget_now).apply {
                setTextViewText(R.id.widget_label, label)
                setTextViewText(R.id.widget_title, title)
                setProgressBar(R.id.widget_progress, total.coerceAtLeast(1), done, false)
                setTextViewText(
                    R.id.widget_count,
                    when {
                        finished -> "خلصتها النهارده ✓"
                        total > 0 -> "${State.arabic(done)} من ${State.arabic(total)}"
                        else -> ""
                    },
                )
                setTextViewText(R.id.widget_action, if (finished) "افتح" else if (done > 0) "كمّل" else "ابدأ")
                val open = PendingIntent.getActivity(
                    context, 100 + category, MainActivity.open(context, category),
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
                )
                setOnClickPendingIntent(R.id.widget_root, open)
            }
        }
    }
}

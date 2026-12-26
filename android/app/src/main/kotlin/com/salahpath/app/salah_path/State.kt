package com.salahpath.app.salah_path

import android.content.Context
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Locale

/** What the widget and the reminders need to know, pushed by the app. */
object State {
    fun prefs(context: Context) = context.getSharedPreferences("native", Context.MODE_PRIVATE)

    /** Same rule as the app: an adhkar day starts at 3am. */
    fun today(): String {
        val c = Calendar.getInstance().apply { add(Calendar.HOUR_OF_DAY, -3) }
        return SimpleDateFormat("yyyy-MM-dd", Locale.US).format(c.time)
    }

    /** (done, total) for a category, zero done if it was on another day. */
    fun progress(context: Context, category: Int): Pair<Int, Int> {
        val p = prefs(context)
        val total = p.getInt("total_$category", 0)
        val done = if (p.getString("day", "") == today()) p.getInt("done_$category", 0) else 0
        return done to total
    }

    fun finished(context: Context, category: Int): Boolean {
        val (done, total) = progress(context, category)
        return total > 0 && done >= total
    }

    fun arabic(n: Int): String = n.toString().map { '\u0660' + (it - '0') }.joinToString("")
}

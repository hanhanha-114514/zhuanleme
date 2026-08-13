package com.zhuanleme.zhuanleme

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.os.SystemClock
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider

class SalaryWidgetCompactProvider : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        appWidgetIds.forEach { widgetId ->
            val statusCode = widgetData.getString("work_status_code", null) ?: ""
            val endEpoch = widgetData.getLong("work_end_epoch", 0L)
            val remaining = endEpoch - System.currentTimeMillis()
            val progress = widgetData.getInt("today_progress", 0).coerceIn(0, 100)
            val petMood = widgetData.getString("pet_mood", null) ?: when {
                statusCode == "working" && remaining in 1..300_000L -> "almostDone"
                else -> statusCode
            }

            val views = RemoteViews(context.packageName, R.layout.salary_widget_compact).apply {
                val launchIntent = HomeWidgetLaunchIntent.getActivity(
                    context,
                    MainActivity::class.java,
                )
                setOnClickPendingIntent(R.id.widget_compact_container, launchIntent)
                setTextViewText(
                    R.id.widget_compact_income,
                    widgetData.getString("today_income", null) ?: "¥0.00",
                )
                setTextViewText(
                    R.id.widget_compact_status,
                    widgetData.getString("work_status", null) ?: "等待设置",
                )
                setTextViewText(
                    R.id.widget_compact_date,
                    "${widgetData.getString("date_label", null) ?: "打开应用同步"} · 今日已赚",
                )
                setTextViewText(
                    R.id.widget_compact_progress_label,
                    widgetData.getString("today_progress_label", null) ?: "$progress%",
                )
                setProgressBar(R.id.widget_compact_progress, 100, progress, false)
                setImageViewResource(
                    R.id.widget_compact_pet,
                    salaryPetDrawable(petMood),
                )

                if (remaining > 0L && statusCode != "restDay" && statusCode != "afterWork") {
                    setViewVisibility(R.id.widget_compact_countdown, View.VISIBLE)
                    setViewVisibility(R.id.widget_compact_done, View.GONE)
                    setChronometer(
                        R.id.widget_compact_countdown,
                        SystemClock.elapsedRealtime() + remaining,
                        null,
                        true,
                    )
                    setChronometerCountDown(R.id.widget_compact_countdown, true)
                } else {
                    setViewVisibility(R.id.widget_compact_countdown, View.GONE)
                    setViewVisibility(R.id.widget_compact_done, View.VISIBLE)
                    setTextViewText(
                        R.id.widget_compact_done,
                        when (statusCode) {
                            "restDay" -> "今天休息"
                            "afterWork" -> "今天赚够啦"
                            else -> "打开应用同步"
                        },
                    )
                }
            }
            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }
}

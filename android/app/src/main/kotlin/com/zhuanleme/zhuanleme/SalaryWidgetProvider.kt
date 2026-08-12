package com.zhuanleme.zhuanleme

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.os.SystemClock
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider

class SalaryWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        appWidgetIds.forEach { widgetId ->
            val views = RemoteViews(context.packageName, R.layout.salary_widget).apply {
                val launchIntent = HomeWidgetLaunchIntent.getActivity(
                    context,
                    MainActivity::class.java,
                )
                setOnClickPendingIntent(R.id.widget_container, launchIntent)

                val income = widgetData.getString("today_income", null) ?: "¥0.00"
                val monthIncome = widgetData.getString("month_income", null) ?: "¥0.00"
                val status = widgetData.getString("work_status", null) ?: "等待设置"
                val statusCode = widgetData.getString("work_status_code", null) ?: ""
                val dateLabel = widgetData.getString("date_label", null) ?: "打开应用同步"
                val progress = widgetData.getInt("today_progress", 0).coerceIn(0, 100)
                val endEpoch = widgetData.getLong("work_end_epoch", 0L)
                val remaining = endEpoch - System.currentTimeMillis()
                val petMood = widgetData.getString("pet_mood", null) ?: when {
                    statusCode == "working" && remaining in 1..300_000L -> "almostDone"
                    else -> statusCode
                }
                setTextViewText(R.id.widget_income, income)
                setTextViewText(R.id.widget_month_income, monthIncome)
                setTextViewText(R.id.widget_status, status)
                setTextViewText(R.id.widget_date, dateLabel)
                setTextViewText(
                    R.id.widget_progress_label,
                    widgetData.getString("today_progress_label", null) ?: "$progress%",
                )
                setTextViewText(
                    R.id.widget_remaining_work,
                    widgetData.getString("remaining_work_days", null) ?: "0天",
                )
                setTextViewText(
                    R.id.widget_remaining_rest,
                    widgetData.getString("remaining_rest_days", null) ?: "0天",
                )
                setProgressBar(R.id.widget_progress, 100, progress, false)
                setImageViewResource(
                    R.id.widget_pet,
                    when (petMood) {
                        "beforeWork" -> R.drawable.widget_pet_before_work
                        "almostDone" -> R.drawable.widget_pet_almost_done
                        "breakTime" -> R.drawable.widget_pet_break_time
                        "afterWork" -> R.drawable.widget_pet_after_work
                        "restDay" -> R.drawable.widget_pet_rest_day
                        else -> R.drawable.widget_pet_working
                    },
                )

                if (remaining > 0L && statusCode != "restDay" && statusCode != "afterWork") {
                    setViewVisibility(R.id.widget_countdown, View.VISIBLE)
                    setViewVisibility(R.id.widget_done, View.GONE)
                    setChronometer(
                        R.id.widget_countdown,
                        SystemClock.elapsedRealtime() + remaining,
                        null,
                        true,
                    )
                    setChronometerCountDown(R.id.widget_countdown, true)
                } else {
                    setViewVisibility(R.id.widget_countdown, View.GONE)
                    setViewVisibility(R.id.widget_done, View.VISIBLE)
                    setTextViewText(
                        R.id.widget_done,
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

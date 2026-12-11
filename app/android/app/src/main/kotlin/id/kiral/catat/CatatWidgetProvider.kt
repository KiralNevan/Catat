package id.kiral.catat

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.net.Uri
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider

class CatatWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        appWidgetIds.forEach { widgetId ->
            val views = RemoteViews(context.packageName, R.layout.catat_widget).apply {
                val total = widgetData.getString("widget_total", null)
                if (total.isNullOrBlank()) {
                    setViewVisibility(R.id.widget_total, View.GONE)
                } else {
                    setTextViewText(R.id.widget_total, total)
                    setViewVisibility(R.id.widget_total, View.VISIBLE)
                }

                val captureIntent = HomeWidgetLaunchIntent.getActivity(
                    context,
                    MainActivity::class.java,
                    Uri.parse("bilangaja://capture"),
                )
                setOnClickPendingIntent(R.id.widget_container, captureIntent)

                val voiceIntent = HomeWidgetLaunchIntent.getActivity(
                    context,
                    MainActivity::class.java,
                    Uri.parse("bilangaja://capture?mode=voice"),
                )
                setOnClickPendingIntent(R.id.widget_mic, voiceIntent)
            }
            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }
}

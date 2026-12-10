package com.example.drift

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetPlugin
import es.antonborri.home_widget.HomeWidgetProvider

/**
 * The home-screen widget: today's habits, and whether each is done.
 *
 * A [HomeWidgetProvider] subclass rather than a plain AppWidgetProvider, so the data
 * comes from the same SharedPreferences the Dart side writes with `saveWidgetData`.
 * Nothing is queried natively: the app has already computed "what is due today" using
 * the same rules the list uses, and re-deriving it here would be a second
 * implementation to keep in step.
 */
class HabitWidgetProvider : HomeWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        appWidgetIds.forEach { widgetId ->
            val views = RemoteViews(context.packageName, R.layout.habit_widget)

            // Null means the app has never written anything — a first launch before
            // any habit exists. Show a prompt rather than an empty frame.
            val title = widgetData.getString("widget_title", null)
            if (title.isNullOrEmpty()) {
                views.setTextViewText(R.id.widget_title, context.getString(R.string.app_name))
                views.setTextViewText(R.id.widget_empty, "No habits yet")
                views.setViewVisibility(R.id.widget_empty, View.VISIBLE)
                views.setViewVisibility(R.id.widget_rows, View.GONE)
            } else {
                views.setTextViewText(R.id.widget_title, title)
                views.setViewVisibility(R.id.widget_empty, View.GONE)
                views.setViewVisibility(R.id.widget_rows, View.VISIBLE)

                // Up to five rows; more than that is unreadable at widget size.
                data class Slot(val row: Int, val text: Int, val check: Int, val index: Int)

                val slots = listOf(
                    Slot(R.id.widget_row_1, R.id.widget_row_1_text, R.id.widget_row_1_check, 1),
                    Slot(R.id.widget_row_2, R.id.widget_row_2_text, R.id.widget_row_2_check, 2),
                    Slot(R.id.widget_row_3, R.id.widget_row_3_text, R.id.widget_row_3_check, 3),
                    Slot(R.id.widget_row_4, R.id.widget_row_4_text, R.id.widget_row_4_check, 4),
                    Slot(R.id.widget_row_5, R.id.widget_row_5_text, R.id.widget_row_5_check, 5),
                )
                slots.forEach { slot ->
                    val name = widgetData.getString("widget_habit_${slot.index}_name", null)
                    if (name.isNullOrEmpty()) {
                        views.setViewVisibility(slot.row, View.GONE)
                    } else {
                        val done = widgetData.getBoolean("widget_habit_${slot.index}_done", false)
                        views.setViewVisibility(slot.row, View.VISIBLE)
                        // Text on the TextView, visibility on the row: setting text on a
                        // LinearLayout throws at runtime.
                        views.setTextViewText(slot.text, name)
                        views.setTextViewText(slot.check, if (done) "\u2713" else "\u00B7")
                    }
                }
            }

            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }
}

package com.example.drift

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetProvider

/**
 * Row ids, one entry per slot. A list rather than five copies of the same block: the
 * widget shows at most [SLOT_COUNT] habits and the loop is the whole point.
 *
 * (A local `data class` would have been tidier than three parallel arrays, but Kotlin
 * does not allow a `data class` declared inside a function.)
 */
private val ROW_IDS = intArrayOf(
    R.id.widget_row_1,
    R.id.widget_row_2,
    R.id.widget_row_3,
    R.id.widget_row_4,
    R.id.widget_row_5,
)

private val ROW_TEXT_IDS = intArrayOf(
    R.id.widget_row_1_text,
    R.id.widget_row_2_text,
    R.id.widget_row_3_text,
    R.id.widget_row_4_text,
    R.id.widget_row_5_text,
)

private val ROW_CHECK_IDS = intArrayOf(
    R.id.widget_row_1_check,
    R.id.widget_row_2_check,
    R.id.widget_row_3_check,
    R.id.widget_row_4_check,
    R.id.widget_row_5_check,
)

private const val SLOT_COUNT = 5

/**
 * The home-screen widget: today's habits, and whether each is done.
 *
 * A [HomeWidgetProvider] subclass rather than a plain AppWidgetProvider, so the data
 * comes from the same SharedPreferences the Dart side writes with `saveWidgetData`.
 * Nothing is queried natively: the app has already decided what is due today using the
 * same rules the list uses, and re-deriving it here would be a second implementation
 * to keep in step.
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

            // Empty means the app has never written anything — a first launch before
            // any habit exists. Say so rather than render an empty frame.
            val title = widgetData.getString("widget_title", null)
            if (title.isNullOrEmpty()) {
                views.setTextViewText(R.id.widget_title, context.getString(R.string.app_name))
                views.setTextViewText(
                    R.id.widget_empty,
                    context.getString(R.string.widget_no_habits),
                )
                views.setViewVisibility(R.id.widget_empty, View.VISIBLE)
                views.setViewVisibility(R.id.widget_rows, View.GONE)
            } else {
                views.setTextViewText(R.id.widget_title, title)
                views.setViewVisibility(R.id.widget_empty, View.GONE)
                views.setViewVisibility(R.id.widget_rows, View.VISIBLE)

                for (index in 0 until SLOT_COUNT) {
                    val slot = index + 1
                    val name = widgetData.getString("widget_habit_${slot}_name", null)
                    if (name.isNullOrEmpty()) {
                        views.setViewVisibility(ROW_IDS[index], View.GONE)
                    } else {
                        val done = widgetData.getBoolean("widget_habit_${slot}_done", false)
                        views.setViewVisibility(ROW_IDS[index], View.VISIBLE)
                        // Text on the TextView, visibility on the row: setting text on a
                        // LinearLayout throws at runtime.
                        views.setTextViewText(ROW_TEXT_IDS[index], name)
                        views.setTextViewText(
                            ROW_CHECK_IDS[index],
                            if (done) "\u2713" else "\u00B7",
                        )
                    }
                }
            }

            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }
}

package burrr.ahsan.dpdns.org.quickaddwidget

import android.content.Context
import android.content.SharedPreferences

/** Persists per-widget state between widget broadcasts and process restarts. */
internal class QuickAddWidgetStore(context: Context) {
    private val preferences: SharedPreferences =
        context.applicationContext.getSharedPreferences(PREFERENCES_NAME, Context.MODE_PRIVATE)

    fun read(widgetId: Int): QuickAddWidgetState {
        return QuickAddWidgetState(
            digits = preferences.getString(digitsKey(widgetId), "") ?: "",
            status = QuickAddWidgetStatus.fromStorage(preferences.getString(statusKey(widgetId), null)),
            busyAtMillis = preferences.getLong(busyKey(widgetId), 0L),
        )
    }

    fun write(widgetId: Int, state: QuickAddWidgetState) {
        preferences.edit()
            .putString(digitsKey(widgetId), state.digits)
            .putString(statusKey(widgetId), state.status.storageValue)
            .putLong(busyKey(widgetId), state.busyAtMillis)
            .apply()
    }

    fun delete(widgetId: Int) {
        preferences.edit()
            .remove(digitsKey(widgetId))
            .remove(statusKey(widgetId))
            .remove(busyKey(widgetId))
            .apply()
    }

    private fun digitsKey(widgetId: Int) = "digits_$widgetId"

    private fun statusKey(widgetId: Int) = "status_$widgetId"

    private fun busyKey(widgetId: Int) = "busy_at_$widgetId"

    companion object {
        private const val PREFERENCES_NAME = "quick_add_widget_state"
    }
}

package burrr.ahsan.dpdns.org.quickaddwidget

import android.content.Context
import android.content.SharedPreferences

/** Persists per-widget state between widget broadcasts and process restarts. */
internal class QuickAddWidgetStore(context: Context) {
    private val preferences: SharedPreferences =
        context.applicationContext.getSharedPreferences(PREFERENCES_NAME, Context.MODE_PRIVATE)

    fun read(widgetId: Int): QuickAddWidgetState {
        return QuickAddWidgetState(
            pendingAmount = preferences.getInt(pendingAmountKey(widgetId), 0),
            status = QuickAddWidgetStatus.fromStorage(preferences.getString(statusKey(widgetId), null)),
            busyAtMillis = preferences.getLong(busyKey(widgetId), 0L),
            lastSavedAmount = preferences.getInt(lastAmountKey(widgetId), 0),
        )
    }

    fun write(widgetId: Int, state: QuickAddWidgetState) {
        preferences.edit()
            .remove(LEGACY_DIGITS_PREFIX + widgetId)
            .putInt(pendingAmountKey(widgetId), state.pendingAmount)
            .putString(statusKey(widgetId), state.status.storageValue)
            .putLong(busyKey(widgetId), state.busyAtMillis)
            .putInt(lastAmountKey(widgetId), state.lastSavedAmount)
            .apply()
    }

    fun delete(widgetId: Int) {
        preferences.edit()
            .remove(LEGACY_DIGITS_PREFIX + widgetId)
            .remove(pendingAmountKey(widgetId))
            .remove(statusKey(widgetId))
            .remove(busyKey(widgetId))
            .remove(lastAmountKey(widgetId))
            .apply()
    }

    private fun pendingAmountKey(widgetId: Int) = "pending_amount_$widgetId"

    private fun statusKey(widgetId: Int) = "status_$widgetId"

    private fun busyKey(widgetId: Int) = "busy_at_$widgetId"

    private fun lastAmountKey(widgetId: Int) = "last_amount_$widgetId"

    companion object {
        private const val PREFERENCES_NAME = "quick_add_widget_state"
        private const val LEGACY_DIGITS_PREFIX = "digits_"
    }
}

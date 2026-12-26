package burrr.ahsan.dpdns.org.quickaddwidget

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.content.Intent
import android.os.Bundle

/**
 * Home screen quick-add widget.
 *
 * Digit and backspace taps are handled here natively and redraw the widget
 * immediately. The `+` button starts a headless Flutter engine that saves the
 * entry through the app's regular use case and database; the app UI never opens.
 */
class QuickAddWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
    ) {
        val appContext = context.applicationContext
        val store = QuickAddWidgetStore(appContext)
        val now = System.currentTimeMillis()

        appWidgetIds.forEach { widgetId ->
            val stored = store.read(widgetId)
            val state = if (
                stored.status == QuickAddWidgetStatus.SAVING &&
                !stored.isBusy(now)
            ) {
                stored.copy(
                    status = QuickAddWidgetStatus.ERROR,
                    busyAtMillis = 0L,
                ).also { store.write(widgetId, it) }
            } else {
                stored
            }
            appWidgetManager.updateAppWidget(
                widgetId,
                QuickAddWidgetRenderer.render(appContext, widgetId, state),
            )
        }
    }

    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: Bundle,
    ) {
        val appContext = context.applicationContext
        val state = QuickAddWidgetStore(appContext).read(appWidgetId)
        appWidgetManager.updateAppWidget(
            appWidgetId,
            QuickAddWidgetRenderer.render(appContext, appWidgetId, state),
        )
    }

    override fun onDeleted(context: Context, appWidgetIds: IntArray) {
        val appContext = context.applicationContext
        val store = QuickAddWidgetStore(appContext)
        appWidgetIds.forEach { widgetId ->
            QuickAddWidgetSaver.cancel(widgetId)
            store.delete(widgetId)
        }
    }

    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            QuickAddWidgetRenderer.ACTION_DIGIT -> handleDigit(context, intent)
            QuickAddWidgetRenderer.ACTION_DOUBLE_ZERO ->
                updateFromTap(context, intent) { it.appendDoubleZero() }

            QuickAddWidgetRenderer.ACTION_BACKSPACE ->
                updateFromTap(context, intent) { it.removeLastDigit() }

            QuickAddWidgetRenderer.ACTION_SAVE -> handleSave(context, intent)
            else -> super.onReceive(context, intent)
        }
    }

    private fun handleDigit(context: Context, intent: Intent) {
        val digit = intent.getIntExtra(QuickAddWidgetRenderer.EXTRA_DIGIT, -1)
        if (digit !in 0..9) {
            return
        }
        updateFromTap(context, intent) { it.appendDigit(digit) }
    }

    private fun updateFromTap(
        context: Context,
        intent: Intent,
        transform: (QuickAddWidgetState) -> QuickAddWidgetState,
    ) {
        val widgetId = intent.widgetIdOrNull() ?: return
        val appContext = context.applicationContext
        val store = QuickAddWidgetStore(appContext)
        val state = store.read(widgetId)

        // Taps are ignored while a save is in flight.
        if (state.isBusy(System.currentTimeMillis())) {
            return
        }

        val updated = transform(state).copy(busyAtMillis = 0L)
        store.write(widgetId, updated)
        updateWidget(appContext, widgetId, updated)
    }

    private fun handleSave(context: Context, intent: Intent) {
        val widgetId = intent.widgetIdOrNull() ?: return
        val pendingResult = goAsync()
        QuickAddWidgetSaver.save(context.applicationContext, widgetId, pendingResult)
    }

    private fun Intent.widgetIdOrNull(): Int? {
        val widgetId = getIntExtra(
            QuickAddWidgetRenderer.EXTRA_WIDGET_ID,
            AppWidgetManager.INVALID_APPWIDGET_ID,
        )
        return widgetId.takeIf { it != AppWidgetManager.INVALID_APPWIDGET_ID }
    }

    companion object {
        internal fun updateWidget(
            context: Context,
            widgetId: Int,
            state: QuickAddWidgetState,
        ) {
            val manager = AppWidgetManager.getInstance(context)
            manager.updateAppWidget(
                widgetId,
                QuickAddWidgetRenderer.render(context, widgetId, state),
            )
        }
    }
}

package burrr.ahsan.dpdns.org.quickaddwidget

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.widget.RemoteViews
import androidx.core.content.ContextCompat
import burrr.ahsan.dpdns.org.R
import java.text.NumberFormat

/** Builds the RemoteViews for one quick-add widget instance. */
internal object QuickAddWidgetRenderer {
    const val ACTION_ADD_AMOUNT = "burrr.ahsan.dpdns.org.action.QUICK_ADD_CHIP"
    const val ACTION_CLEAR = "burrr.ahsan.dpdns.org.action.QUICK_ADD_CLEAR"
    const val ACTION_SAVE = "burrr.ahsan.dpdns.org.action.QUICK_ADD_SAVE"
    const val EXTRA_WIDGET_ID = "widget_id"
    const val EXTRA_AMOUNT = "amount"

    private const val REQUEST_CODE_STRIDE = 32
    private const val REQUEST_CLEAR = 5
    private const val REQUEST_SAVE = 6

    /** Widgets narrower than this (2 home-screen columns) use the 2-column layout. */
    private const val COMPACT_WIDTH_THRESHOLD_DP = 220

    /** Quick-add amounts, matching the chips in the app's New entry sheet. */
    private val chipViews = listOf(
        R.id.quick_add_amount_1000 to 1000,
        R.id.quick_add_amount_500 to 500,
        R.id.quick_add_amount_200 to 200,
        R.id.quick_add_amount_100 to 100,
        R.id.quick_add_amount_50 to 50,
    )

    fun render(context: Context, widgetId: Int, state: QuickAddWidgetState): RemoteViews {
        val layoutId = if (isCompact(context, widgetId)) {
            R.layout.quick_add_widget_compact
        } else {
            R.layout.quick_add_widget
        }
        val views = RemoteViews(context.packageName, layoutId)
        val formattedAmount = NumberFormat.getIntegerInstance().format(state.pendingAmount)
        views.setTextViewText(
            R.id.quick_add_amount,
            context.getString(R.string.quick_add_widget_amount_format, formattedAmount),
        )
        applyStatus(context, views, state)

        chipViews.forEachIndexed { index, (viewId, amount) ->
            views.setOnClickPendingIntent(
                viewId,
                actionIntent(context, widgetId, ACTION_ADD_AMOUNT, index, amount),
            )
        }
        views.setOnClickPendingIntent(
            R.id.quick_add_clear,
            actionIntent(context, widgetId, ACTION_CLEAR, REQUEST_CLEAR),
        )
        views.setOnClickPendingIntent(
            R.id.quick_add_save,
            actionIntent(context, widgetId, ACTION_SAVE, REQUEST_SAVE),
        )
        return views
    }

    private fun isCompact(context: Context, widgetId: Int): Boolean {
        val options = AppWidgetManager.getInstance(context).getAppWidgetOptions(widgetId)
        val widthDp = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 0)
        return widthDp in 1 until COMPACT_WIDTH_THRESHOLD_DP
    }

    private fun applyStatus(
        context: Context,
        views: RemoteViews,
        state: QuickAddWidgetState,
    ) {
        when (state.status) {
            QuickAddWidgetStatus.NONE -> views.setTextViewText(R.id.quick_add_status, "")

            QuickAddWidgetStatus.SAVING -> {
                views.setTextViewText(
                    R.id.quick_add_status,
                    context.getString(R.string.quick_add_widget_saving),
                )
                views.setTextColor(
                    R.id.quick_add_status,
                    ContextCompat.getColor(context, R.color.widget_muted),
                )
            }

            QuickAddWidgetStatus.SAVED -> {
                val text = if (state.lastSavedAmount > 0) {
                    val formatted = NumberFormat.getIntegerInstance().format(state.lastSavedAmount)
                    context.getString(R.string.quick_add_widget_saved_amount, formatted)
                } else {
                    context.getString(R.string.quick_add_widget_saved)
                }
                views.setTextViewText(R.id.quick_add_status, text)
                views.setTextColor(
                    R.id.quick_add_status,
                    ContextCompat.getColor(context, R.color.widget_saved),
                )
            }

            QuickAddWidgetStatus.ERROR -> {
                views.setTextViewText(
                    R.id.quick_add_status,
                    context.getString(R.string.quick_add_widget_save_failed),
                )
                views.setTextColor(
                    R.id.quick_add_status,
                    ContextCompat.getColor(context, R.color.widget_error),
                )
            }
        }
    }

    private fun actionIntent(
        context: Context,
        widgetId: Int,
        action: String,
        requestCode: Int,
        amount: Int? = null,
    ): PendingIntent {
        val intent = Intent(context, QuickAddWidgetProvider::class.java).apply {
            this.action = action
            data = Uri.parse("burrr://quick-add-widget/$widgetId/$requestCode")
            putExtra(EXTRA_WIDGET_ID, widgetId)
            if (amount != null) {
                putExtra(EXTRA_AMOUNT, amount)
            }
        }
        val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        } else {
            PendingIntent.FLAG_UPDATE_CURRENT
        }
        return PendingIntent.getBroadcast(
            context,
            widgetId * REQUEST_CODE_STRIDE + requestCode,
            intent,
            flags,
        )
    }
}

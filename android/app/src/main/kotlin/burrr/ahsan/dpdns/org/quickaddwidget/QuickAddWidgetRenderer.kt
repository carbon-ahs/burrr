package burrr.ahsan.dpdns.org.quickaddwidget

import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.widget.RemoteViews
import androidx.core.content.ContextCompat
import burrr.ahsan.dpdns.org.R

/** Builds the RemoteViews for one quick-add widget instance. */
internal object QuickAddWidgetRenderer {
    const val ACTION_DIGIT = "burrr.ahsan.dpdns.org.action.QUICK_ADD_DIGIT"
    const val ACTION_DOUBLE_ZERO = "burrr.ahsan.dpdns.org.action.QUICK_ADD_DOUBLE_ZERO"
    const val ACTION_BACKSPACE = "burrr.ahsan.dpdns.org.action.QUICK_ADD_BACKSPACE"
    const val ACTION_SAVE = "burrr.ahsan.dpdns.org.action.QUICK_ADD_SAVE"
    const val EXTRA_WIDGET_ID = "widget_id"
    const val EXTRA_DIGIT = "digit"

    private const val REQUEST_CODE_STRIDE = 32
    private const val REQUEST_DOUBLE_ZERO = 10
    private const val REQUEST_BACKSPACE = 11
    private const val REQUEST_SAVE = 12

    private val digitViewIds = intArrayOf(
        R.id.quick_add_digit_0,
        R.id.quick_add_digit_1,
        R.id.quick_add_digit_2,
        R.id.quick_add_digit_3,
        R.id.quick_add_digit_4,
        R.id.quick_add_digit_5,
        R.id.quick_add_digit_6,
        R.id.quick_add_digit_7,
        R.id.quick_add_digit_8,
        R.id.quick_add_digit_9,
    )

    fun render(context: Context, widgetId: Int, state: QuickAddWidgetState): RemoteViews {
        val views = RemoteViews(context.packageName, R.layout.quick_add_widget)

        val placeholder = context.getString(R.string.quick_add_widget_amount_placeholder)
        views.setTextViewText(R.id.quick_add_amount, state.digits.ifEmpty { placeholder })
        applyStatus(context, views, state.status)

        digitViewIds.forEachIndexed { digit, viewId ->
            views.setOnClickPendingIntent(
                viewId,
                actionIntent(context, widgetId, ACTION_DIGIT, requestCode = digit, digit = digit),
            )
        }
        views.setOnClickPendingIntent(
            R.id.quick_add_double_zero,
            actionIntent(context, widgetId, ACTION_DOUBLE_ZERO, REQUEST_DOUBLE_ZERO),
        )
        views.setOnClickPendingIntent(
            R.id.quick_add_backspace,
            actionIntent(context, widgetId, ACTION_BACKSPACE, REQUEST_BACKSPACE),
        )
        views.setOnClickPendingIntent(
            R.id.quick_add_save,
            actionIntent(context, widgetId, ACTION_SAVE, REQUEST_SAVE),
        )
        return views
    }

    private fun applyStatus(
        context: Context,
        views: RemoteViews,
        status: QuickAddWidgetStatus,
    ) {
        when (status) {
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
                views.setTextViewText(
                    R.id.quick_add_status,
                    context.getString(R.string.quick_add_widget_saved),
                )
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
        digit: Int? = null,
    ): PendingIntent {
        val intent = Intent(context, QuickAddWidgetProvider::class.java).apply {
            this.action = action
            data = Uri.parse("burrr://quick-add-widget/$widgetId/$requestCode")
            putExtra(EXTRA_WIDGET_ID, widgetId)
            if (digit != null) {
                putExtra(EXTRA_DIGIT, digit)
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

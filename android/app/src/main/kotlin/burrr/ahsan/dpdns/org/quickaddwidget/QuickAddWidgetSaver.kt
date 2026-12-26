package burrr.ahsan.dpdns.org.quickaddwidget

import android.content.BroadcastReceiver
import android.content.Context
import android.os.Handler
import android.os.Looper
import android.util.Log
import io.flutter.FlutterInjector
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.dart.DartExecutor
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugins.GeneratedPluginRegistrant

private const val CHANNEL_NAME = "burrr/quick_add_widget"
private const val ENTRYPOINT_FUNCTION = "quickAddWidgetMain"
private const val SAVE_TIMEOUT_MS = 8_000L
private const val METHOD_GET_PENDING_REQUEST = "getPendingRequest"
private const val METHOD_COMPLETE_SAVE = "completeSave"

/**
 * Runs the Dart save handler in a headless Flutter engine, without opening
 * any Activity.
 */
internal object QuickAddWidgetSaver {
    private val mainHandler = Handler(Looper.getMainLooper())
    private val operations = mutableMapOf<Int, SaveOperation>()

    fun save(
        context: Context,
        widgetId: Int,
        pendingResult: BroadcastReceiver.PendingResult,
    ) {
        val appContext = context.applicationContext
        val store = QuickAddWidgetStore(appContext)
        val now = System.currentTimeMillis()
        val state = store.read(widgetId)

        if (operations.containsKey(widgetId) || state.isBusy(now)) {
            pendingResult.finish()
            return
        }
        val amount = state.amount
        if (amount == null) {
            pendingResult.finish()
            return
        }

        val savingState = state.copy(
            status = QuickAddWidgetStatus.SAVING,
            busyAtMillis = now,
        )
        store.write(widgetId, savingState)
        QuickAddWidgetProvider.updateWidget(appContext, widgetId, savingState)

        val operation = SaveOperation(
            context = appContext,
            widgetId = widgetId,
            amount = amount,
            store = store,
            pendingResult = pendingResult,
        ) { finishedWidgetId -> operations.remove(finishedWidgetId) }
        operations[widgetId] = operation
        operation.start()
    }

    fun cancel(widgetId: Int) {
        operations.remove(widgetId)?.cancel()
    }
}

/** One in-flight save backed by its own short-lived headless Flutter engine. */
private class SaveOperation(
    private val context: Context,
    private val widgetId: Int,
    private val amount: Int,
    private val store: QuickAddWidgetStore,
    private val pendingResult: BroadcastReceiver.PendingResult,
    private val onFinished: (Int) -> Unit,
) {
    private val handler = Handler(Looper.getMainLooper())
    private var engine: FlutterEngine? = null
    private var completed = false
    private val timeout = Runnable { finish(success = false) }

    fun start() {
        Log.d(TAG, "Starting save for widget $widgetId amount=$amount")
        try {
            val flutterEngine = FlutterEngine(context)
            engine = flutterEngine
            GeneratedPluginRegistrant.registerWith(flutterEngine)
            MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL_NAME)
                .setMethodCallHandler { call, result ->
                    Log.d(TAG, "Bridge call ${call.method} for widget $widgetId")
                    when (call.method) {
                        METHOD_GET_PENDING_REQUEST -> result.success(
                            mapOf("widgetId" to widgetId, "amount" to amount),
                        )

                        METHOD_COMPLETE_SAVE -> {
                            val success = call.argument<Boolean>("success") ?: false
                            result.success(null)
                            handler.post { finish(success) }
                        }

                        else -> result.notImplemented()
                    }
                }
            handler.postDelayed(timeout, SAVE_TIMEOUT_MS)
            flutterEngine.dartExecutor.executeDartEntrypoint(
                DartExecutor.DartEntrypoint(
                    FlutterInjector.instance().flutterLoader().findAppBundlePath(),
                    ENTRYPOINT_FUNCTION,
                ),
            )
        } catch (error: RuntimeException) {
            Log.e(TAG, "Failed to run the quick-add save handler", error)
            finish(success = false)
        }
    }

    /** Stops the engine when the widget is deleted while a save is running. */
    fun cancel() {
        if (completed) {
            return
        }
        completed = true
        handler.removeCallbacks(timeout)
        engine?.destroy()
        engine = null
        pendingResult.finish()
    }

    private fun finish(success: Boolean) {
        if (completed) {
            return
        }
        completed = true
        handler.removeCallbacks(timeout)
        onFinished(widgetId)
        Log.d(TAG, "Finished save for widget $widgetId success=$success")

        val state = if (success) {
            QuickAddWidgetState(status = QuickAddWidgetStatus.SAVED)
        } else {
            store.read(widgetId).copy(
                status = QuickAddWidgetStatus.ERROR,
                busyAtMillis = 0L,
            )
        }
        store.write(widgetId, state)

        engine?.destroy()
        engine = null
        QuickAddWidgetProvider.updateWidget(context, widgetId, state)
        pendingResult.finish()
    }

    private companion object {
        const val TAG = "QuickAddWidgetSaver"
    }
}

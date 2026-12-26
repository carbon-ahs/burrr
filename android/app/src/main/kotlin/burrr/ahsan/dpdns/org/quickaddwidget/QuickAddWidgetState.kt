package burrr.ahsan.dpdns.org.quickaddwidget

/** Visual feedback shown in the quick-add widget header. */
internal enum class QuickAddWidgetStatus(val storageValue: String) {
    NONE("none"),
    SAVING("saving"),
    SAVED("saved"),
    ERROR("error");

    companion object {
        fun fromStorage(value: String?): QuickAddWidgetStatus {
            return entries.firstOrNull { it.storageValue == value } ?: NONE
        }
    }
}

/**
 * State of one quick-add widget instance.
 *
 * @property pendingAmount whole Taka accumulated from chip taps and shown in
 *   the amount field before the user saves it with `+`.
 * @property lastSavedAmount whole Taka of the most recent successful save.
 */
internal data class QuickAddWidgetState(
    val pendingAmount: Int = 0,
    val status: QuickAddWidgetStatus = QuickAddWidgetStatus.NONE,
    val busyAtMillis: Long = 0L,
    val lastSavedAmount: Int = 0,
) {
    fun isBusy(nowMillis: Long): Boolean {
        if (busyAtMillis <= 0L) {
            return false
        }
        val elapsed = nowMillis - busyAtMillis
        return elapsed in 0 until BUSY_TIMEOUT_MS
    }

    fun withAddedAmount(amount: Int): QuickAddWidgetState {
        if (amount <= 0 || pendingAmount > MAX_AMOUNT - amount) {
            return copy(status = QuickAddWidgetStatus.NONE)
        }
        return copy(
            pendingAmount = pendingAmount + amount,
            status = QuickAddWidgetStatus.NONE,
        )
    }

    fun cleared(): QuickAddWidgetState {
        return copy(
            pendingAmount = 0,
            status = QuickAddWidgetStatus.NONE,
        )
    }

    companion object {
        /** Matches InputLimits.maxAmount in Dart. */
        const val MAX_AMOUNT = 999_999_999

        /** Longer than the save timeout so a live save is never treated as stale. */
        const val BUSY_TIMEOUT_MS = 15_000L
    }
}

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
 * [digits] is the raw whole-Taka amount buffer typed by the user. It mirrors the
 * in-app keypad rules: at most nine digits, which matches InputLimits.maxAmount
 * (999,999,999) in Dart.
 */
internal data class QuickAddWidgetState(
    val digits: String = "",
    val status: QuickAddWidgetStatus = QuickAddWidgetStatus.NONE,
    val busyAtMillis: Long = 0L,
) {
    /** Positive amount in whole Taka, or null when the field is empty or zero. */
    val amount: Int?
        get() = digits.toIntOrNull()?.takeIf { it > 0 }

    fun isBusy(nowMillis: Long): Boolean {
        if (busyAtMillis <= 0L) {
            return false
        }
        val elapsed = nowMillis - busyAtMillis
        return elapsed in 0 until BUSY_TIMEOUT_MS
    }

    fun appendDigit(digit: Int): QuickAddWidgetState {
        val cleared = copy(status = QuickAddWidgetStatus.NONE)
        if (digits.length >= MAX_DIGITS) {
            return cleared
        }
        if (digits.isEmpty() && digit == 0) {
            return cleared
        }
        return cleared.copy(digits = digits + digit)
    }

    fun appendDoubleZero(): QuickAddWidgetState {
        val cleared = copy(status = QuickAddWidgetStatus.NONE)
        if (digits.isEmpty()) {
            return cleared
        }
        val remaining = MAX_DIGITS - digits.length
        if (remaining <= 0) {
            return cleared
        }
        val suffix = if (remaining >= 2) "00" else "0"
        return cleared.copy(digits = digits + suffix)
    }

    fun removeLastDigit(): QuickAddWidgetState {
        return copy(
            digits = digits.dropLast(1),
            status = QuickAddWidgetStatus.NONE,
        )
    }

    companion object {
        const val MAX_DIGITS = 9

        /** Longer than the save timeout so a live save is never treated as stale. */
        const val BUSY_TIMEOUT_MS = 15_000L
    }
}

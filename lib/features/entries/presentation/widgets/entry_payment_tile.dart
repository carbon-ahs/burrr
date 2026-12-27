import 'package:burrr/core/constants/app_strings.dart';
import 'package:burrr/core/utils/date_time_formatter.dart';
import 'package:burrr/core/utils/money_formatter.dart';
import 'package:burrr/features/entries/domain/entities/money_entry.dart';
import 'package:burrr/features/entries/domain/entities/payment_mode.dart';
import 'package:flutter/material.dart';

/// One entry row shown on the all-entries page.
class EntryPaymentTile extends StatelessWidget {
  const EntryPaymentTile({super.key, required this.entry, this.onTap});

  final MoneyEntry entry;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final note = entry.note;
    final categoryName = entry.categoryName;
    final amountColor = entry.isExpense
        ? theme.colorScheme.error
        : theme.colorScheme.primary;

    return Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(child: Icon(_entryIcon(entry))),
        title: Text(
          entry.isExpense
              ? MoneyFormatter.formatExpense(entry.amount)
              : MoneyFormatter.formatIncome(entry.amount),
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
            color: amountColor,
          ),
        ),
        // subtitle: Column(
        //   crossAxisAlignment: CrossAxisAlignment.start,
        //   mainAxisSize: MainAxisSize.min,
        //   children: [
        //     if (entry.isExpense && categoryName != null)
        //       Text(categoryName, maxLines: 1, overflow: TextOverflow.ellipsis),
        //     if (note != null)
        //       Text(note, maxLines: 1, overflow: TextOverflow.ellipsis),
        //     Text(_paymentModeLabel(entry.paymentMode)),
        //   ],
        // ),
        trailing: Text(
          DateTimeFormatter.shortDateTime(entry.occurredAt),
          style: theme.textTheme.bodySmall,
        ),
      ),
    );
  }

  IconData _entryIcon(MoneyEntry entry) {
    if (entry.isExpense) {
      return Icons.receipt_long_outlined;
    }
    return _paymentModeIcon(entry.paymentMode);
  }

  IconData _paymentModeIcon(PaymentMode mode) {
    return switch (mode) {
      PaymentMode.cash => Icons.payments_outlined,
      PaymentMode.card => Icons.credit_card,
      PaymentMode.mobileBanking => Icons.phone_android,
    };
  }

  String _paymentModeLabel(PaymentMode mode) {
    return switch (mode) {
      PaymentMode.cash => AppStrings.paymentModeCash,
      PaymentMode.card => AppStrings.paymentModeCard,
      PaymentMode.mobileBanking => AppStrings.paymentModeMobileBanking,
    };
  }
}

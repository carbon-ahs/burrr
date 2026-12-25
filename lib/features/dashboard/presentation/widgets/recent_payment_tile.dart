import 'package:burrr/core/constants/app_strings.dart';
import 'package:burrr/core/utils/date_time_formatter.dart';
import 'package:burrr/core/utils/money_formatter.dart';
import 'package:burrr/features/entries/domain/entities/income_entry.dart';
import 'package:burrr/features/entries/domain/entities/payment_mode.dart';
import 'package:flutter/material.dart';

/// One compact payment row shown in the dashboard's recent list.
class RecentPaymentTile extends StatelessWidget {
  const RecentPaymentTile({super.key, required this.entry});

  final IncomeEntry entry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final note = entry.note;

    return Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        leading: CircleAvatar(child: Icon(_paymentModeIcon(entry.paymentMode))),
        title: Text(
          MoneyFormatter.format(entry.amount),
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (note != null)
              Text(note, maxLines: 1, overflow: TextOverflow.ellipsis),
            Text(_paymentModeLabel(entry.paymentMode)),
          ],
        ),
        trailing: Text(
          DateTimeFormatter.shortDateTime(entry.occurredAt),
          style: theme.textTheme.bodySmall,
        ),
      ),
    );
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

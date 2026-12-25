import 'package:bloc_test/bloc_test.dart';
import 'package:burrr/core/constants/app_strings.dart';
import 'package:burrr/core/error/failures.dart';
import 'package:burrr/core/utils/money_formatter.dart';
import 'package:burrr/features/entries/domain/entities/income_entry.dart';
import 'package:burrr/features/entries/domain/entities/payment_mode.dart';
import 'package:burrr/features/entries/presentation/bloc/all_entries_bloc.dart';
import 'package:burrr/features/entries/presentation/bloc/all_entries_event.dart';
import 'package:burrr/features/entries/presentation/bloc/all_entries_state.dart';
import 'package:burrr/features/entries/presentation/views/all_entries_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockAllEntriesBloc extends MockBloc<AllEntriesEvent, AllEntriesState>
    implements AllEntriesBloc {}

void main() {
  group(AllEntriesView, () {
    final occurredAt = DateTime(2026, 12, 25, 9, 30);
    final entries = [
      IncomeEntry(
        id: 'entry-1',
        amount: 2500,
        occurredAt: occurredAt,
        paymentMode: PaymentMode.mobileBanking,
        note: 'consultation',
        createdAt: occurredAt,
        updatedAt: occurredAt,
      ),
      IncomeEntry(
        id: 'entry-2',
        amount: 500,
        occurredAt: occurredAt.subtract(const Duration(hours: 1)),
        paymentMode: PaymentMode.cash,
        createdAt: occurredAt,
        updatedAt: occurredAt,
      ),
    ];
    late _MockAllEntriesBloc bloc;

    setUp(() {
      bloc = _MockAllEntriesBloc();
    });

    Future<void> pumpView(
      WidgetTester tester,
      AllEntriesState state, {
      bool settle = true,
    }) async {
      when(() => bloc.state).thenReturn(state);
      await tester.pumpWidget(
        MaterialApp(
          home: BlocProvider<AllEntriesBloc>.value(
            value: bloc,
            child: const AllEntriesView(),
          ),
        ),
      );
      if (settle) {
        await tester.pumpAndSettle();
      }
    }

    testWidgets('renders every payment with amount, note, and mode', (
      tester,
    ) async {
      await pumpView(
        tester,
        AllEntriesState(status: AllEntriesStatus.success, entries: entries),
      );

      expect(find.text(AppStrings.allPaymentsTitle), findsOneWidget);
      expect(find.text(MoneyFormatter.format(2500)), findsOneWidget);
      expect(find.text(MoneyFormatter.format(500)), findsOneWidget);
      expect(find.text('consultation'), findsOneWidget);
      expect(find.text(AppStrings.paymentModeMobileBanking), findsOneWidget);
      expect(find.text(AppStrings.paymentModeCash), findsOneWidget);
    });

    testWidgets('shows a spinner while loading', (tester) async {
      await pumpView(
        tester,
        const AllEntriesState(status: AllEntriesStatus.loading),
        settle: false,
      );

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('shows an empty message when there are no payments', (
      tester,
    ) async {
      await pumpView(
        tester,
        const AllEntriesState(status: AllEntriesStatus.success),
      );

      expect(find.text(AppStrings.noPaymentsYet), findsOneWidget);
    });

    testWidgets('shows the failure message and retries', (tester) async {
      await pumpView(
        tester,
        const AllEntriesState(
          status: AllEntriesStatus.failure,
          failure: DatabaseFailure('disk full'),
        ),
      );

      expect(find.text(AppStrings.databaseFailure), findsOneWidget);

      await tester.tap(find.text(AppStrings.retry));
      verify(() => bloc.add(const AllEntriesDataRequested())).called(1);
    });
  });
}

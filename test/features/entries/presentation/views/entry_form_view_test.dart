import 'package:bloc_test/bloc_test.dart';
import 'package:burrr/core/constants/app_strings.dart';
import 'package:burrr/core/error/failures.dart';
import 'package:burrr/core/utils/money_formatter.dart';
import 'package:burrr/features/entries/presentation/bloc/entry_form_bloc.dart';
import 'package:burrr/features/entries/presentation/bloc/entry_form_event.dart';
import 'package:burrr/features/entries/presentation/bloc/entry_form_state.dart';
import 'package:burrr/features/entries/presentation/views/entry_form_view.dart';
import 'package:burrr/features/entries/presentation/widgets/quick_amount_chips.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockEntryFormBloc extends MockBloc<EntryFormEvent, EntryFormState>
    implements EntryFormBloc {}

void main() {
  group(EntryFormView, () {
    final fixedNow = DateTime(2026, 12, 25, 9, 30);
    late _MockEntryFormBloc bloc;

    setUp(() {
      bloc = _MockEntryFormBloc();
    });

    Future<void> pumpView(WidgetTester tester, EntryFormState state) async {
      when(() => bloc.state).thenReturn(state);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BlocProvider<EntryFormBloc>.value(
              value: bloc,
              child: const EntryFormView(),
            ),
          ),
        ),
      );
    }

    testWidgets('renders the amount, quick chips, and save action', (
      tester,
    ) async {
      await pumpView(tester, EntryFormState(occurredAt: fixedNow));

      expect(find.text(MoneyFormatter.format(0)), findsOneWidget);
      for (final amount in QuickAmountChips.amounts) {
        expect(find.text(AppStrings.quickAmountLabel(amount)), findsOneWidget);
      }
      expect(find.text(AppStrings.saveEntry), findsOneWidget);
      expect(find.text(AppStrings.clear), findsNothing);
    });

    testWidgets('forwards keypad, chip, and save taps to the bloc', (
      tester,
    ) async {
      await pumpView(tester, EntryFormState(occurredAt: fixedNow));

      await tester.tap(find.text(AppStrings.digit(7)));
      verify(() => bloc.add(const EntryFormDigitPressed(7))).called(1);

      await tester.tap(find.text(AppStrings.quickAmountLabel(500)));
      verify(() => bloc.add(const EntryFormQuickAmountAdded(500))).called(1);

      await tester.tap(find.text(AppStrings.saveEntry));
      verify(() => bloc.add(const EntryFormSubmitted())).called(1);
    });

    testWidgets('shows the clear action when the amount is positive', (
      tester,
    ) async {
      await pumpView(
        tester,
        EntryFormState(occurredAt: fixedNow, amount: 1000),
      );

      expect(find.text(MoneyFormatter.format(1000)), findsOneWidget);
      expect(find.text(AppStrings.clear), findsOneWidget);

      await tester.tap(find.text(AppStrings.clear));
      verify(() => bloc.add(const EntryFormClearPressed())).called(1);
    });

    testWidgets('shows the amount validation message', (tester) async {
      await pumpView(
        tester,
        EntryFormState(occurredAt: fixedNow, showAmountError: true),
      );

      expect(find.text(AppStrings.amountRequiredError), findsOneWidget);
    });

    testWidgets('shows a failure message', (tester) async {
      await pumpView(
        tester,
        EntryFormState(
          occurredAt: fixedNow,
          status: EntryFormStatus.failure,
          failure: const DatabaseFailure('disk full'),
        ),
      );

      expect(find.text(AppStrings.databaseFailure), findsOneWidget);
    });

    testWidgets('disables saving while submitting', (tester) async {
      await pumpView(
        tester,
        EntryFormState(
          occurredAt: fixedNow,
          amount: 1000,
          status: EntryFormStatus.submitting,
        ),
      );

      final saveButton = tester.widget<FilledButton>(find.byType(FilledButton));
      expect(saveButton.onPressed, isNull);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });
  });
}

import 'package:burrr/core/error/failures.dart';
import 'package:burrr/features/entries/domain/entities/income_entry.dart';
import 'package:burrr/features/entries/domain/entities/payment_mode.dart';
import 'package:burrr/features/home_widget/domain/entities/quick_add_request.dart';
import 'package:burrr/features/home_widget/domain/repositories/quick_add_widget_repository.dart';
import 'package:burrr/features/home_widget/domain/usecases/add_quick_entry.dart';
import 'package:burrr/features/home_widget/presentation/quick_add_widget_background_handler.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockQuickAddWidgetRepository extends Mock
    implements QuickAddWidgetRepository {}

class _MockAddQuickEntry extends Mock implements AddQuickEntry {}

void main() {
  group(QuickAddWidgetBackgroundHandler, () {
    final fixedNow = DateTime(2026, 12, 26, 10);
    final entry = IncomeEntry(
      id: 'entry-1',
      amount: 1250,
      occurredAt: fixedNow,
      paymentMode: PaymentMode.cash,
      createdAt: fixedNow,
      updatedAt: fixedNow,
    );
    late _MockQuickAddWidgetRepository repository;
    late _MockAddQuickEntry addQuickEntry;
    late QuickAddWidgetBackgroundHandler handler;

    setUp(() {
      repository = _MockQuickAddWidgetRepository();
      addQuickEntry = _MockAddQuickEntry();
      handler = QuickAddWidgetBackgroundHandler(
        repository: repository,
        addQuickEntry: addQuickEntry,
      );
      when(
        () => repository.completeSave(success: any(named: 'success')),
      ).thenAnswer((_) async => const Right<Failure, Unit>(unit));
    });

    test('saves the pending amount and reports success', () async {
      when(() => repository.getPendingRequest()).thenAnswer(
        (_) async => const Right<Failure, QuickAddRequest?>(
          QuickAddRequest(widgetId: 2, amount: 1250),
        ),
      );
      when(
        () => addQuickEntry(amount: 1250),
      ).thenAnswer((_) async => Right<Failure, IncomeEntry>(entry));

      await handler.handle();

      verify(() => addQuickEntry(amount: 1250)).called(1);
      verify(() => repository.completeSave(success: true)).called(1);
    });

    test(
      'reports failure and keeps the widget amount when saving fails',
      () async {
        when(() => repository.getPendingRequest()).thenAnswer(
          (_) async => const Right<Failure, QuickAddRequest?>(
            QuickAddRequest(widgetId: 2, amount: 0),
          ),
        );
        when(() => addQuickEntry(amount: 0)).thenAnswer(
          (_) async => const Left<Failure, IncomeEntry>(
            ValidationFailure('Amount must be greater than zero'),
          ),
        );

        await handler.handle();

        verify(() => repository.completeSave(success: false)).called(1);
      },
    );

    test('does nothing when no request is pending', () async {
      when(
        () => repository.getPendingRequest(),
      ).thenAnswer((_) async => const Right<Failure, QuickAddRequest?>(null));

      await handler.handle();

      verifyNever(() => addQuickEntry(amount: any(named: 'amount')));
      verifyNever(
        () => repository.completeSave(success: any(named: 'success')),
      );
    });

    test('reports failure when reading the pending request fails', () async {
      when(() => repository.getPendingRequest()).thenAnswer(
        (_) async => const Left<Failure, QuickAddRequest?>(
          UnexpectedFailure('bridge down'),
        ),
      );

      await handler.handle();

      verifyNever(() => addQuickEntry(amount: any(named: 'amount')));
      verify(() => repository.completeSave(success: false)).called(1);
    });
  });
}

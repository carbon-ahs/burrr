import 'package:burrr/core/constants/app_strings.dart';
import 'package:burrr/core/di/injection.dart';
import 'package:burrr/core/error/failures.dart';
import 'package:burrr/features/entries/domain/entities/money_entry.dart';
import 'package:burrr/features/entries/domain/entities/payment_mode.dart';
import 'package:burrr/features/entries/domain/usecases/add_entry.dart';
import 'package:burrr/features/entries/domain/usecases/delete_entry.dart';
import 'package:burrr/features/entries/domain/usecases/update_entry.dart';
import 'package:burrr/features/entries/presentation/pages/entry_form_sheet.dart';
import 'package:burrr/features/entries/presentation/widgets/quick_amount_chips.dart';
import 'package:burrr/features/expense_categories/domain/entities/expense_category.dart';
import 'package:burrr/features/expense_categories/domain/usecases/add_expense_category.dart';
import 'package:burrr/features/expense_categories/domain/usecases/get_expense_categories.dart';
import 'package:burrr/features/settings/domain/entities/default_entry_kind.dart';
import 'package:burrr/features/settings/domain/usecases/get_default_entry_kind.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockAddEntry extends Mock implements AddEntry {}

class _MockUpdateEntry extends Mock implements UpdateEntry {}

class _MockDeleteEntry extends Mock implements DeleteEntry {}

class _MockGetExpenseCategories extends Mock implements GetExpenseCategories {}

class _MockAddExpenseCategory extends Mock implements AddExpenseCategory {}

class _MockGetDefaultEntryKind extends Mock implements GetDefaultEntryKind {}

void main() {
  group('showEntryFormSheet', () {
    final others = ExpenseCategory(
      id: ExpenseCategory.othersId,
      name: AppStrings.othersCategoryName,
      createdAt: DateTime.fromMillisecondsSinceEpoch(0),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(0),
    );
    final now = DateTime(2026, 12, 25, 9, 30);
    final incomeEntry = MoneyEntry(
      id: 'entry-1',
      amount: 1500,
      occurredAt: now,
      paymentMode: PaymentMode.cash,
      createdAt: now,
      updatedAt: now,
    );
    late _MockAddEntry addEntry;
    late _MockUpdateEntry updateEntry;
    late _MockDeleteEntry deleteEntry;
    late _MockGetExpenseCategories getExpenseCategories;
    late _MockAddExpenseCategory addExpenseCategory;
    late _MockGetDefaultEntryKind getDefaultEntryKind;

    setUp(() {
      addEntry = _MockAddEntry();
      updateEntry = _MockUpdateEntry();
      deleteEntry = _MockDeleteEntry();
      getExpenseCategories = _MockGetExpenseCategories();
      addExpenseCategory = _MockAddExpenseCategory();
      getDefaultEntryKind = _MockGetDefaultEntryKind();
      getIt
        ..registerSingleton<AddEntry>(addEntry)
        ..registerSingleton<UpdateEntry>(updateEntry)
        ..registerSingleton<DeleteEntry>(deleteEntry)
        ..registerSingleton<GetExpenseCategories>(getExpenseCategories)
        ..registerSingleton<AddExpenseCategory>(addExpenseCategory)
        ..registerSingleton<GetDefaultEntryKind>(getDefaultEntryKind);
      when(() => getExpenseCategories()).thenAnswer(
        (_) async => Right<Failure, List<ExpenseCategory>>([others]),
      );
    });

    tearDown(() async {
      await getIt.reset();
    });

    Future<void> openSheet(WidgetTester tester, {MoneyEntry? entry}) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () => showEntryFormSheet(context, entry: entry),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
    }

    testWidgets(
      'opens a new income-default entry as a half-height draggable sheet',
      (tester) async {
        when(
          () => getDefaultEntryKind(),
        ).thenAnswer((_) async => const Right(DefaultEntryKind.income));

        await openSheet(tester);

        final sheet = tester.widget<DraggableScrollableSheet>(
          find.byType(DraggableScrollableSheet),
        );
        expect(sheet.expand, isFalse);
        expect(sheet.initialChildSize, 0.5);
        expect(sheet.minChildSize, 0.5);
        expect(sheet.maxChildSize, 1.0);
        expect(sheet.snap, isTrue);
        expect(sheet.snapSizes, const [0.5, 1.0]);
        expect(find.text(AppStrings.newEntryTitle), findsOneWidget);
        expect(find.byType(QuickAmountChips), findsOneWidget);
        expect(find.byTooltip(AppStrings.saveEntry), findsOneWidget);
      },
    );

    testWidgets(
      'opens a new expense-default entry without the half-height sheet',
      (tester) async {
        when(
          () => getDefaultEntryKind(),
        ).thenAnswer((_) async => const Right(DefaultEntryKind.expense));

        await openSheet(tester);

        expect(find.byType(DraggableScrollableSheet), findsNothing);
        expect(find.text(AppStrings.newEntryTitle), findsOneWidget);
        expect(find.byType(QuickAmountChips), findsNothing);
        expect(find.text(AppStrings.categoryLabel), findsOneWidget);
        expect(find.byTooltip(AppStrings.saveEntry), findsOneWidget);
      },
    );

    testWidgets('falls back to expense when loading the default fails', (
      tester,
    ) async {
      when(
        () => getDefaultEntryKind(),
      ).thenAnswer((_) async => const Left(DatabaseFailure('read failed')));

      await openSheet(tester);

      expect(find.byType(DraggableScrollableSheet), findsNothing);
      expect(find.byType(QuickAmountChips), findsNothing);
      expect(find.text(AppStrings.categoryLabel), findsOneWidget);
    });

    testWidgets('edits an entry without reading the default or dragging', (
      tester,
    ) async {
      await openSheet(tester, entry: incomeEntry);

      verifyNever(() => getDefaultEntryKind());
      expect(find.byType(DraggableScrollableSheet), findsNothing);
      expect(find.text(AppStrings.editEntryTitle), findsOneWidget);
      expect(find.byTooltip(AppStrings.updateEntry), findsOneWidget);
      expect(find.byTooltip(AppStrings.deleteEntry), findsOneWidget);
    });
  });
}

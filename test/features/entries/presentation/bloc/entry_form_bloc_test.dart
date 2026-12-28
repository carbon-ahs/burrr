import 'package:bloc_test/bloc_test.dart';
import 'package:burrr/core/constants/input_limits.dart';
import 'package:burrr/core/error/failures.dart';
import 'package:burrr/features/entries/domain/entities/entry_kind.dart';
import 'package:burrr/features/entries/domain/entities/money_entry.dart';
import 'package:burrr/features/entries/domain/entities/payment_mode.dart';
import 'package:burrr/features/entries/domain/usecases/add_entry.dart';
import 'package:burrr/features/entries/domain/usecases/delete_entry.dart';
import 'package:burrr/features/entries/domain/usecases/update_entry.dart';
import 'package:burrr/features/entries/presentation/bloc/entry_form_bloc.dart';
import 'package:burrr/features/entries/presentation/bloc/entry_form_event.dart';
import 'package:burrr/features/entries/presentation/bloc/entry_form_state.dart';
import 'package:burrr/features/expense_categories/domain/entities/expense_category.dart';
import 'package:burrr/features/expense_categories/domain/usecases/add_expense_category.dart';
import 'package:burrr/features/expense_categories/domain/usecases/get_expense_categories.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockAddEntry extends Mock implements AddEntry {}

class _MockUpdateEntry extends Mock implements UpdateEntry {}

class _MockDeleteEntry extends Mock implements DeleteEntry {}

class _MockGetExpenseCategories extends Mock implements GetExpenseCategories {}

class _MockAddExpenseCategory extends Mock implements AddExpenseCategory {}

void main() {
  group(EntryFormBloc, () {
    final fixedNow = DateTime(2026, 12, 25, 9, 30);
    final occurredAt = DateTime(2026, 12, 24, 8);
    final createdAt = DateTime(2026, 12, 20, 8);
    final others = ExpenseCategory(
      id: ExpenseCategory.othersId,
      name: 'Others',
      createdAt: DateTime.fromMillisecondsSinceEpoch(0),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(0),
    );
    final groceries = ExpenseCategory(
      id: 2,
      name: 'Groceries',
      createdAt: createdAt,
      updatedAt: createdAt,
    );
    final rent = ExpenseCategory(
      id: 3,
      name: 'Rent',
      createdAt: createdAt,
      updatedAt: createdAt,
    );
    final categories = [others, groceries, rent];
    final incomeEntry = MoneyEntry(
      id: 'entry-1',
      amount: 1000,
      occurredAt: occurredAt,
      paymentMode: PaymentMode.cash,
      note: 'consultation',
      createdAt: createdAt,
      updatedAt: createdAt,
    );
    final expenseEntry = MoneyEntry(
      id: 'expense-1',
      amount: 500,
      kind: EntryKind.expense,
      categoryId: 2,
      occurredAt: occurredAt,
      paymentMode: PaymentMode.card,
      note: 'weekly',
      createdAt: createdAt,
      updatedAt: createdAt,
    );
    late _MockAddEntry addEntry;
    late _MockUpdateEntry updateEntry;
    late _MockDeleteEntry deleteEntry;
    late _MockGetExpenseCategories getExpenseCategories;
    late _MockAddExpenseCategory addExpenseCategory;

    setUp(() {
      addEntry = _MockAddEntry();
      updateEntry = _MockUpdateEntry();
      deleteEntry = _MockDeleteEntry();
      getExpenseCategories = _MockGetExpenseCategories();
      addExpenseCategory = _MockAddExpenseCategory();
    });

    EntryFormBloc buildBloc({EntryKind defaultKind = EntryKind.income}) {
      return EntryFormBloc(
        addEntry: addEntry,
        updateEntry: updateEntry,
        deleteEntry: deleteEntry,
        getExpenseCategories: getExpenseCategories,
        addExpenseCategory: addExpenseCategory,
        defaultKind: defaultKind,
        clock: () => fixedNow,
      );
    }

    test('starts with an empty cash income entry at the current time', () {
      final bloc = buildBloc();
      addTearDown(bloc.close);

      expect(bloc.state, EntryFormState(occurredAt: fixedNow));
    });

    test('starts with Others selected when the default kind is expense', () {
      final bloc = buildBloc(defaultKind: EntryKind.expense);
      addTearDown(bloc.close);

      expect(
        bloc.state,
        EntryFormState(
          occurredAt: fixedNow,
          kind: EntryKind.expense,
          categoryId: ExpenseCategory.othersId,
        ),
      );
    });

    group('EntryFormStarted', () {
      blocTest<EntryFormBloc, EntryFormState>(
        'loads active expense categories when the sheet opens',
        setUp: () {
          when(() => getExpenseCategories()).thenAnswer(
            (_) async => Right<Failure, List<ExpenseCategory>>(categories),
          );
        },
        build: buildBloc,
        act: (bloc) => bloc.add(const EntryFormStarted()),
        expect: () => [
          EntryFormState(
            occurredAt: fixedNow,
            categories: categories,
            categoryLoadStatus: EntryFormCategoryLoadStatus.loaded,
          ),
        ],
        verify: (_) {
          verify(() => getExpenseCategories()).called(1);
        },
      );

      blocTest<EntryFormBloc, EntryFormState>(
        'keeps the default expense selection while loading categories',
        setUp: () {
          when(() => getExpenseCategories()).thenAnswer(
            (_) async => Right<Failure, List<ExpenseCategory>>(categories),
          );
        },
        build: () => buildBloc(defaultKind: EntryKind.expense),
        act: (bloc) => bloc.add(const EntryFormStarted()),
        expect: () => [
          EntryFormState(
            occurredAt: fixedNow,
            kind: EntryKind.expense,
            categoryId: ExpenseCategory.othersId,
            categories: categories,
            categoryLoadStatus: EntryFormCategoryLoadStatus.loaded,
          ),
        ],
        verify: (_) {
          verify(() => getExpenseCategories()).called(1);
        },
      );

      blocTest<EntryFormBloc, EntryFormState>(
        'prefills the form and keeps the original entry in edit mode',
        setUp: () {
          when(() => getExpenseCategories()).thenAnswer(
            (_) async => Right<Failure, List<ExpenseCategory>>(categories),
          );
        },
        build: buildBloc,
        act: (bloc) => bloc.add(EntryFormStarted(entry: expenseEntry)),
        expect: () => [
          EntryFormState(
            occurredAt: occurredAt,
            amount: 500,
            kind: EntryKind.expense,
            categoryId: 2,
            paymentMode: PaymentMode.card,
            note: 'weekly',
            editingEntry: expenseEntry,
          ),
          EntryFormState(
            occurredAt: occurredAt,
            amount: 500,
            kind: EntryKind.expense,
            categoryId: 2,
            paymentMode: PaymentMode.card,
            note: 'weekly',
            editingEntry: expenseEntry,
            categories: categories,
            categoryLoadStatus: EntryFormCategoryLoadStatus.loaded,
          ),
        ],
      );

      blocTest<EntryFormBloc, EntryFormState>(
        'reports a category load failure and keeps the form usable',
        setUp: () {
          const failure = DatabaseFailure('disk full');
          when(() => getExpenseCategories()).thenAnswer(
            (_) async => const Left<Failure, List<ExpenseCategory>>(failure),
          );
        },
        build: buildBloc,
        act: (bloc) => bloc.add(const EntryFormStarted()),
        expect: () => [
          EntryFormState(
            occurredAt: fixedNow,
            categoryLoadStatus: EntryFormCategoryLoadStatus.failure,
            categoryLoadFailure: const DatabaseFailure('disk full'),
          ),
        ],
        errors: () => [isA<DatabaseFailure>()],
      );

      blocTest<EntryFormBloc, EntryFormState>(
        'only loads categories once when started again',
        setUp: () {
          when(() => getExpenseCategories()).thenAnswer(
            (_) async => Right<Failure, List<ExpenseCategory>>(categories),
          );
        },
        build: buildBloc,
        act: (bloc) async {
          bloc.add(const EntryFormStarted());
          await Future<void>.delayed(Duration.zero);
          bloc.add(EntryFormStarted(entry: incomeEntry));
        },
        expect: () => [
          EntryFormState(
            occurredAt: fixedNow,
            categories: categories,
            categoryLoadStatus: EntryFormCategoryLoadStatus.loaded,
          ),
        ],
        verify: (_) {
          verify(() => getExpenseCategories()).called(1);
        },
      );
    });

    group('EntryFormDigitPressed', () {
      blocTest<EntryFormBloc, EntryFormState>(
        'appends pressed digits to the amount',
        build: buildBloc,
        act: (bloc) {
          bloc
            ..add(const EntryFormDigitPressed(1))
            ..add(const EntryFormDigitPressed(0))
            ..add(const EntryFormDigitPressed(0))
            ..add(const EntryFormDigitPressed(0));
        },
        expect: () => [
          EntryFormState(occurredAt: fixedNow, amount: 1),
          EntryFormState(occurredAt: fixedNow, amount: 10),
          EntryFormState(occurredAt: fixedNow, amount: 100),
          EntryFormState(occurredAt: fixedNow, amount: 1000),
        ],
      );

      blocTest<EntryFormBloc, EntryFormState>(
        'caps the amount at the maximum allowed value',
        seed: () => EntryFormState(occurredAt: fixedNow, amount: 111111111),
        build: buildBloc,
        act: (bloc) => bloc.add(const EntryFormDigitPressed(9)),
        expect: () => [
          EntryFormState(occurredAt: fixedNow, amount: InputLimits.maxAmount),
        ],
      );
    });

    group('EntryFormDoubleZeroPressed', () {
      blocTest<EntryFormBloc, EntryFormState>(
        'appends two zeros to the amount',
        seed: () => EntryFormState(occurredAt: fixedNow, amount: 5),
        build: buildBloc,
        act: (bloc) => bloc.add(const EntryFormDoubleZeroPressed()),
        expect: () => [EntryFormState(occurredAt: fixedNow, amount: 500)],
      );
    });

    group('EntryFormBackspacePressed', () {
      blocTest<EntryFormBloc, EntryFormState>(
        'removes the last digit',
        seed: () => EntryFormState(occurredAt: fixedNow, amount: 123),
        build: buildBloc,
        act: (bloc) => bloc.add(const EntryFormBackspacePressed()),
        expect: () => [EntryFormState(occurredAt: fixedNow, amount: 12)],
      );

      blocTest<EntryFormBloc, EntryFormState>(
        'turns a single digit into zero',
        seed: () => EntryFormState(occurredAt: fixedNow, amount: 5),
        build: buildBloc,
        act: (bloc) => bloc.add(const EntryFormBackspacePressed()),
        expect: () => [EntryFormState(occurredAt: fixedNow)],
      );
    });

    group('EntryFormClearPressed', () {
      blocTest<EntryFormBloc, EntryFormState>(
        'resets the amount to zero',
        seed: () => EntryFormState(occurredAt: fixedNow, amount: 1000),
        build: buildBloc,
        act: (bloc) => bloc.add(const EntryFormClearPressed()),
        expect: () => [EntryFormState(occurredAt: fixedNow)],
      );
    });

    group('EntryFormQuickAmountAdded', () {
      blocTest<EntryFormBloc, EntryFormState>(
        'adds the chip amount to the current amount',
        seed: () => EntryFormState(occurredAt: fixedNow, amount: 1000),
        build: buildBloc,
        act: (bloc) => bloc.add(const EntryFormQuickAmountAdded(500)),
        expect: () => [EntryFormState(occurredAt: fixedNow, amount: 1500)],
      );
    });

    group('EntryFormOccurredAtChanged', () {
      blocTest<EntryFormBloc, EntryFormState>(
        'updates the occurred time',
        build: buildBloc,
        act: (bloc) => bloc.add(EntryFormOccurredAtChanged(occurredAt)),
        expect: () => [EntryFormState(occurredAt: occurredAt)],
      );
    });

    group('EntryFormPaymentModeChanged', () {
      blocTest<EntryFormBloc, EntryFormState>(
        'updates the payment mode',
        build: buildBloc,
        act: (bloc) =>
            bloc.add(const EntryFormPaymentModeChanged(PaymentMode.card)),
        expect: () => [
          EntryFormState(occurredAt: fixedNow, paymentMode: PaymentMode.card),
        ],
      );
    });

    group('EntryFormNoteChanged', () {
      blocTest<EntryFormBloc, EntryFormState>(
        'updates the note',
        build: buildBloc,
        act: (bloc) => bloc.add(const EntryFormNoteChanged('consultation')),
        expect: () => [
          EntryFormState(occurredAt: fixedNow, note: 'consultation'),
        ],
      );
    });

    group('EntryFormKindChanged', () {
      blocTest<EntryFormBloc, EntryFormState>(
        'defaults a new expense to Others immediately',
        build: buildBloc,
        act: (bloc) => bloc.add(const EntryFormKindChanged(EntryKind.expense)),
        expect: () => [
          EntryFormState(
            occurredAt: fixedNow,
            kind: EntryKind.expense,
            categoryId: ExpenseCategory.othersId,
          ),
        ],
      );

      blocTest<EntryFormBloc, EntryFormState>(
        'switching back to income clears the category and category error',
        seed: () => EntryFormState(
          occurredAt: fixedNow,
          kind: EntryKind.expense,
          categoryId: 2,
          showCategoryError: true,
        ),
        build: buildBloc,
        act: (bloc) => bloc.add(const EntryFormKindChanged(EntryKind.income)),
        expect: () => [EntryFormState(occurredAt: fixedNow)],
      );

      blocTest<EntryFormBloc, EntryFormState>(
        'keeps an existing valid category when confirming expense kind',
        seed: () => EntryFormState(
          occurredAt: fixedNow,
          kind: EntryKind.expense,
          categoryId: 3,
          showCategoryError: true,
          categories: categories,
          categoryLoadStatus: EntryFormCategoryLoadStatus.loaded,
        ),
        build: buildBloc,
        act: (bloc) => bloc.add(const EntryFormKindChanged(EntryKind.expense)),
        expect: () => [
          EntryFormState(
            occurredAt: fixedNow,
            kind: EntryKind.expense,
            categoryId: 3,
            categories: categories,
            categoryLoadStatus: EntryFormCategoryLoadStatus.loaded,
          ),
        ],
      );

      blocTest<EntryFormBloc, EntryFormState>(
        'falls back to Others when the selected category is not in the list',
        seed: () => EntryFormState(
          occurredAt: fixedNow,
          kind: EntryKind.expense,
          categoryId: 99,
          categories: categories,
          categoryLoadStatus: EntryFormCategoryLoadStatus.loaded,
        ),
        build: buildBloc,
        act: (bloc) => bloc.add(const EntryFormKindChanged(EntryKind.expense)),
        expect: () => [
          EntryFormState(
            occurredAt: fixedNow,
            kind: EntryKind.expense,
            categoryId: ExpenseCategory.othersId,
            categories: categories,
            categoryLoadStatus: EntryFormCategoryLoadStatus.loaded,
          ),
        ],
      );
    });

    group('EntryFormCategoryChanged', () {
      blocTest<EntryFormBloc, EntryFormState>(
        'selects a loaded category and clears the category error',
        seed: () => EntryFormState(
          occurredAt: fixedNow,
          kind: EntryKind.expense,
          categoryId: ExpenseCategory.othersId,
          showCategoryError: true,
          categories: categories,
          categoryLoadStatus: EntryFormCategoryLoadStatus.loaded,
        ),
        build: buildBloc,
        act: (bloc) => bloc.add(const EntryFormCategoryChanged(2)),
        expect: () => [
          EntryFormState(
            occurredAt: fixedNow,
            kind: EntryKind.expense,
            categoryId: 2,
            categories: categories,
            categoryLoadStatus: EntryFormCategoryLoadStatus.loaded,
          ),
        ],
      );

      blocTest<EntryFormBloc, EntryFormState>(
        'accepts Others before the category list finishes loading',
        seed: () => EntryFormState(
          occurredAt: fixedNow,
          kind: EntryKind.expense,
          categoryId: 2,
          categories: categories,
          categoryLoadStatus: EntryFormCategoryLoadStatus.loaded,
        ),
        build: buildBloc,
        act: (bloc) => bloc.add(const EntryFormCategoryChanged(1)),
        expect: () => [
          EntryFormState(
            occurredAt: fixedNow,
            kind: EntryKind.expense,
            categoryId: ExpenseCategory.othersId,
            categories: categories,
            categoryLoadStatus: EntryFormCategoryLoadStatus.loaded,
          ),
        ],
      );

      blocTest<EntryFormBloc, EntryFormState>(
        'ignores categories that are not loaded and active',
        seed: () => EntryFormState(
          occurredAt: fixedNow,
          kind: EntryKind.expense,
          categoryId: 1,
          categories: categories,
          categoryLoadStatus: EntryFormCategoryLoadStatus.loaded,
        ),
        build: buildBloc,
        act: (bloc) => bloc.add(const EntryFormCategoryChanged(99)),
        expect: () => [],
      );

      blocTest<EntryFormBloc, EntryFormState>(
        'ignores category changes for income entries',
        seed: () => EntryFormState(
          occurredAt: fixedNow,
          categories: categories,
          categoryLoadStatus: EntryFormCategoryLoadStatus.loaded,
        ),
        build: buildBloc,
        act: (bloc) => bloc.add(const EntryFormCategoryChanged(2)),
        expect: () => [],
      );
    });

    group('EntryFormCategoryDialogOpened', () {
      blocTest<EntryFormBloc, EntryFormState>(
        'resets a previous category creation failure before opening',
        seed: () => EntryFormState(
          occurredAt: fixedNow,
          categoryDialogStatus: EntryFormCategoryDialogStatus.failure,
          categoryCreationFailure: const ValidationFailure('duplicate'),
        ),
        build: buildBloc,
        act: (bloc) => bloc.add(const EntryFormCategoryDialogOpened()),
        expect: () => [EntryFormState(occurredAt: fixedNow)],
      );
    });

    group('EntryFormCategoryCreated', () {
      final created = ExpenseCategory(
        id: 2,
        name: 'Groceries',
        createdAt: fixedNow,
        updatedAt: fixedNow,
      );

      blocTest<EntryFormBloc, EntryFormState>(
        'appends the new category, selects it, and marks the dialog done',
        setUp: () {
          when(
            () => addExpenseCategory(name: 'Groceries'),
          ).thenAnswer((_) async => Right<Failure, ExpenseCategory>(created));
        },
        seed: () => EntryFormState(
          occurredAt: fixedNow,
          kind: EntryKind.expense,
          categoryId: ExpenseCategory.othersId,
          categories: [others, rent],
          categoryLoadStatus: EntryFormCategoryLoadStatus.loaded,
        ),
        build: buildBloc,
        act: (bloc) => bloc.add(const EntryFormCategoryCreated('Groceries')),
        expect: () => [
          EntryFormState(
            occurredAt: fixedNow,
            kind: EntryKind.expense,
            categoryId: ExpenseCategory.othersId,
            categories: [others, rent],
            categoryLoadStatus: EntryFormCategoryLoadStatus.loaded,
            categoryDialogStatus: EntryFormCategoryDialogStatus.submitting,
          ),
          EntryFormState(
            occurredAt: fixedNow,
            kind: EntryKind.expense,
            categoryId: 2,
            categories: [others, created, rent],
            categoryLoadStatus: EntryFormCategoryLoadStatus.loaded,
            categoryDialogStatus: EntryFormCategoryDialogStatus.success,
          ),
        ],
        verify: (_) {
          verify(() => addExpenseCategory(name: 'Groceries')).called(1);
        },
      );

      blocTest<EntryFormBloc, EntryFormState>(
        'keeps income selection unchanged while still adding the category',
        setUp: () {
          when(
            () => addExpenseCategory(name: 'Groceries'),
          ).thenAnswer((_) async => Right<Failure, ExpenseCategory>(created));
        },
        seed: () => EntryFormState(
          occurredAt: fixedNow,
          categories: [others, rent],
          categoryLoadStatus: EntryFormCategoryLoadStatus.loaded,
        ),
        build: buildBloc,
        act: (bloc) => bloc.add(const EntryFormCategoryCreated('Groceries')),
        expect: () => [
          EntryFormState(
            occurredAt: fixedNow,
            categories: [others, rent],
            categoryLoadStatus: EntryFormCategoryLoadStatus.loaded,
            categoryDialogStatus: EntryFormCategoryDialogStatus.submitting,
          ),
          EntryFormState(
            occurredAt: fixedNow,
            categories: [others, created, rent],
            categoryLoadStatus: EntryFormCategoryLoadStatus.loaded,
            categoryDialogStatus: EntryFormCategoryDialogStatus.success,
          ),
        ],
      );

      blocTest<EntryFormBloc, EntryFormState>(
        'shows a validation failure and leaves the dialog open state',
        setUp: () {
          const failure = ValidationFailure('Category name already exists');
          when(() => addExpenseCategory(name: 'food')).thenAnswer(
            (_) async => const Left<Failure, ExpenseCategory>(failure),
          );
        },
        seed: () => EntryFormState(
          occurredAt: fixedNow,
          kind: EntryKind.expense,
          categoryId: ExpenseCategory.othersId,
          categories: [others, rent],
          categoryLoadStatus: EntryFormCategoryLoadStatus.loaded,
        ),
        build: buildBloc,
        act: (bloc) => bloc.add(const EntryFormCategoryCreated('food')),
        expect: () => [
          EntryFormState(
            occurredAt: fixedNow,
            kind: EntryKind.expense,
            categoryId: ExpenseCategory.othersId,
            categories: [others, rent],
            categoryLoadStatus: EntryFormCategoryLoadStatus.loaded,
            categoryDialogStatus: EntryFormCategoryDialogStatus.submitting,
          ),
          EntryFormState(
            occurredAt: fixedNow,
            kind: EntryKind.expense,
            categoryId: ExpenseCategory.othersId,
            categories: [others, rent],
            categoryLoadStatus: EntryFormCategoryLoadStatus.loaded,
            categoryDialogStatus: EntryFormCategoryDialogStatus.failure,
            categoryCreationFailure: const ValidationFailure(
              'Category name already exists',
            ),
          ),
        ],
        errors: () => [isA<ValidationFailure>()],
      );

      blocTest<EntryFormBloc, EntryFormState>(
        'ignores another creation while the dialog is submitting',
        seed: () => EntryFormState(
          occurredAt: fixedNow,
          categoryDialogStatus: EntryFormCategoryDialogStatus.submitting,
        ),
        build: buildBloc,
        act: (bloc) => bloc.add(const EntryFormCategoryCreated('Groceries')),
        expect: () => [],
        verify: (_) {
          verifyNever(() => addExpenseCategory(name: 'Groceries'));
        },
      );
    });

    group('EntryFormCategoriesRetryRequested', () {
      blocTest<EntryFormBloc, EntryFormState>(
        'reloads categories without resetting entered fields',
        setUp: () {
          when(() => getExpenseCategories()).thenAnswer(
            (_) async => Right<Failure, List<ExpenseCategory>>(categories),
          );
        },
        seed: () => EntryFormState(
          occurredAt: occurredAt,
          amount: 700,
          kind: EntryKind.expense,
          categoryId: ExpenseCategory.othersId,
          note: 'lunch',
          categoryLoadStatus: EntryFormCategoryLoadStatus.failure,
          categoryLoadFailure: const DatabaseFailure('disk full'),
        ),
        build: buildBloc,
        act: (bloc) => bloc.add(const EntryFormCategoriesRetryRequested()),
        expect: () => [
          EntryFormState(
            occurredAt: occurredAt,
            amount: 700,
            kind: EntryKind.expense,
            categoryId: ExpenseCategory.othersId,
            note: 'lunch',
          ),
          EntryFormState(
            occurredAt: occurredAt,
            amount: 700,
            kind: EntryKind.expense,
            categoryId: ExpenseCategory.othersId,
            note: 'lunch',
            categories: categories,
            categoryLoadStatus: EntryFormCategoryLoadStatus.loaded,
          ),
        ],
      );

      blocTest<EntryFormBloc, EntryFormState>(
        'reports the retry failure',
        setUp: () {
          const failure = DatabaseFailure('disk full');
          when(() => getExpenseCategories()).thenAnswer(
            (_) async => const Left<Failure, List<ExpenseCategory>>(failure),
          );
        },
        seed: () => EntryFormState(
          occurredAt: fixedNow,
          categoryLoadStatus: EntryFormCategoryLoadStatus.failure,
          categoryLoadFailure: const ValidationFailure('old'),
        ),
        build: buildBloc,
        act: (bloc) => bloc.add(const EntryFormCategoriesRetryRequested()),
        expect: () => [
          EntryFormState(occurredAt: fixedNow),
          EntryFormState(
            occurredAt: fixedNow,
            categoryLoadStatus: EntryFormCategoryLoadStatus.failure,
            categoryLoadFailure: const DatabaseFailure('disk full'),
          ),
        ],
        errors: () => [isA<DatabaseFailure>()],
      );
    });

    group('EntryFormSubmitted', () {
      blocTest<EntryFormBloc, EntryFormState>(
        'shows an amount error and does not save when the amount is zero',
        build: buildBloc,
        act: (bloc) => bloc.add(const EntryFormSubmitted()),
        expect: () => [
          EntryFormState(occurredAt: fixedNow, showAmountError: true),
        ],
        verify: (_) {
          verifyNever(
            () => addEntry(
              amount: 0,
              occurredAt: fixedNow,
              paymentMode: PaymentMode.cash,
              note: '',
            ),
          );
        },
      );

      blocTest<EntryFormBloc, EntryFormState>(
        'requires a category before saving an expense',
        seed: () => EntryFormState(
          occurredAt: fixedNow,
          amount: 500,
          kind: EntryKind.expense,
        ),
        build: buildBloc,
        act: (bloc) => bloc.add(const EntryFormSubmitted()),
        expect: () => [
          EntryFormState(
            occurredAt: fixedNow,
            amount: 500,
            kind: EntryKind.expense,
            showCategoryError: true,
          ),
        ],
        verify: (_) {
          verifyNever(
            () => addEntry(
              amount: 500,
              occurredAt: fixedNow,
              kind: EntryKind.expense,
              paymentMode: PaymentMode.cash,
              note: '',
            ),
          );
        },
      );

      blocTest<EntryFormBloc, EntryFormState>(
        'saves a new income entry and emits saved',
        setUp: () {
          when(
            () => addEntry(
              amount: 1000,
              occurredAt: fixedNow,
              paymentMode: PaymentMode.cash,
              note: '',
            ),
          ).thenAnswer((_) async => Right<Failure, MoneyEntry>(incomeEntry));
        },
        seed: () => EntryFormState(occurredAt: fixedNow, amount: 1000),
        build: buildBloc,
        act: (bloc) => bloc.add(const EntryFormSubmitted()),
        expect: () => [
          EntryFormState(
            occurredAt: fixedNow,
            amount: 1000,
            status: EntryFormStatus.submitting,
          ),
          EntryFormState(
            occurredAt: fixedNow,
            amount: 1000,
            status: EntryFormStatus.success,
            result: EntryFormResult.saved,
          ),
        ],
        verify: (_) {
          verify(
            () => addEntry(
              amount: 1000,
              occurredAt: fixedNow,
              paymentMode: PaymentMode.cash,
              note: '',
            ),
          ).called(1);
        },
      );

      blocTest<EntryFormBloc, EntryFormState>(
        'saves a new expense entry with its category id',
        setUp: () {
          when(
            () => addEntry(
              amount: 500,
              occurredAt: fixedNow,
              kind: EntryKind.expense,
              categoryId: 2,
              paymentMode: PaymentMode.card,
              note: 'food',
            ),
          ).thenAnswer((_) async => Right<Failure, MoneyEntry>(expenseEntry));
        },
        seed: () => EntryFormState(
          occurredAt: fixedNow,
          amount: 500,
          kind: EntryKind.expense,
          categoryId: 2,
          paymentMode: PaymentMode.card,
          note: 'food',
          showAmountError: true,
          showCategoryError: true,
        ),
        build: buildBloc,
        act: (bloc) => bloc.add(const EntryFormSubmitted()),
        expect: () => [
          EntryFormState(
            occurredAt: fixedNow,
            amount: 500,
            kind: EntryKind.expense,
            categoryId: 2,
            paymentMode: PaymentMode.card,
            note: 'food',
            status: EntryFormStatus.submitting,
          ),
          EntryFormState(
            occurredAt: fixedNow,
            amount: 500,
            kind: EntryKind.expense,
            categoryId: 2,
            paymentMode: PaymentMode.card,
            note: 'food',
            status: EntryFormStatus.success,
            result: EntryFormResult.saved,
          ),
        ],
      );

      blocTest<EntryFormBloc, EntryFormState>(
        'reports an add failure and unlocks the form again',
        setUp: () {
          const failure = DatabaseFailure('disk full');
          when(
            () => addEntry(
              amount: 1000,
              occurredAt: fixedNow,
              paymentMode: PaymentMode.cash,
              note: '',
            ),
          ).thenAnswer((_) async => const Left<Failure, MoneyEntry>(failure));
        },
        seed: () => EntryFormState(occurredAt: fixedNow, amount: 1000),
        build: buildBloc,
        act: (bloc) => bloc.add(const EntryFormSubmitted()),
        expect: () => [
          EntryFormState(
            occurredAt: fixedNow,
            amount: 1000,
            status: EntryFormStatus.submitting,
          ),
          EntryFormState(
            occurredAt: fixedNow,
            amount: 1000,
            status: EntryFormStatus.failure,
            failure: const DatabaseFailure('disk full'),
          ),
        ],
        errors: () => [isA<DatabaseFailure>()],
      );

      blocTest<EntryFormBloc, EntryFormState>(
        'calls UpdateEntry for an edited entry and emits updated',
        setUp: () {
          when(
            () => updateEntry(
              original: expenseEntry,
              amount: 700,
              occurredAt: occurredAt,
              kind: EntryKind.expense,
              categoryId: 2,
              paymentMode: PaymentMode.card,
              note: 'weekly',
            ),
          ).thenAnswer((_) async => Right<Failure, MoneyEntry>(expenseEntry));
        },
        seed: () => EntryFormState(
          occurredAt: occurredAt,
          amount: 700,
          kind: EntryKind.expense,
          categoryId: 2,
          paymentMode: PaymentMode.card,
          note: 'weekly',
          editingEntry: expenseEntry,
        ),
        build: buildBloc,
        act: (bloc) => bloc.add(const EntryFormSubmitted()),
        expect: () => [
          EntryFormState(
            occurredAt: occurredAt,
            amount: 700,
            kind: EntryKind.expense,
            categoryId: 2,
            paymentMode: PaymentMode.card,
            note: 'weekly',
            editingEntry: expenseEntry,
            status: EntryFormStatus.submitting,
          ),
          EntryFormState(
            occurredAt: occurredAt,
            amount: 700,
            kind: EntryKind.expense,
            categoryId: 2,
            paymentMode: PaymentMode.card,
            note: 'weekly',
            editingEntry: expenseEntry,
            status: EntryFormStatus.success,
            result: EntryFormResult.updated,
          ),
        ],
        verify: (_) {
          verify(
            () => updateEntry(
              original: expenseEntry,
              amount: 700,
              occurredAt: occurredAt,
              kind: EntryKind.expense,
              categoryId: 2,
              paymentMode: PaymentMode.card,
              note: 'weekly',
            ),
          ).called(1);
        },
      );

      blocTest<EntryFormBloc, EntryFormState>(
        'a no-op edit still closes as updated when UpdateEntry returns the original',
        setUp: () {
          when(
            () => updateEntry(
              original: incomeEntry,
              amount: 1000,
              occurredAt: occurredAt,
              kind: EntryKind.income,
              paymentMode: PaymentMode.cash,
              note: 'consultation',
            ),
          ).thenAnswer((_) async => Right<Failure, MoneyEntry>(incomeEntry));
        },
        seed: () => EntryFormState(
          occurredAt: occurredAt,
          amount: 1000,
          note: 'consultation',
          editingEntry: incomeEntry,
        ),
        build: buildBloc,
        act: (bloc) => bloc.add(const EntryFormSubmitted()),
        expect: () => [
          EntryFormState(
            occurredAt: occurredAt,
            amount: 1000,
            note: 'consultation',
            editingEntry: incomeEntry,
            status: EntryFormStatus.submitting,
          ),
          EntryFormState(
            occurredAt: occurredAt,
            amount: 1000,
            note: 'consultation',
            editingEntry: incomeEntry,
            status: EntryFormStatus.success,
            result: EntryFormResult.updated,
          ),
        ],
      );

      blocTest<EntryFormBloc, EntryFormState>(
        'reports an update failure with entry not found',
        setUp: () {
          const failure = EntryNotFoundFailure('missing');
          when(
            () => updateEntry(
              original: incomeEntry,
              amount: 2000,
              occurredAt: occurredAt,
              kind: EntryKind.income,
              paymentMode: PaymentMode.cash,
              note: 'consultation',
            ),
          ).thenAnswer((_) async => const Left<Failure, MoneyEntry>(failure));
        },
        seed: () => EntryFormState(
          occurredAt: occurredAt,
          amount: 2000,
          note: 'consultation',
          editingEntry: incomeEntry,
        ),
        build: buildBloc,
        act: (bloc) => bloc.add(const EntryFormSubmitted()),
        expect: () => [
          EntryFormState(
            occurredAt: occurredAt,
            amount: 2000,
            note: 'consultation',
            editingEntry: incomeEntry,
            status: EntryFormStatus.submitting,
          ),
          EntryFormState(
            occurredAt: occurredAt,
            amount: 2000,
            note: 'consultation',
            editingEntry: incomeEntry,
            status: EntryFormStatus.failure,
            failure: const EntryNotFoundFailure('missing'),
          ),
        ],
        errors: () => [isA<EntryNotFoundFailure>()],
      );
    });

    group('EntryFormDeleteRequested', () {
      blocTest<EntryFormBloc, EntryFormState>(
        'ignores delete requests for a new entry',
        seed: () => EntryFormState(occurredAt: fixedNow, amount: 1000),
        build: buildBloc,
        act: (bloc) => bloc.add(const EntryFormDeleteRequested()),
        expect: () => [],
        verify: (_) {
          verifyNever(() => deleteEntry(id: 'entry-1'));
        },
      );

      blocTest<EntryFormBloc, EntryFormState>(
        'deletes an existing entry and emits deleted',
        setUp: () {
          when(
            () => deleteEntry(id: 'expense-1'),
          ).thenAnswer((_) async => const Right<Failure, Unit>(unit));
        },
        seed: () => EntryFormState(
          occurredAt: occurredAt,
          amount: 500,
          kind: EntryKind.expense,
          categoryId: 2,
          paymentMode: PaymentMode.card,
          note: 'weekly',
          editingEntry: expenseEntry,
        ),
        build: buildBloc,
        act: (bloc) => bloc.add(const EntryFormDeleteRequested()),
        expect: () => [
          EntryFormState(
            occurredAt: occurredAt,
            amount: 500,
            kind: EntryKind.expense,
            categoryId: 2,
            paymentMode: PaymentMode.card,
            note: 'weekly',
            editingEntry: expenseEntry,
            status: EntryFormStatus.deleting,
          ),
          EntryFormState(
            occurredAt: occurredAt,
            amount: 500,
            kind: EntryKind.expense,
            categoryId: 2,
            paymentMode: PaymentMode.card,
            note: 'weekly',
            editingEntry: expenseEntry,
            status: EntryFormStatus.success,
            result: EntryFormResult.deleted,
          ),
        ],
        verify: (_) {
          verify(() => deleteEntry(id: 'expense-1')).called(1);
        },
      );

      blocTest<EntryFormBloc, EntryFormState>(
        'reports a delete failure and keeps the sheet open',
        setUp: () {
          const failure = EntryNotFoundFailure('missing');
          when(
            () => deleteEntry(id: 'expense-1'),
          ).thenAnswer((_) async => const Left<Failure, Unit>(failure));
        },
        seed: () => EntryFormState(
          occurredAt: occurredAt,
          amount: 500,
          kind: EntryKind.expense,
          categoryId: 2,
          paymentMode: PaymentMode.card,
          note: 'weekly',
          editingEntry: expenseEntry,
        ),
        build: buildBloc,
        act: (bloc) => bloc.add(const EntryFormDeleteRequested()),
        expect: () => [
          EntryFormState(
            occurredAt: occurredAt,
            amount: 500,
            kind: EntryKind.expense,
            categoryId: 2,
            paymentMode: PaymentMode.card,
            note: 'weekly',
            editingEntry: expenseEntry,
            status: EntryFormStatus.deleting,
          ),
          EntryFormState(
            occurredAt: occurredAt,
            amount: 500,
            kind: EntryKind.expense,
            categoryId: 2,
            paymentMode: PaymentMode.card,
            note: 'weekly',
            editingEntry: expenseEntry,
            status: EntryFormStatus.failure,
            failure: const EntryNotFoundFailure('missing'),
          ),
        ],
        errors: () => [isA<EntryNotFoundFailure>()],
      );
    });

    group('form editing state', () {
      blocTest<EntryFormBloc, EntryFormState>(
        'clears a previous failure when the user edits again',
        seed: () => EntryFormState(
          occurredAt: fixedNow,
          status: EntryFormStatus.failure,
          failure: const DatabaseFailure('disk full'),
          showAmountError: true,
        ),
        build: buildBloc,
        act: (bloc) => bloc.add(const EntryFormDigitPressed(5)),
        expect: () => [EntryFormState(occurredAt: fixedNow, amount: 5)],
      );

      blocTest<EntryFormBloc, EntryFormState>(
        'ignores edits while submitting',
        seed: () => EntryFormState(
          occurredAt: fixedNow,
          amount: 1000,
          editingEntry: incomeEntry,
          status: EntryFormStatus.submitting,
        ),
        build: buildBloc,
        act: (bloc) {
          bloc
            ..add(const EntryFormDigitPressed(1))
            ..add(const EntryFormDoubleZeroPressed())
            ..add(const EntryFormBackspacePressed())
            ..add(const EntryFormClearPressed())
            ..add(const EntryFormQuickAmountAdded(500))
            ..add(EntryFormOccurredAtChanged(occurredAt))
            ..add(const EntryFormPaymentModeChanged(PaymentMode.card))
            ..add(const EntryFormNoteChanged('changed'))
            ..add(const EntryFormKindChanged(EntryKind.expense))
            ..add(const EntryFormCategoryChanged(2))
            ..add(const EntryFormCategoryDialogOpened())
            ..add(const EntryFormCategoryCreated('Groceries'))
            ..add(const EntryFormCategoriesRetryRequested())
            ..add(const EntryFormSubmitted())
            ..add(const EntryFormDeleteRequested());
        },
        expect: () => [],
      );

      blocTest<EntryFormBloc, EntryFormState>(
        'ignores edits while deleting',
        seed: () => EntryFormState(
          occurredAt: fixedNow,
          amount: 1000,
          editingEntry: incomeEntry,
          status: EntryFormStatus.deleting,
        ),
        build: buildBloc,
        act: (bloc) {
          bloc
            ..add(const EntryFormDigitPressed(1))
            ..add(const EntryFormKindChanged(EntryKind.expense))
            ..add(const EntryFormSubmitted())
            ..add(const EntryFormDeleteRequested());
        },
        expect: () => [],
      );

      blocTest<EntryFormBloc, EntryFormState>(
        'ignores edits after success',
        seed: () => EntryFormState(
          occurredAt: fixedNow,
          amount: 1000,
          editingEntry: incomeEntry,
          status: EntryFormStatus.success,
          result: EntryFormResult.updated,
        ),
        build: buildBloc,
        act: (bloc) {
          bloc
            ..add(const EntryFormDigitPressed(1))
            ..add(const EntryFormDeleteRequested());
        },
        expect: () => [],
      );
    });
  });
}

import 'package:burrr/core/constants/app_strings.dart';
import 'package:burrr/core/widgets/category_name_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group(CategoryNameDialog, () {
    Future<void> pumpDialog(
      WidgetTester tester, {
      String title = AppStrings.addCategory,
      String initialName = '',
      bool busy = false,
      String? errorMessage,
      ValueChanged<String>? onSubmit,
      VoidCallback? onCancel,
      bool settle = true,
    }) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CategoryNameDialog(
              title: title,
              confirmLabel: AppStrings.save,
              initialName: initialName,
              busy: busy,
              errorMessage: errorMessage,
              onSubmit: onSubmit ?? (_) {},
              onCancel: onCancel ?? () {},
            ),
          ),
        ),
      );
      if (settle) {
        await tester.pumpAndSettle();
      }
    }

    testWidgets('renders title, prefilled name, and labels', (tester) async {
      await pumpDialog(
        tester,
        title: AppStrings.renameCategory,
        initialName: 'Groceries',
      );

      expect(find.text(AppStrings.renameCategory), findsOneWidget);
      expect(find.text(AppStrings.save), findsOneWidget);
      expect(find.text(AppStrings.cancel), findsOneWidget);
      expect(find.text('Groceries'), findsOneWidget);
    });

    testWidgets('submits the raw typed text', (tester) async {
      String? submitted;
      await pumpDialog(tester, onSubmit: (value) => submitted = value);

      await tester.enterText(find.byType(TextField), '  Food  ');
      await tester.tap(find.text(AppStrings.save));
      await tester.pump();

      expect(submitted, '  Food  ');
    });

    testWidgets('submits when the keyboard done action is used', (
      tester,
    ) async {
      String? submitted;
      await pumpDialog(tester, onSubmit: (value) => submitted = value);

      await tester.enterText(find.byType(TextField), 'Travel');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();

      expect(submitted, 'Travel');
    });

    testWidgets('shows the error message when provided', (tester) async {
      await pumpDialog(tester, errorMessage: AppStrings.validationFailure);

      expect(find.text(AppStrings.validationFailure), findsOneWidget);
    });

    testWidgets('disables the field and actions while busy', (tester) async {
      var submitted = false;
      await pumpDialog(
        tester,
        busy: true,
        onSubmit: (_) => submitted = true,
        settle: false,
      );

      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.enabled, isFalse);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      await tester.tap(find.byType(FilledButton));
      await tester.tap(find.byType(TextButton));
      await tester.pump();

      expect(submitted, isFalse);
    });

    testWidgets('calls onCancel when cancel is tapped', (tester) async {
      var cancelled = false;
      await pumpDialog(tester, onCancel: () => cancelled = true);

      await tester.tap(find.text(AppStrings.cancel));
      await tester.pump();

      expect(cancelled, isTrue);
    });
  });
}

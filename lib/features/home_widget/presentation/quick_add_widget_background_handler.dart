import 'package:burrr/features/home_widget/domain/repositories/quick_add_widget_repository.dart';
import 'package:burrr/features/home_widget/domain/usecases/add_quick_entry.dart';

/// Saves the amount typed into the quick-add widget and reports the result.
///
/// Runs in a headless background isolate started by the Android widget, so it
/// has no UI state and talks to the widget through [QuickAddWidgetRepository].
class QuickAddWidgetBackgroundHandler {
  const QuickAddWidgetBackgroundHandler({
    required QuickAddWidgetRepository repository,
    required AddQuickEntry addQuickEntry,
  }) : _repository = repository,
       _addQuickEntry = addQuickEntry;

  final QuickAddWidgetRepository _repository;
  final AddQuickEntry _addQuickEntry;

  Future<void> handle() async {
    final requestResult = await _repository.getPendingRequest();

    final request = requestResult.fold((_) => null, (value) => value);
    if (request == null) {
      if (requestResult.isLeft()) {
        await _repository.completeSave(success: false);
      }
      return;
    }

    final saveResult = await _addQuickEntry(amount: request.amount);
    await _repository.completeSave(success: saveResult.isRight());
  }
}

import 'package:equatable/equatable.dart';

/// A pending save request sent from the Android quick-add widget.
class QuickAddRequest extends Equatable {
  const QuickAddRequest({required this.widgetId, required this.amount});

  /// The Android app widget instance that started the save.
  final int widgetId;

  /// Whole Bangladeshi Taka typed into the widget.
  final int amount;

  @override
  List<Object> get props => [widgetId, amount];
}

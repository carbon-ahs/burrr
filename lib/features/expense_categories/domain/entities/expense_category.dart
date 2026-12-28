import 'package:equatable/equatable.dart';

/// A category used to group expense entries.
class ExpenseCategory extends Equatable {
  const ExpenseCategory({
    required this.id,
    required this.name,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Built-in default category that entries fall back to.
  static const int othersId = 1;

  final int id;
  final String name;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isOthers => id == othersId;

  @override
  List<Object?> get props => [id, name, createdAt, updatedAt];
}

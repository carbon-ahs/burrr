import 'package:equatable/equatable.dart';

/// A category used to group expense entries.
class ExpenseCategory extends Equatable {
  const ExpenseCategory({
    required this.id,
    required this.name,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
  });

  /// Built-in default category that entries fall back to.
  static const int othersId = 1;

  final int id;
  final String name;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Soft delete marker. `null` while the category is active.
  final DateTime? deletedAt;

  bool get isOthers => id == othersId;

  bool get isDeleted => deletedAt != null;

  @override
  List<Object?> get props => [id, name, createdAt, updatedAt, deletedAt];
}

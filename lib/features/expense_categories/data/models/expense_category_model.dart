import 'package:burrr/core/database/database_tables.dart';
import 'package:burrr/features/expense_categories/domain/entities/expense_category.dart';

/// Maps an [ExpenseCategory] to and from its `expense_categories` table row.
class ExpenseCategoryModel {
  const ExpenseCategoryModel({
    required this.id,
    required this.name,
    required this.createdAt,
    required this.updatedAt,
  });

  factory ExpenseCategoryModel.fromEntity(ExpenseCategory category) {
    return ExpenseCategoryModel(
      id: category.id,
      name: category.name,
      createdAt: category.createdAt,
      updatedAt: category.updatedAt,
    );
  }

  factory ExpenseCategoryModel.fromDatabaseMap(Map<String, Object?> map) {
    return ExpenseCategoryModel(
      id: map[ExpenseCategoryColumns.id]! as int,
      name: map[ExpenseCategoryColumns.name]! as String,
      createdAt: _dateTimeFromMilliseconds(
        map[ExpenseCategoryColumns.createdAt],
      ),
      updatedAt: _dateTimeFromMilliseconds(
        map[ExpenseCategoryColumns.updatedAt],
      ),
    );
  }

  final int id;
  final String name;
  final DateTime createdAt;
  final DateTime updatedAt;

  Map<String, Object?> toDatabaseMap() {
    return {
      ExpenseCategoryColumns.id: id,
      ExpenseCategoryColumns.name: name,
      ExpenseCategoryColumns.createdAt: createdAt.millisecondsSinceEpoch,
      ExpenseCategoryColumns.updatedAt: updatedAt.millisecondsSinceEpoch,
    };
  }

  ExpenseCategory toEntity() {
    return ExpenseCategory(
      id: id,
      name: name,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  static DateTime _dateTimeFromMilliseconds(Object? value) {
    return DateTime.fromMillisecondsSinceEpoch(value! as int);
  }
}

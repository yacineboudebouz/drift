import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../../shared/services/database/app_database.dart';
import '../../domain/domain.dart';

const Uuid _uuid = Uuid();

extension CategoryRowMapping on CategoryRow {
  Category toDomain() => Category(
    id: id,
    name: name,
    hue: hue,
    sortIndex: sortIndex,
  );
}

CategoriesCompanion categoryToCompanion(Category category) =>
    CategoriesCompanion(
      id: Value<String>(category.id),
      name: Value<String>(category.name),
      hue: Value<double>(category.hue),
        sortIndex: Value<int>(category.sortIndex),
    );

/// Categories, and the one rule that makes deleting them safe.
final class CategoryRepository {
  CategoryRepository(this._db);

  final AppDatabase _db;

  Stream<List<Category>> watchAll() {
    final $CategoriesTable table = _db.categories;
    final query = _db.select(table)
      ..orderBy(<OrderingTerm Function($CategoriesTable)>[
        (t) => OrderingTerm.asc(t.sortIndex),
        (t) => OrderingTerm.asc(t.name),
      ]);
    return query.watch().map(
      (List<CategoryRow> rows) => rows
          .map((CategoryRow row) => row.toDomain())
          .toList(growable: false),
    );
  }

  /// Creates a category, returning null when the name is blank or already taken.
  ///
  /// Duplicates are refused rather than merged: two categories called "Health" is a
  /// mistake the user cannot undo once habits are filed under both.
  Future<String?> create({
    required String name,
    required double hue,
  }) async {
    final String trimmed = name.trim();
    if (trimmed.isEmpty) {
      return null;
    }
    final List<Category> existing = await watchAll().first;
    final String lower = trimmed.toLowerCase();
    for (final Category category in existing) {
      if (category.name.toLowerCase() == lower) {
        return null;
      }
    }

    final String id = _uuid.v4();
    await _db
        .into(_db.categories)
        .insert(
          categoryToCompanion(
            Category(
              id: id,
              name: trimmed,
              hue: hue,
                        sortIndex: existing.length,
            ),
          ),
        );
    return id;
  }

  Future<void> rename(String id, String name) async {
    final String trimmed = name.trim();
    if (trimmed.isEmpty) {
      return;
    }
    final $CategoriesTable table = _db.categories;
    final query = _db.update(table)..where((t) => t.id.equals(id));
    await query.write(CategoriesCompanion(name: Value<String>(trimmed)));
  }

  /// Deletes a category and un-files its habits.
  ///
  /// The un-filing is not optional. `habits.category_id` has no foreign key — it is a
  /// plain column so a habit can exist before its category does — so nothing would
  /// stop it pointing at a category that no longer exists. Both statements go in one
  /// transaction so no habit is ever briefly filed under a ghost.
  Future<void> delete(String id) async {
    final $CategoriesTable categories = _db.categories;
    final $HabitsTable habits = _db.habits;

    await _db.transaction(() async {
      await (_db.update(habits)..where((t) => t.categoryId.equals(id))).write(
        const HabitsCompanion(categoryId: Value<String?>(null)),
      );
      await (_db.delete(categories)..where((t) => t.id.equals(id))).go();
    });
  }

  /// Files a habit under a category, or clears it with null.
  Future<void> assignToHabit({
    required String habitId,
    required String? categoryId,
  }) async {
    final $HabitsTable habits = _db.habits;
    await (_db.update(habits)..where((t) => t.id.equals(habitId))).write(
      HabitsCompanion(categoryId: Value<String?>(categoryId)),
    );
  }
}

import 'package:drift/drift.dart';

/// Cached versioned Indian food & recipe catalog items (NUT-001 / TASK 033A).
class LocalNutritionCatalogItems extends Table {
  TextColumn get id => text()();
  TextColumn get recordKind => text()(); // 'food_item' | 'recipe'
  TextColumn get name => text()();
  TextColumn get category => text()();
  TextColumn get regionTag => text().nullable()();
  TextColumn get sourceOrigin => text()();
  IntColumn get sourcePriorityRank => integer()();
  TextColumn get reviewStatus => text()();
  TextColumn get catalogVersion => text()();
  BoolColumn get isSeedData => boolean().withDefault(const Constant(true))();
  TextColumn get payloadJson => text()();
  BoolColumn get isDeleted => boolean().withDefault(const Constant(false))();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Tracks applied catalog version and delta metadata in Drift.
class LocalNutritionCatalogVersions extends Table {
  TextColumn get catalogKey => text()();
  TextColumn get currentVersion => text()();
  DateTimeColumn get appliedAt => dateTime()();
  IntColumn get totalItems => integer()();
  IntColumn get seedItemCount => integer()();

  @override
  Set<Column> get primaryKey => {catalogKey};
}

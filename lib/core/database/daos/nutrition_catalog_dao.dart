import 'package:drift/drift.dart';
import 'package:fitkarma/core/database/app_database.dart';
import 'package:fitkarma/core/database/tables/nutrition_catalog_table.dart';

part 'nutrition_catalog_dao.g.dart';

@DriftAccessor(
  tables: [LocalNutritionCatalogItems, LocalNutritionCatalogVersions],
)
class NutritionCatalogDao extends DatabaseAccessor<AppDatabase>
    with _$NutritionCatalogDaoMixin {
  NutritionCatalogDao(super.db);

  Future<void> upsertItemsBatch(
    List<LocalNutritionCatalogItemsCompanion> items,
  ) async {
    await batch((b) {
      b.insertAllOnConflictUpdate(localNutritionCatalogItems, items);
    });
  }

  Future<void> softDeleteIds(
    List<String> ids,
    String version,
    DateTime updatedAt,
  ) async {
    if (ids.isEmpty) return;
    await (update(localNutritionCatalogItems)
          ..where((t) => t.id.isIn(ids)))
        .write(
          LocalNutritionCatalogItemsCompanion(
            isDeleted: const Value(true),
            catalogVersion: Value(version),
            updatedAt: Value(updatedAt),
          ),
        );
  }

  Future<List<LocalNutritionCatalogItem>> getAllActiveItems() {
    return (select(localNutritionCatalogItems)
          ..where((t) => t.isDeleted.equals(false)))
        .get();
  }

  Future<LocalNutritionCatalogItem?> getItemById(String id) {
    return (select(localNutritionCatalogItems)
          ..where((t) => t.id.equals(id)))
        .getSingleOrNull();
  }

  Future<List<LocalNutritionCatalogItem>> searchActiveByName(String query) {
    final pattern = '%${query.trim()}%';
    return (select(localNutritionCatalogItems)
          ..where(
            (t) => t.isDeleted.equals(false) & t.name.like(pattern),
          ))
        .get();
  }

  Future<LocalNutritionCatalogVersion?> getVersionState(String catalogKey) {
    return (select(localNutritionCatalogVersions)
          ..where((t) => t.catalogKey.equals(catalogKey)))
        .getSingleOrNull();
  }

  Future<void> upsertVersionState(
    LocalNutritionCatalogVersionsCompanion entry,
  ) {
    return into(localNutritionCatalogVersions).insertOnConflictUpdate(entry);
  }
}

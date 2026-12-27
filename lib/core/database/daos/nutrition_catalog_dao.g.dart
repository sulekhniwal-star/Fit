// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'nutrition_catalog_dao.dart';

// ignore_for_file: type=lint
mixin _$NutritionCatalogDaoMixin on DatabaseAccessor<AppDatabase> {
  $LocalNutritionCatalogItemsTable get localNutritionCatalogItems =>
      attachedDatabase.localNutritionCatalogItems;
  $LocalNutritionCatalogVersionsTable get localNutritionCatalogVersions =>
      attachedDatabase.localNutritionCatalogVersions;
  NutritionCatalogDaoManager get managers => NutritionCatalogDaoManager(this);
}

class NutritionCatalogDaoManager {
  final _$NutritionCatalogDaoMixin _db;
  NutritionCatalogDaoManager(this._db);
  $$LocalNutritionCatalogItemsTableTableManager
  get localNutritionCatalogItems =>
      $$LocalNutritionCatalogItemsTableTableManager(
        _db.attachedDatabase,
        _db.localNutritionCatalogItems,
      );
  $$LocalNutritionCatalogVersionsTableTableManager
  get localNutritionCatalogVersions =>
      $$LocalNutritionCatalogVersionsTableTableManager(
        _db.attachedDatabase,
        _db.localNutritionCatalogVersions,
      );
}

import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:fitkarma/core/database/app_database.dart';
import 'package:fitkarma/features/nutrition/domain/catalog/catalog_models.dart';
import 'package:fitkarma/features/nutrition/domain/models/food_item.dart';
import 'package:fitkarma/features/nutrition/domain/models/nutrition_portion.dart';
import 'package:fitkarma/features/nutrition/domain/models/recipe.dart';

/// Imports versioned Indian food catalog bundles into Drift with source
/// priority enforcement and coverage reporting (TASK 033A).
class IndianCatalogImporter {
  final AppDatabase _db;
  final DateTime Function() _nowUtc;

  IndianCatalogImporter(this._db, {DateTime Function()? nowUtc})
    : _nowUtc = nowUtc ?? (() => DateTime.now().toUtc());

  Future<CatalogImportResult> importDelta(CatalogDeltaBundle bundle) async {
    return _db.runInTransaction(() async {
      final dao = _db.nutritionCatalogDao;
      final existingVersion = await dao.getVersionState(bundle.catalogKey);
      if (existingVersion != null &&
          existingVersion.currentVersion == bundle.version) {
        return CatalogImportResult(
          version: bundle.version,
          appliedUpserts: 0,
          skippedLowerPriorityCount: 0,
          appliedDeletes: 0,
          skippedAlreadyApplied: true,
        );
      }

      final existingItems = {
        for (final row in await dao.getAllActiveItems()) row.id: row,
      };

      final now = _nowUtc();
      final toUpsert = <LocalNutritionCatalogItemsCompanion>[];
      var skippedLowerPriority = 0;

      for (final env in bundle.upserts) {
        final current = existingItems[env.id];
        if (current != null &&
            env.sourceTier.priorityRank > current.sourcePriorityRank) {
          // Enforce Brain/data_sources.md: never overwrite higher-priority source
          // (e.g. official API / licensed) with lower-priority source (e.g. seed).
          skippedLowerPriority++;
          continue;
        }

        final payload = env.foodItem != null
            ? env.foodItem!.toJson()
            : env.recipe!.toJson();

        toUpsert.add(
          LocalNutritionCatalogItemsCompanion.insert(
            id: env.id,
            recordKind: env.recordKind,
            name: env.name,
            category: env.category.name,
            regionTag: Value(env.regionTag),
            sourceOrigin: env.sourceTier.name,
            sourcePriorityRank: env.sourceTier.priorityRank,
            reviewStatus: env.reviewStatus.name,
            catalogVersion: env.catalogVersion,
            isSeedData: Value(env.isSeedData),
            payloadJson: jsonEncode(payload),
            isDeleted: const Value(false),
            updatedAt: now,
          ),
        );
      }

      if (toUpsert.isNotEmpty) {
        await dao.upsertItemsBatch(toUpsert);
      }

      var deletedCount = 0;
      if (bundle.deletedIds.isNotEmpty) {
        await dao.softDeleteIds(bundle.deletedIds, bundle.version, now);
        deletedCount = bundle.deletedIds.length;
      }

      final activeAfter = await dao.getAllActiveItems();
      final seedCount = activeAfter.where((r) => r.isSeedData).length;
      await dao.upsertVersionState(
        LocalNutritionCatalogVersionsCompanion.insert(
          catalogKey: bundle.catalogKey,
          currentVersion: bundle.version,
          appliedAt: now,
          totalItems: activeAfter.length,
          seedItemCount: seedCount,
        ),
      );

      return CatalogImportResult(
        version: bundle.version,
        appliedUpserts: toUpsert.length,
        skippedLowerPriorityCount: skippedLowerPriority,
        appliedDeletes: deletedCount,
      );
    });
  }

  Future<List<FoodItem>> getCachedFoodItems() async {
    final rows = await _db.nutritionCatalogDao.getAllActiveItems();
    return rows
        .where((r) => r.recordKind == 'food_item')
        .map(
          (r) => FoodItem.fromJson(
            jsonDecode(r.payloadJson) as Map<String, dynamic>,
          ),
        )
        .toList(growable: false);
  }

  Future<List<IndianRecipe>> getCachedRecipes() async {
    final rows = await _db.nutritionCatalogDao.getAllActiveItems();
    return rows
        .where((r) => r.recordKind == 'recipe')
        .map(
          (r) => IndianRecipe.fromJson(
            jsonDecode(r.payloadJson) as Map<String, dynamic>,
          ),
        )
        .toList(growable: false);
  }

  Future<List<LocalNutritionCatalogItem>> searchCached(String query) {
    return _db.nutritionCatalogDao.searchActiveByName(query);
  }

  Future<CatalogCoverageReport> generateCoverageReport({
    String catalogKey = 'indian_food_catalog',
  }) async {
    final dao = _db.nutritionCatalogDao;
    final versionState = await dao.getVersionState(catalogKey);
    final rows = await dao.getAllActiveItems();

    var foodItems = 0;
    var recipes = 0;
    var seedCount = 0;
    var verifiedCount = 0;
    var missingSugar = 0;
    var missingSodium = 0;
    var missingFiber = 0;
    final cuisines = <String, int>{};
    final categories = <IndianFoodCategory, int>{};
    final tiers = <CatalogSourceTier, int>{};

    for (final row in rows) {
      if (row.isSeedData) seedCount++;
      if (row.reviewStatus == CatalogReviewStatus.verified.name) {
        verifiedCount++;
      }

      final region = row.regionTag ?? 'Unspecified';
      cuisines[region] = (cuisines[region] ?? 0) + 1;

      final cat = IndianFoodCategory.fromName(row.category);
      categories[cat] = (categories[cat] ?? 0) + 1;

      final tier = CatalogSourceTier.fromRank(row.sourcePriorityRank);
      tiers[tier] = (tiers[tier] ?? 0) + 1;

      final json = jsonDecode(row.payloadJson) as Map<String, dynamic>;
      if (row.recordKind == 'food_item') {
        foodItems++;
        final item = FoodItem.fromJson(json);
        if (item.nutritionPer100g.sugarGrams == null) missingSugar++;
        if (item.nutritionPer100g.sodiumMg == null) missingSodium++;
        if (item.nutritionPer100g.fiberGrams == 0) missingFiber++;
      } else {
        recipes++;
        final recipe = IndianRecipe.fromJson(json);
        final total = recipe.totalNutrition;
        if (total.sugarGrams == null) missingSugar++;
        if (total.sodiumMg == null) missingSodium++;
        if (total.fiberGrams == 0) missingFiber++;
      }
    }

    return CatalogCoverageReport(
      catalogVersion: versionState?.currentVersion ?? 'uninitialized',
      totalFoodItems: foodItems,
      totalRecipes: recipes,
      seedRecordCount: seedCount,
      verifiedRecordCount: verifiedCount,
      cuisinesByRegion: cuisines,
      countsByCategory: categories,
      missingSugarCount: missingSugar,
      missingSodiumCount: missingSodium,
      missingFiberCount: missingFiber,
      sourceTierBreakdown: tiers,
    );
  }
}

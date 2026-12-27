import 'package:fitkarma/core/database/app_database.dart';
import 'package:fitkarma/features/nutrition/data/catalog/indian_catalog_importer.dart';
import 'package:fitkarma/features/nutrition/data/catalog/seed_catalog_generator.dart';
import 'package:fitkarma/features/nutrition/domain/catalog/catalog_models.dart';
import 'package:fitkarma/features/nutrition/domain/models/food_item.dart';
import 'package:fitkarma/features/nutrition/domain/models/nutrition_portion.dart';
import 'package:fitkarma/features/nutrition/domain/models/nutrition_provenance.dart';
import 'package:fitkarma/features/nutrition/domain/models/nutrition_values.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final t0 = DateTime.utc(2026, 12, 27, 15, 0, 0);

  group('Indian Food Catalog Import, Versioning & Drift Cache (TASK 033A)', () {
    test('imports 500+ seeded recipes/foods into Drift, caches locally, and produces coverage report', () async {
      final db = AppDatabase.forTesting();
      addTearDown(db.close);
      final importer = IndianCatalogImporter(db, nowUtc: () => t0);

      final bundle = SeedCatalogGenerator.buildInitial500PlusBundle();
      expect(bundle.upserts.length, greaterThanOrEqualTo(500));

      final importRes = (await importer.importDelta(bundle));
      expect(importRes.skippedAlreadyApplied, isFalse);
      expect(importRes.appliedUpserts, bundle.upserts.length);

      // Re-importing the exact same version is idempotently skipped
      final duplicateRes = await importer.importDelta(bundle);
      expect(duplicateRes.skippedAlreadyApplied, isTrue);
      expect(duplicateRes.appliedUpserts, 0);

      // Query cached Drift items
      final foods = await importer.getCachedFoodItems();
      final recipes = await importer.getCachedRecipes();
      expect(foods.length, 16);
      expect(recipes.length, greaterThanOrEqualTo(500));

      final searchMatches = await importer.searchCached('Roti');
      expect(searchMatches, isNotEmpty);

      // Coverage report
      final report = await importer.generateCoverageReport();
      expect(report.catalogVersion, '2026.12.seed-1');
      expect(report.totalFoodItems, 16);
      expect(report.totalRecipes, greaterThanOrEqualTo(500));
      expect(report.seedRecordCount, report.totalRecords);
      expect(report.verifiedRecordCount, 0);
      expect(report.cuisinesByRegion.keys, containsAll([
        'North Indian',
        'South Indian',
        'West Indian',
        'East Indian',
        'Pan-Indian',
      ]));
      expect(report.countsByCategory[IndianFoodCategory.streetFood], isPositive);
      expect(
        report.countsByCategory[IndianFoodCategory.sweetsAndFestival],
        isPositive,
      );
      expect(report.missingSugarCount, greaterThan(0));
      expect(report.missingSodiumCount, greaterThan(0));
      expect(
        report.sourceTierBreakdown[CatalogSourceTier.seedMockData],
        report.totalRecords,
      );
    });

    test('enforces Brain/data_sources.md source priority and applies delta deletes', () async {
      final db = AppDatabase.forTesting();
      addTearDown(db.close);
      final importer = IndianCatalogImporter(db, nowUtc: () => t0);

      // 1. Import initial seed catalog
      await importer.importDelta(
        SeedCatalogGenerator.buildInitial500PlusBundle(version: 'v1'),
      );

      // 2. Delta v2: upgrade seed_roti with officialApi verified data & delete seed_rec_0001
      const officialRoti = FoodItem(
        id: 'seed_roti',
        name: 'Whole Wheat Roti (IFCT Verified)',
        category: IndianFoodCategory.breads,
        regionTag: 'Pan-Indian',
        nutritionPer100g: NutritionValues(
          caloriesKcal: 264,
          proteinGrams: 8.5,
          carbsGrams: 52.0,
          fatGrams: 2.2,
          fiberGrams: 7.5,
          sugarGrams: 1.2,
          sodiumMg: 120.0,
        ),
        provenance: NutritionProvenance(
          origin: NutritionDataOrigin.ifct,
          sourceName: 'ICMR-NIN IFCT Official API',
          isSeedData: false,
          datasetVersion: 'ifct-2017',
        ),
        confidence: NutritionConfidence(
          level: ConfidenceLevel.high,
          score: 0.95,
        ),
      );

      final v2Res = await importer.importDelta(
        const CatalogDeltaBundle(
          version: 'v2',
          baseVersion: 'v1',
          upserts: [
            CatalogRecordEnvelope.food(
              foodItem: officialRoti,
              sourceTier: CatalogSourceTier.officialApi,
              attribution: 'ICMR-NIN IFCT Official API',
              catalogVersion: 'v2',
              reviewStatus: CatalogReviewStatus.verified,
            ),
          ],
          deletedIds: ['seed_rec_0001'],
        ),
      );
      expect(v2Res.appliedUpserts, 1);
      expect(v2Res.appliedDeletes, 1);
      expect(await db.nutritionCatalogDao.getItemById('seed_rec_0001')
          .then((r) => r?.isDeleted), isTrue);

      // 3. Delta v3: lower-priority seedMockData must NOT overwrite officialApi
      final v3Res = await importer.importDelta(
        CatalogDeltaBundle(
          version: 'v3',
          baseVersion: 'v2',
          upserts: [
            CatalogRecordEnvelope.food(
              foodItem: officialRoti.copyWithPlaceholderName(),
              sourceTier: CatalogSourceTier.seedMockData,
              attribution: 'Lower priority seed',
              catalogVersion: 'v3',
              reviewStatus: CatalogReviewStatus.seedPlaceholder,
            ),
          ],
        ),
      );
      expect(v3Res.skippedLowerPriorityCount, 1);
      expect(v3Res.appliedUpserts, 0);

      final report = await importer.generateCoverageReport();
      expect(report.catalogVersion, 'v3');
      expect(report.verifiedRecordCount, 1);
      expect(report.sourceTierBreakdown[CatalogSourceTier.officialApi], 1);
    });
  });
}

extension on FoodItem {
  FoodItem copyWithPlaceholderName() => FoodItem(
    id: id,
    name: 'Downgraded Seed Name',
    category: category,
    regionTag: regionTag,
    nutritionPer100g: nutritionPer100g,
    provenance: const NutritionProvenance.seed(),
    confidence: confidence,
  );
}

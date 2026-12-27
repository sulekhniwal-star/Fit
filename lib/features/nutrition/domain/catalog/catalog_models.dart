import 'package:fitkarma/features/nutrition/domain/models/food_item.dart';
import 'package:fitkarma/features/nutrition/domain/models/nutrition_portion.dart';
import 'package:fitkarma/features/nutrition/domain/models/recipe.dart';

/// Source priority order per Brain/data_sources.md:
/// Official APIs -> licensed datasets -> open datasets -> permitted scraping -> seed.
enum CatalogSourceTier {
  officialApi(1, 'Official API'),
  licensedDataset(2, 'Licensed Dataset'),
  openDataset(3, 'Open Dataset'),
  permittedScraping(4, 'Permitted Scraping'),
  seedMockData(5, 'Seed / Mock Data');

  final int priorityRank;
  final String label;

  const CatalogSourceTier(this.priorityRank, this.label);

  static CatalogSourceTier fromRank(int rank) {
    return CatalogSourceTier.values.firstWhere(
      (e) => e.priorityRank == rank,
      orElse: () => CatalogSourceTier.seedMockData,
    );
  }
}

enum CatalogReviewStatus {
  verified,
  pendingReview,
  seedPlaceholder,
  rejected;

  static CatalogReviewStatus fromName(String? value) {
    return CatalogReviewStatus.values.firstWhere(
      (e) => e.name == value,
      orElse: () => CatalogReviewStatus.seedPlaceholder,
    );
  }
}

/// Versioned envelope carrying provenance, attribution, and review status.
class CatalogRecordEnvelope {
  final FoodItem? foodItem;
  final IndianRecipe? recipe;
  final CatalogSourceTier sourceTier;
  final String attribution;
  final String catalogVersion;
  final CatalogReviewStatus reviewStatus;

  const CatalogRecordEnvelope.food({
    required FoodItem this.foodItem,
    required this.sourceTier,
    required this.attribution,
    required this.catalogVersion,
    required this.reviewStatus,
  }) : recipe = null;

  const CatalogRecordEnvelope.recipe({
    required IndianRecipe this.recipe,
    required this.sourceTier,
    required this.attribution,
    required this.catalogVersion,
    required this.reviewStatus,
  }) : foodItem = null;

  String get id => foodItem?.id ?? recipe!.id;
  String get recordKind => foodItem != null ? 'food_item' : 'recipe';
  String get name => foodItem?.name ?? recipe!.name;
  IndianFoodCategory get category => foodItem?.category ?? recipe!.category;
  String? get regionTag => foodItem?.regionTag ?? recipe!.regionTag;
  bool get isSeedData =>
      foodItem?.provenance.isSeedData ?? recipe!.provenance.isSeedData;
}

class CatalogDeltaBundle {
  final String catalogKey;
  final String version;
  final String? baseVersion;
  final List<CatalogRecordEnvelope> upserts;
  final List<String> deletedIds;

  const CatalogDeltaBundle({
    this.catalogKey = 'indian_food_catalog',
    required this.version,
    this.baseVersion,
    required this.upserts,
    this.deletedIds = const [],
  });
}

class CatalogImportResult {
  final String version;
  final int appliedUpserts;
  final int skippedLowerPriorityCount;
  final int appliedDeletes;
  final bool skippedAlreadyApplied;

  const CatalogImportResult({
    required this.version,
    required this.appliedUpserts,
    required this.skippedLowerPriorityCount,
    required this.appliedDeletes,
    this.skippedAlreadyApplied = false,
  });
}

class CatalogCoverageReport {
  final String catalogVersion;
  final int totalFoodItems;
  final int totalRecipes;
  final int seedRecordCount;
  final int verifiedRecordCount;
  final Map<String, int> cuisinesByRegion;
  final Map<IndianFoodCategory, int> countsByCategory;
  final int missingSugarCount;
  final int missingSodiumCount;
  final int missingFiberCount;
  final Map<CatalogSourceTier, int> sourceTierBreakdown;

  const CatalogCoverageReport({
    required this.catalogVersion,
    required this.totalFoodItems,
    required this.totalRecipes,
    required this.seedRecordCount,
    required this.verifiedRecordCount,
    required this.cuisinesByRegion,
    required this.countsByCategory,
    required this.missingSugarCount,
    required this.missingSodiumCount,
    required this.missingFiberCount,
    required this.sourceTierBreakdown,
  });

  int get totalRecords => totalFoodItems + totalRecipes;
}

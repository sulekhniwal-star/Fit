/// Provenance source classification for nutrition records (NUT-001).
enum NutritionDataOrigin {
  /// ICMR-NIN Indian Food Composition Tables (reserved for verified dataset).
  ifct,
  usda,
  packagedLabel,
  userCustom,
  aiEstimate,
  /// Clearly marked placeholder/mock seed data when authoritative dataset is not yet connected.
  seedMockData;

  static NutritionDataOrigin fromName(String? value) {
    return NutritionDataOrigin.values.firstWhere(
      (e) => e.name == value,
      orElse: () => NutritionDataOrigin.seedMockData,
    );
  }
}

enum ConfidenceLevel {
  high,
  medium,
  low;

  static ConfidenceLevel fromName(String? value) {
    return ConfidenceLevel.values.firstWhere(
      (e) => e.name == value,
      orElse: () => ConfidenceLevel.low,
    );
  }
}

class NutritionConfidence {
  final ConfidenceLevel level;
  final double score;
  final String? reason;

  const NutritionConfidence({
    required this.level,
    required this.score,
    this.reason,
  });

  Map<String, dynamic> toJson() => {
    'level': level.name,
    'score': score,
    if (reason != null) 'reason': reason,
  };

  factory NutritionConfidence.fromJson(Map<String, dynamic> json) {
    return NutritionConfidence(
      level: ConfidenceLevel.fromName(json['level'] as String?),
      score: (json['score'] as num).toDouble(),
      reason: json['reason'] as String?,
    );
  }
}

class NutritionProvenance {
  final NutritionDataOrigin origin;
  final String sourceName;
  final bool isSeedData;
  final String? datasetVersion;
  final String? externalId;
  final String? notes;

  const NutritionProvenance({
    required this.origin,
    required this.sourceName,
    required this.isSeedData,
    this.datasetVersion,
    this.externalId,
    this.notes,
  });

  const NutritionProvenance.seed({
    this.sourceName = 'SEED_TEST_DATA (Placeholder — Not authoritative IFCT)',
    this.datasetVersion = 'seed-v1',
    this.notes = 'Mock/seed data for development & testing only.',
  }) : origin = NutritionDataOrigin.seedMockData,
       isSeedData = true,
       externalId = null;

  Map<String, dynamic> toJson() => {
    'origin': origin.name,
    'source_name': sourceName,
    'is_seed_data': isSeedData,
    if (datasetVersion != null) 'dataset_version': datasetVersion,
    if (externalId != null) 'external_id': externalId,
    if (notes != null) 'notes': notes,
  };

  factory NutritionProvenance.fromJson(Map<String, dynamic> json) {
    return NutritionProvenance(
      origin: NutritionDataOrigin.fromName(json['origin'] as String?),
      sourceName: json['source_name'] as String,
      isSeedData: (json['is_seed_data'] as bool?) ?? true,
      datasetVersion: json['dataset_version'] as String?,
      externalId: json['external_id'] as String?,
      notes: json['notes'] as String?,
    );
  }
}

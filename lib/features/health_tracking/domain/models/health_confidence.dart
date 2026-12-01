enum HealthConfidenceLevel {
  clinical,
  high,
  moderate,
  low,
  estimated;

  static HealthConfidenceLevel fromName(String? value) {
    return HealthConfidenceLevel.values.firstWhere(
      (e) => e.name == value,
      orElse: () => HealthConfidenceLevel.moderate,
    );
  }
}

/// Explicit confidence & uncertainty metadata for health observations (ADR-034).
class HealthConfidence {
  final double score;
  final HealthConfidenceLevel level;
  final bool isUserVerified;
  final String? uncertaintyNote;

  HealthConfidence({
    required this.score,
    required this.level,
    this.isUserVerified = false,
    this.uncertaintyNote,
  }) {
    if (!score.isFinite || score < 0.0 || score > 1.0) {
      throw ArgumentError.value(
        score,
        'score',
        'Confidence score must be between 0.0 and 1.0.',
      );
    }
  }

  factory HealthConfidence.high({bool isUserVerified = true}) =>
      HealthConfidence(
        score: 0.95,
        level: HealthConfidenceLevel.high,
        isUserVerified: isUserVerified,
      );

  factory HealthConfidence.estimated({String? note}) => HealthConfidence(
    score: 0.5,
    level: HealthConfidenceLevel.estimated,
    isUserVerified: false,
    uncertaintyNote: note,
  );

  Map<String, dynamic> toJson() => {
    'score': score,
    'level': level.name,
    'is_user_verified': isUserVerified,
    if (uncertaintyNote != null) 'uncertainty_note': uncertaintyNote,
  };

  factory HealthConfidence.fromJson(Map<String, dynamic> json) {
    return HealthConfidence(
      score: (json['score'] as num).toDouble(),
      level: HealthConfidenceLevel.fromName(json['level'] as String?),
      isUserVerified: (json['is_user_verified'] as bool?) ?? false,
      uncertaintyNote: json['uncertainty_note'] as String?,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HealthConfidence &&
          runtimeType == other.runtimeType &&
          score == other.score &&
          level == other.level &&
          isUserVerified == other.isUserVerified &&
          uncertaintyNote == other.uncertaintyNote;

  @override
  int get hashCode =>
      Object.hash(score, level, isUserVerified, uncertaintyNote);
}

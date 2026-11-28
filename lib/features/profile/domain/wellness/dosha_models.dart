/// Classical Ayurvedic Dosha tendencies (traditional wellness layer only).
enum DoshaType { vata, pitta, kapha }

/// Constitutional outcome computed by [DoshaWellnessService].
enum DoshaConstitution {
  vataDominant,
  pittaDominant,
  kaphaDominant,
  vataPitta,
  pittaKapha,
  vataKapha,
  tridoshic,
}

/// Seven classical Prakriti dimensions documented in ADR-025.
enum PrakritiDimension {
  physicalFrame,
  skinAndTemperature,
  appetiteAndDigestion,
  physicalEnergy,
  sleepPattern,
  stressResponse,
  climateAffinity,
}

class DoshaQuestionOption {
  final DoshaType dosha;
  final String label;

  const DoshaQuestionOption({required this.dosha, required this.label});
}

class DoshaQuestion {
  final PrakritiDimension dimension;
  final String prompt;
  final List<DoshaQuestionOption> options;

  const DoshaQuestion({
    required this.dimension,
    required this.prompt,
    required this.options,
  });
}

class DoshaScoreBreakdown {
  final int vataPoints;
  final int pittaPoints;
  final int kaphaPoints;
  final int totalPoints;
  final double vataPercent;
  final double pittaPercent;
  final double kaphaPercent;
  final DoshaConstitution constitution;
  final DoshaType primaryDosha;
  final DoshaType? secondaryDosha;

  const DoshaScoreBreakdown({
    required this.vataPoints,
    required this.pittaPoints,
    required this.kaphaPoints,
    required this.totalPoints,
    required this.vataPercent,
    required this.pittaPercent,
    required this.kaphaPercent,
    required this.constitution,
    required this.primaryDosha,
    this.secondaryDosha,
  });
}

/// Lifestyle/wellness recommendation explicitly tagged as non-medical.
class WellnessRecommendation {
  final String title;
  final String category;
  final String guidance;
  final bool isMedicalClaim;

  const WellnessRecommendation({
    required this.title,
    required this.category,
    required this.guidance,
    this.isMedicalClaim = false,
  }) : assert(!isMedicalClaim, 'Ayurveda recommendations must not make medical claims.');
}

/// Separate traditional wellness profile decoupled from clinical biometrics
/// (BMR, TDEE, BMI, and macro targets remain invariant to this model).
class WellnessProfile {
  static const String nonMedicalDisclaimer =
      'FitKarma Ayurvedic insights provide traditional lifestyle, dietary quality, '
      'and daily routine self-reflection suggestions. They are NOT clinical diagnoses, '
      'medical treatments, or healthcare advice. Always consult a licensed physician '
      'for any medical or nutritional concerns.';

  final String userId;
  final Map<PrakritiDimension, DoshaType> answers;
  final DoshaScoreBreakdown? scoreBreakdown;
  final bool isSkipped;
  final List<WellnessRecommendation> recommendations;
  final DateTime updatedAt;

  const WellnessProfile({
    required this.userId,
    this.answers = const {},
    this.scoreBreakdown,
    this.isSkipped = false,
    this.recommendations = const [],
    required this.updatedAt,
  });

  bool get hasResult => !isSkipped && scoreBreakdown != null;

  WellnessProfile copyWith({
    String? userId,
    Map<PrakritiDimension, DoshaType>? answers,
    DoshaScoreBreakdown? scoreBreakdown,
    bool clearScoreBreakdown = false,
    bool? isSkipped,
    List<WellnessRecommendation>? recommendations,
    DateTime? updatedAt,
  }) {
    return WellnessProfile(
      userId: userId ?? this.userId,
      answers: answers ?? this.answers,
      scoreBreakdown: clearScoreBreakdown
          ? null
          : (scoreBreakdown ?? this.scoreBreakdown),
      isSkipped: isSkipped ?? this.isSkipped,
      recommendations: recommendations ?? this.recommendations,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

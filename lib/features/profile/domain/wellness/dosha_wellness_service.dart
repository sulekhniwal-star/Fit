import 'package:fitkarma/core/errors/failure.dart';
import 'package:fitkarma/core/errors/result.dart';
import 'package:fitkarma/features/profile/domain/wellness/dosha_models.dart';

/// Deterministic Ayurveda / Prakriti scoring engine per ADR-025.
///
/// Operates strictly as an advisory self-reflection layer and never modifies
/// evidence-based clinical calculations (BMR, TDEE, BMI, or macro targets).
class DoshaWellnessService {
  const DoshaWellnessService();

  static const double tridoshicRangeThresholdPercent = 15.0;
  static const double tridoshicMinBandPercent = 25.0;
  static const double tridoshicMaxBandPercent = 40.0;
  static const double dualDoshaGapThresholdPercent = 15.0;

  static const List<DoshaQuestion> questions = [
    DoshaQuestion(
      dimension: PrakritiDimension.physicalFrame,
      prompt: 'How would you describe your natural physical build?',
      options: [
        DoshaQuestionOption(
          dosha: DoshaType.vata,
          label: 'Lean, light frame with prominent joints',
        ),
        DoshaQuestionOption(
          dosha: DoshaType.pitta,
          label: 'Medium, athletic, proportionate build',
        ),
        DoshaQuestionOption(
          dosha: DoshaType.kapha,
          label: 'Broad, sturdy, grounded frame',
        ),
      ],
    ),
    DoshaQuestion(
      dimension: PrakritiDimension.skinAndTemperature,
      prompt: 'How does your skin and body temperature usually feel?',
      options: [
        DoshaQuestionOption(
          dosha: DoshaType.vata,
          label: 'Cool hands/feet and dry skin',
        ),
        DoshaQuestionOption(
          dosha: DoshaType.pitta,
          label: 'Warm body temperature and sensitive skin',
        ),
        DoshaQuestionOption(
          dosha: DoshaType.kapha,
          label: 'Cool, smooth, naturally hydrated skin',
        ),
      ],
    ),
    DoshaQuestion(
      dimension: PrakritiDimension.appetiteAndDigestion,
      prompt: 'What is your typical appetite pattern?',
      options: [
        DoshaQuestionOption(
          dosha: DoshaType.vata,
          label: 'Variable appetite; sometimes forget to eat',
        ),
        DoshaQuestionOption(
          dosha: DoshaType.pitta,
          label: 'Strong, regular appetite; irritable if meals are delayed',
        ),
        DoshaQuestionOption(
          dosha: DoshaType.kapha,
          label: 'Steady, mild appetite; comfortable skipping a meal',
        ),
      ],
    ),
    DoshaQuestion(
      dimension: PrakritiDimension.physicalEnergy,
      prompt: 'How does your daily energy tend to flow?',
      options: [
        DoshaQuestionOption(
          dosha: DoshaType.vata,
          label: 'Quick bursts of energy followed by fatigue',
        ),
        DoshaQuestionOption(
          dosha: DoshaType.pitta,
          label: 'Focused, sustained intensity throughout tasks',
        ),
        DoshaQuestionOption(
          dosha: DoshaType.kapha,
          label: 'Slow to start, steady endurance once moving',
        ),
      ],
    ),
    DoshaQuestion(
      dimension: PrakritiDimension.sleepPattern,
      prompt: 'What best describes your natural sleep tendency?',
      options: [
        DoshaQuestionOption(
          dosha: DoshaType.vata,
          label: 'Light sleeper; mind stays active at night',
        ),
        DoshaQuestionOption(
          dosha: DoshaType.pitta,
          label: 'Moderate, sound sleep; wake up alert',
        ),
        DoshaQuestionOption(
          dosha: DoshaType.kapha,
          label: 'Deep, long sleep; prefer slow mornings',
        ),
      ],
    ),
    DoshaQuestion(
      dimension: PrakritiDimension.stressResponse,
      prompt: 'How do you typically react to busy or stressful days?',
      options: [
        DoshaQuestionOption(
          dosha: DoshaType.vata,
          label: 'Feel restless, worried, or scattered',
        ),
        DoshaQuestionOption(
          dosha: DoshaType.pitta,
          label: 'Feel impatient, driven, or frustrated',
        ),
        DoshaQuestionOption(
          dosha: DoshaType.kapha,
          label: 'Feel quiet, withdrawn, or sluggish',
        ),
      ],
    ),
    DoshaQuestion(
      dimension: PrakritiDimension.climateAffinity,
      prompt: 'Which weather makes you feel most comfortable?',
      options: [
        DoshaQuestionOption(
          dosha: DoshaType.vata,
          label: 'Warm and humid weather',
        ),
        DoshaQuestionOption(
          dosha: DoshaType.pitta,
          label: 'Cool and breezy weather',
        ),
        DoshaQuestionOption(
          dosha: DoshaType.kapha,
          label: 'Warm, dry, sunny weather',
        ),
      ],
    ),
  ];

  /// Computes deterministic point totals, percentages, and constitution per ADR-025.
  ///
  /// Classical tie-breaking order: Vata -> Pitta -> Kapha.
  Result<DoshaScoreBreakdown> calculateScore(
    Map<PrakritiDimension, DoshaType> answers,
  ) {
    if (answers.isEmpty) {
      return const Result.failure(
        ValidationFailure(
          message: 'Answer at least one Prakriti dimension to calculate a profile.',
        ),
      );
    }

    var vata = 0;
    var pitta = 0;
    var kapha = 0;

    for (final choice in answers.values) {
      switch (choice) {
        case DoshaType.vata:
          vata++;
        case DoshaType.pitta:
          pitta++;
        case DoshaType.kapha:
          kapha++;
      }
    }

    final total = vata + pitta + kapha;
    final vataPct = (vata / total) * 100.0;
    final pittaPct = (pitta / total) * 100.0;
    final kaphaPct = (kapha / total) * 100.0;

    // Classical priority order for tie-breaking: Vata -> Pitta -> Kapha.
    const priority = {
      DoshaType.vata: 0,
      DoshaType.pitta: 1,
      DoshaType.kapha: 2,
    };

    final ranked = <({DoshaType type, double pct})>[
      (type: DoshaType.vata, pct: vataPct),
      (type: DoshaType.pitta, pct: pittaPct),
      (type: DoshaType.kapha, pct: kaphaPct),
    ]..sort((a, b) {
        final cmp = b.pct.compareTo(a.pct);
        if (cmp != 0) return cmp;
        return priority[a.type]!.compareTo(priority[b.type]!);
      });

    final maxPct = ranked.first.pct;
    final minPct = ranked.last.pct;
    final range = maxPct - minPct;
    final allInBalancedBand = ranked.every(
      (e) => e.pct >= tridoshicMinBandPercent && e.pct <= tridoshicMaxBandPercent,
    );

    final DoshaConstitution constitution;
    final DoshaType primaryDosha = ranked[0].type;
    DoshaType? secondaryDosha;

    if (range <= tridoshicRangeThresholdPercent || allInBalancedBand) {
      constitution = DoshaConstitution.tridoshic;
    } else if ((ranked[0].pct - ranked[1].pct) <= dualDoshaGapThresholdPercent) {
      secondaryDosha = ranked[1].type;
      constitution = _dualConstitution(primaryDosha, secondaryDosha);
    } else {
      constitution = _singleConstitution(primaryDosha);
    }

    return Result.success(
      DoshaScoreBreakdown(
        vataPoints: vata,
        pittaPoints: pitta,
        kaphaPoints: kapha,
        totalPoints: total,
        vataPercent: vataPct,
        pittaPercent: pittaPct,
        kaphaPercent: kaphaPct,
        constitution: constitution,
        primaryDosha: primaryDosha,
        secondaryDosha: secondaryDosha,
      ),
    );
  }

  Result<WellnessProfile> evaluateAndBuildProfile({
    required String userId,
    required Map<PrakritiDimension, DoshaType> answers,
  }) {
    if (userId.trim().isEmpty) {
      return const Result.failure(
        ValidationFailure(message: 'User identifier is required.'),
      );
    }

    final scoreResult = calculateScore(answers);
    return scoreResult.map((breakdown) {
      return WellnessProfile(
        userId: userId.trim(),
        answers: Map<PrakritiDimension, DoshaType>.unmodifiable(answers),
        scoreBreakdown: breakdown,
        isSkipped: false,
        recommendations: recommendationsFor(breakdown.constitution),
        updatedAt: DateTime.now().toUtc(),
      );
    });
  }

  List<WellnessRecommendation> recommendationsFor(
    DoshaConstitution constitution,
  ) {
    return switch (constitution) {
      DoshaConstitution.vataDominant || DoshaConstitution.vataPitta => const [
        WellnessRecommendation(
          title: 'Warm, Grounding Meals (Dietary Gunas)',
          category: 'Dietary Gunas',
          guidance:
              'Favor freshly cooked, warm dishes like khichdi, soups, and roasted root vegetables with gentle spices.',
        ),
        WellnessRecommendation(
          title: 'Consistent Meal & Sleep Rhythm (Dinacharya)',
          category: 'Dinacharya',
          guidance:
              'Aim for regular meal timings and a calming wind-down routine before sleep.',
        ),
      ],
      DoshaConstitution.pittaDominant || DoshaConstitution.pittaKapha => const [
        WellnessRecommendation(
          title: 'Cooling, Balanced Flavors (Dietary Gunas)',
          category: 'Dietary Gunas',
          guidance:
              'Include cooling foods such as cucumber, coconut water, mint, and seasonal sweet fruits in warm weather (Ritucharya).',
        ),
        WellnessRecommendation(
          title: 'Mindful Pacing & Evening Unwind (Dinacharya)',
          category: 'Dinacharya',
          guidance:
              'Balance high-focus work with relaxed walks or breathwork to stay cool and centered.',
        ),
      ],
      DoshaConstitution.kaphaDominant || DoshaConstitution.vataKapha => const [
        WellnessRecommendation(
          title: 'Light, Spiced Whole Foods (Dietary Gunas)',
          category: 'Dietary Gunas',
          guidance:
              'Enjoy light, fiber-rich Indian staples with ginger, black pepper, and seasonal greens.',
        ),
        WellnessRecommendation(
          title: 'Energizing Morning Movement (Mindful Movement)',
          category: 'Mindful Movement',
          guidance:
              'Start mornings with brisk walking, surya namaskar, or dynamic mobility.',
        ),
      ],
      DoshaConstitution.tridoshic => const [
        WellnessRecommendation(
          title: 'Seasonal Variety (Ritucharya)',
          category: 'Ritucharya',
          guidance:
              'Rotate freshly prepared seasonal Indian foods and maintain balanced hydration.',
        ),
        WellnessRecommendation(
          title: 'Balanced Daily Rhythm (Dinacharya)',
          category: 'Dinacharya',
          guidance:
              'Blend moderate strength/cardio movement with restorative sleep and mindful meals.',
        ),
      ],
    };
  }

  static DoshaConstitution _singleConstitution(DoshaType primary) =>
      switch (primary) {
        DoshaType.vata => DoshaConstitution.vataDominant,
        DoshaType.pitta => DoshaConstitution.pittaDominant,
        DoshaType.kapha => DoshaConstitution.kaphaDominant,
      };

  static DoshaConstitution _dualConstitution(
    DoshaType first,
    DoshaType second,
  ) {
    final pair = {first, second};
    if (pair.containsAll({DoshaType.vata, DoshaType.pitta})) {
      return DoshaConstitution.vataPitta;
    }
    if (pair.containsAll({DoshaType.pitta, DoshaType.kapha})) {
      return DoshaConstitution.pittaKapha;
    }
    return DoshaConstitution.vataKapha;
  }
}

import 'package:fitkarma/core/errors/failure.dart';
import 'package:fitkarma/core/errors/result.dart';
import 'package:fitkarma/features/nutrition/domain/models/food_item.dart';
import 'package:fitkarma/features/nutrition/domain/models/nutrition_portion.dart';
import 'package:fitkarma/features/nutrition/domain/portions/indian_portion_units.dart';

class PortionConversionRequest {
  final IndianPortionUnit unit;
  final double quantity;
  final PortionSizeModifier sizeModifier;
  final FoodItem? foodItem;
  final double? referenceGramsOrMl;
  final bool userConfirmed;

  const PortionConversionRequest({
    required this.unit,
    required this.quantity,
    this.sizeModifier = PortionSizeModifier.medium,
    this.foodItem,
    this.referenceGramsOrMl,
    this.userConfirmed = false,
  });
}

class PortionConversionResult {
  final double gramsOrMl;
  final PortionConversionSafety safety;
  final bool requiresConfirmation;
  final bool isConfirmed;
  final String ruleDescription;
  final String? confirmationPrompt;

  const PortionConversionResult({
    required this.gramsOrMl,
    required this.safety,
    required this.requiresConfirmation,
    required this.isConfirmed,
    required this.ruleDescription,
    this.confirmationPrompt,
  });

  bool get isProposed => safety == PortionConversionSafety.proposed;

  bool get isApprovedForLogging => !requiresConfirmation || isConfirmed;
}

/// Deterministic Indian household portion-sizing converter (TASK 034).
///
/// Uses documented/food-specific household weights where safe, and marks
/// ambiguous conversions as [PortionConversionSafety.proposed] requiring
/// explicit confirmation.
class IndianPortionConverter {
  const IndianPortionConverter._();

  static const double standardKatoriGramsOrMl = 150.0;
  static const double standardGlassMl = 250.0;
  static const double standardSpoonGramsOrMl = 15.0;
  static const double standardRotiGrams = 35.0;
  static const double standardIdliGrams = 45.0;
  static const double proposedFallbackPieceGrams = 100.0;
  static const double proposedFallbackServingGrams = 150.0;
  static const double proposedFallbackPercentageBaseGrams = 200.0;

  static double _round(double v) => double.parse(v.toStringAsFixed(2));

  static FoodPortion? _findPortion(FoodItem? item, NutritionUnit unit) {
    if (item == null) return null;
    for (final p in item.portions) {
      if (p.unit == unit) return p;
    }
    return null;
  }

  static Result<PortionConversionResult> convert(
    PortionConversionRequest request,
  ) {
    if (!request.quantity.isFinite || request.quantity <= 0) {
      return const Result.failure(
        ValidationFailure(message: 'Portion quantity must be greater than 0.'),
      );
    }

    if (request.unit == IndianPortionUnit.percentagePortion &&
        request.quantity > 100.0) {
      return const Result.failure(
        ValidationFailure(
          message: 'Percentage portion must be between 0% and 100%.',
        ),
      );
    }

    final qty = request.quantity;
    final mod = request.sizeModifier;
    final item = request.foodItem;

    switch (request.unit) {
      case IndianPortionUnit.katori:
        final defined = _findPortion(item, NutritionUnit.katori);
        final base = defined?.baseGramsOrMl ?? standardKatoriGramsOrMl;
        return Result.success(
          PortionConversionResult(
            gramsOrMl: _round(base * qty * mod.factor),
            safety: PortionConversionSafety.deterministic,
            requiresConfirmation: false,
            isConfirmed: true,
            ruleDescription:
                '${defined != null ? 'Food-defined' : 'Standard'} katori (${base}g/mL) x $qty x ${mod.factor}',
          ),
        );

      case IndianPortionUnit.glass:
        return Result.success(
          PortionConversionResult(
            gramsOrMl: _round(standardGlassMl * qty * mod.factor),
            safety: PortionConversionSafety.deterministic,
            requiresConfirmation: false,
            isConfirmed: true,
            ruleDescription:
                'Standard Indian glass (${standardGlassMl}mL) x $qty x ${mod.factor}',
          ),
        );

      case IndianPortionUnit.spoon:
        if (item != null &&
            (item.category == IndianFoodCategory.breads ||
                item.category == IndianFoodCategory.sweetsAndFestival)) {
          final proposed = _round(standardSpoonGramsOrMl * qty * mod.factor);
          return Result.success(
            PortionConversionResult(
              gramsOrMl: proposed,
              safety: PortionConversionSafety.proposed,
              requiresConfirmation: true,
              isConfirmed: request.userConfirmed,
              ruleDescription:
                  'PROPOSED: Spoon measure on solid/sweet dish (${standardSpoonGramsOrMl}g x $qty)',
              confirmationPrompt:
                  'Spoon weight for ${item.name} is approximate (${proposed}g). Please confirm.',
            ),
          );
        }
        return Result.success(
          PortionConversionResult(
            gramsOrMl: _round(standardSpoonGramsOrMl * qty * mod.factor),
            safety: PortionConversionSafety.deterministic,
            requiresConfirmation: false,
            isConfirmed: true,
            ruleDescription:
                'Standard serving spoon (${standardSpoonGramsOrMl}g/mL) x $qty x ${mod.factor}',
          ),
        );

      case IndianPortionUnit.rotiCount:
        final defined = _findPortion(item, NutritionUnit.roti);
        final base = defined?.baseGramsOrMl ?? standardRotiGrams;
        return Result.success(
          PortionConversionResult(
            gramsOrMl: _round(base * qty * mod.factor),
            safety: PortionConversionSafety.deterministic,
            requiresConfirmation: false,
            isConfirmed: true,
            ruleDescription:
                'Standard roti/chapati (${base}g) x $qty x ${mod.factor}',
          ),
        );

      case IndianPortionUnit.idliCount:
        final defined = (item != null && item.id == 'seed_idli')
            ? _findPortion(item, NutritionUnit.piece)
            : null;
        final base = defined?.baseGramsOrMl ?? standardIdliGrams;
        return Result.success(
          PortionConversionResult(
            gramsOrMl: _round(base * qty * mod.factor),
            safety: PortionConversionSafety.deterministic,
            requiresConfirmation: false,
            isConfirmed: true,
            ruleDescription:
                'Standard steamed idli (${base}g) x $qty x ${mod.factor}',
          ),
        );

      case IndianPortionUnit.piece:
        final defined = _findPortion(item, NutritionUnit.piece);
        if (defined != null) {
          return Result.success(
            PortionConversionResult(
              gramsOrMl: _round(defined.baseGramsOrMl * qty * mod.factor),
              safety: PortionConversionSafety.deterministic,
              requiresConfirmation: false,
              isConfirmed: true,
              ruleDescription:
                  'Food-defined piece (${defined.baseGramsOrMl}g) x $qty x ${mod.factor}',
            ),
          );
        }
        final proposed = _round(proposedFallbackPieceGrams * qty * mod.factor);
        return Result.success(
          PortionConversionResult(
            gramsOrMl: proposed,
            safety: PortionConversionSafety.proposed,
            requiresConfirmation: true,
            isConfirmed: request.userConfirmed,
            ruleDescription:
                'PROPOSED: No food-specific piece weight; fallback ${proposedFallbackPieceGrams}g x $qty',
            confirmationPrompt:
                'Piece weight varies by dish. Please confirm estimated ${proposed}g before logging.',
          ),
        );

      case IndianPortionUnit.serving:
        final defined = item?.defaultPortion;
        if (defined != null) {
          return Result.success(
            PortionConversionResult(
              gramsOrMl: _round(defined.baseGramsOrMl * qty * mod.factor),
              safety: PortionConversionSafety.deterministic,
              requiresConfirmation: false,
              isConfirmed: true,
              ruleDescription:
                  'Food default serving (${defined.label}) x $qty x ${mod.factor}',
            ),
          );
        }
        final proposed = _round(
          proposedFallbackServingGrams * qty * mod.factor,
        );
        return Result.success(
          PortionConversionResult(
            gramsOrMl: proposed,
            safety: PortionConversionSafety.proposed,
            requiresConfirmation: true,
            isConfirmed: request.userConfirmed,
            ruleDescription:
                'PROPOSED: Generic serving fallback ${proposedFallbackServingGrams}g x $qty',
            confirmationPrompt:
                'Serving size is unspecified for this dish. Please confirm estimated ${proposed}g.',
          ),
        );

      case IndianPortionUnit.percentagePortion:
        final refGrams =
            request.referenceGramsOrMl ?? item?.defaultPortion?.baseGramsOrMl;
        if (refGrams != null && refGrams > 0) {
          return Result.success(
            PortionConversionResult(
              gramsOrMl: _round(refGrams * (qty / 100.0)),
              safety: PortionConversionSafety.deterministic,
              requiresConfirmation: false,
              isConfirmed: true,
              ruleDescription: '$qty% of ${refGrams}g/mL reference portion',
            ),
          );
        }
        final proposed = _round(
          proposedFallbackPercentageBaseGrams * (qty / 100.0),
        );
        return Result.success(
          PortionConversionResult(
            gramsOrMl: proposed,
            safety: PortionConversionSafety.proposed,
            requiresConfirmation: true,
            isConfirmed: request.userConfirmed,
            ruleDescription:
                'PROPOSED: $qty% without reference weight (fallback ${proposedFallbackPercentageBaseGrams}g base)',
            confirmationPrompt:
                'Reference dish weight is missing. Please confirm estimated ${proposed}g ($qty%).',
          ),
        );
    }
  }
}

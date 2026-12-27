import 'package:fitkarma/core/errors/failure.dart';
import 'package:fitkarma/features/nutrition/data/seed/indian_nutrition_seed_data.dart';
import 'package:fitkarma/features/nutrition/domain/portions/indian_portion_converter.dart';
import 'package:fitkarma/features/nutrition/domain/portions/indian_portion_units.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Indian Portion-Sizing System (TASK 034)', () {
    test('converts standard katori, glass, spoon, roti, and idli deterministically', () {
      final katori = IndianPortionConverter.convert(
        const PortionConversionRequest(
          unit: IndianPortionUnit.katori,
          quantity: 1.5,
        ),
      ).getOrThrow();
      expect(katori.gramsOrMl, 225.0);
      expect(katori.isProposed, isFalse);
      expect(katori.requiresConfirmation, isFalse);
      expect(katori.isApprovedForLogging, isTrue);

      final glass = IndianPortionConverter.convert(
        const PortionConversionRequest(
          unit: IndianPortionUnit.glass,
          quantity: 2.0,
        ),
      ).getOrThrow();
      expect(glass.gramsOrMl, 500.0);
      expect(glass.isProposed, isFalse);

      final spoon = IndianPortionConverter.convert(
        const PortionConversionRequest(
          unit: IndianPortionUnit.spoon,
          quantity: 2.0,
        ),
      ).getOrThrow();
      expect(spoon.gramsOrMl, 30.0);
      expect(spoon.isProposed, isFalse);

      final roti = IndianPortionConverter.convert(
        const PortionConversionRequest(
          unit: IndianPortionUnit.rotiCount,
          quantity: 3.0,
        ),
      ).getOrThrow();
      expect(roti.gramsOrMl, 105.0);
      expect(roti.isProposed, isFalse);

      final idli = IndianPortionConverter.convert(
        const PortionConversionRequest(
          unit: IndianPortionUnit.idliCount,
          quantity: 4.0,
        ),
      ).getOrThrow();
      expect(idli.gramsOrMl, 180.0);
      expect(idli.isProposed, isFalse);
    });

    test('applies small/medium/large size modifiers deterministically', () {
      final smallRoti = IndianPortionConverter.convert(
        const PortionConversionRequest(
          unit: IndianPortionUnit.rotiCount,
          quantity: 2.0,
          sizeModifier: PortionSizeModifier.small,
        ),
      ).getOrThrow();
      expect(smallRoti.gramsOrMl, 52.5); // 35 * 2 * 0.75

      final largeKatori = IndianPortionConverter.convert(
        const PortionConversionRequest(
          unit: IndianPortionUnit.katori,
          quantity: 1.0,
          sizeModifier: PortionSizeModifier.large,
        ),
      ).getOrThrow();
      expect(largeKatori.gramsOrMl, 195.0); // 150 * 1 * 1.3
    });

    test('uses food-defined piece & serving weights deterministically when available', () {
      final gulabJamun = SeedIndianNutritionCatalog.items.firstWhere(
        (i) => i.id == 'seed_gulab_jamun',
      );
      final pieceRes = IndianPortionConverter.convert(
        PortionConversionRequest(
          unit: IndianPortionUnit.piece,
          quantity: 2.0,
          foodItem: gulabJamun,
        ),
      ).getOrThrow();
      expect(pieceRes.gramsOrMl, 90.0);
      expect(pieceRes.isProposed, isFalse);

      final dal = SeedIndianNutritionCatalog.items.firstWhere(
        (i) => i.id == 'seed_dal',
      );
      final servingRes = IndianPortionConverter.convert(
        PortionConversionRequest(
          unit: IndianPortionUnit.serving,
          quantity: 1.0,
          foodItem: dal,
        ),
      ).getOrThrow();
      expect(servingRes.gramsOrMl, 150.0);
      expect(servingRes.isProposed, isFalse);
    });

    test('converts percentagePortion deterministically with referenceGramsOrMl', () {
      final res = IndianPortionConverter.convert(
        const PortionConversionRequest(
          unit: IndianPortionUnit.percentagePortion,
          quantity: 50.0,
          referenceGramsOrMl: 370.0,
        ),
      ).getOrThrow();
      expect(res.gramsOrMl, 185.0);
      expect(res.isProposed, isFalse);
    });

    test('marks unsafe/ambiguous conversions as PROPOSED and requires confirmation', () {
      // Piece without food-specific piece weight
      final genericPiece = IndianPortionConverter.convert(
        const PortionConversionRequest(
          unit: IndianPortionUnit.piece,
          quantity: 1.0,
        ),
      ).getOrThrow();
      expect(genericPiece.isProposed, isTrue);
      expect(genericPiece.requiresConfirmation, isTrue);
      expect(genericPiece.isApprovedForLogging, isFalse);
      expect(genericPiece.confirmationPrompt, isNotNull);

      // Confirmed by user -> approved for logging
      final confirmedPiece = IndianPortionConverter.convert(
        const PortionConversionRequest(
          unit: IndianPortionUnit.piece,
          quantity: 1.0,
          userConfirmed: true,
        ),
      ).getOrThrow();
      expect(confirmedPiece.isProposed, isTrue);
      expect(confirmedPiece.isApprovedForLogging, isTrue);

      // Generic serving without foodItem
      final genericServing = IndianPortionConverter.convert(
        const PortionConversionRequest(
          unit: IndianPortionUnit.serving,
          quantity: 1.0,
        ),
      ).getOrThrow();
      expect(genericServing.isProposed, isTrue);
      expect(genericServing.requiresConfirmation, isTrue);

      // Percentage without reference weight
      final unrefPercent = IndianPortionConverter.convert(
        const PortionConversionRequest(
          unit: IndianPortionUnit.percentagePortion,
          quantity: 25.0,
        ),
      ).getOrThrow();
      expect(unrefPercent.isProposed, isTrue);
      expect(unrefPercent.requiresConfirmation, isTrue);

      // Spoon on bread/sweet -> PROPOSED
      final roti = SeedIndianNutritionCatalog.items.firstWhere(
        (i) => i.id == 'seed_roti',
      );
      final spoonOnRoti = IndianPortionConverter.convert(
        PortionConversionRequest(
          unit: IndianPortionUnit.spoon,
          quantity: 1.0,
          foodItem: roti,
        ),
      ).getOrThrow();
      expect(spoonOnRoti.isProposed, isTrue);
      expect(spoonOnRoti.requiresConfirmation, isTrue);
    });

    test('rejects invalid quantities and >100% percentage portions with FK-2001', () {
      expect(
        IndianPortionConverter.convert(
          const PortionConversionRequest(
            unit: IndianPortionUnit.katori,
            quantity: 0,
          ),
        ).failureOrNull,
        isA<ValidationFailure>(),
      );

      expect(
        IndianPortionConverter.convert(
          const PortionConversionRequest(
            unit: IndianPortionUnit.percentagePortion,
            quantity: 120,
            referenceGramsOrMl: 200,
          ),
        ).failureOrNull,
        isA<ValidationFailure>(),
      );
    });
  });
}

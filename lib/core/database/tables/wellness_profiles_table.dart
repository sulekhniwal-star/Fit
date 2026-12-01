import 'package:drift/drift.dart';

/// Encrypted local storage for the Ayurveda / Prakriti wellness personalization layer.
class LocalWellnessProfiles extends Table {
  TextColumn get userId => text()();
  TextColumn get answersJson => text()();
  TextColumn get scoreBreakdownJson => text().nullable()();
  TextColumn get recommendationsJson => text()();
  BoolColumn get isSkipped => boolean().withDefault(const Constant(false))();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {userId};
}

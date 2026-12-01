import 'package:drift/drift.dart';

/// Encrypted local storage for [UserProfile] baseline and preferences.
class LocalProfiles extends Table {
  TextColumn get userId => text()();
  TextColumn get displayName => text().nullable()();
  IntColumn get ageYears => integer()();
  TextColumn get sex => text()();
  RealColumn get heightCm => real()();
  RealColumn get weightKg => real()();
  TextColumn get goalsJson => text()();
  TextColumn get activityLevel => text()();
  TextColumn get nutritionPreferencesJson => text()();
  TextColumn get languageCode => text().withDefault(const Constant('en'))();
  TextColumn get dietaryIdentity => text()();
  TextColumn get notificationPreferencesJson => text()();
  TextColumn get doshaPreference => text().nullable()();
  BoolColumn get healthSyncEnabled =>
      boolean().withDefault(const Constant(false))();
  DateTimeColumn get consentAcceptedAt => dateTime().nullable()();
  BoolColumn get isSynced => boolean().withDefault(const Constant(false))();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {userId};
}

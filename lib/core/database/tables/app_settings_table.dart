import 'package:drift/drift.dart';

/// Key-value local settings table for app shell flags and offline state.
class LocalAppSettings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {key};
}

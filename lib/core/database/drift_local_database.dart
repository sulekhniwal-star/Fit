import 'package:fitkarma/core/database/app_database.dart';
import 'package:fitkarma/core/database/daos/app_settings_dao.dart';
import 'package:fitkarma/core/database/daos/profile_dao.dart';
import 'package:fitkarma/core/database/daos/sync_outbox_dao.dart';
import 'package:fitkarma/core/database/daos/wellness_profile_dao.dart';
import 'package:fitkarma/core/database/local_database_contract.dart';

/// Repository access boundary wrapping [AppDatabase] with transaction support
/// and atomic DPDP local data wiping.
class DriftLocalDatabase implements LocalDatabaseContract {
  final AppDatabase _db;
  bool _isOpen = false;

  DriftLocalDatabase(this._db);

  ProfileDao get profileDao => _db.profileDao;
  WellnessProfileDao get wellnessProfileDao => _db.wellnessProfileDao;
  SyncOutboxDao get syncOutboxDao => _db.syncOutboxDao;
  AppSettingsDao get appSettingsDao => _db.appSettingsDao;

  @override
  bool get isOpen => _isOpen;

  @override
  Future<void> initialize() async {
    if (_isOpen) return;
    await _db.customSelect('SELECT 1').get();
    _isOpen = true;
  }

  @override
  Future<void> close() async {
    if (!_isOpen) return;
    await _db.close();
    _isOpen = false;
  }

  @override
  Future<void> clearAllData() => _db.wipeAllData();

  Future<void> wipeLocalData() => _db.wipeAllData();

  Future<T> runInTransaction<T>(Future<T> Function() action) =>
      _db.runInTransaction(action);
}

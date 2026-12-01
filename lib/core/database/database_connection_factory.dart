import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart';

/// Configuration for opening an encrypted SQLCipher or in-memory test database.
class DatabaseCipherConfig {
  final String encryptionKey;
  final bool isInMemory;
  final String? databasePath;
  final String fileName;

  const DatabaseCipherConfig({
    required this.encryptionKey,
    this.isInMemory = false,
    this.databasePath,
    this.fileName = 'fitkarma_encrypted.db',
  });

  const DatabaseCipherConfig.inMemory()
    : encryptionKey = '',
      isInMemory = true,
      databasePath = null,
      fileName = ':memory:';
}

/// Factory creating Drift [QueryExecutor] instances with SQLCipher PRAGMA setup
/// for production files and isolated in-memory databases for tests.
class DatabaseConnectionFactory {
  const DatabaseConnectionFactory._();

  /// Builds the ordered SQLCipher & SQLite PRAGMA statements with safe escaping.
  static List<String> buildCipherPragmas(String encryptionKey) {
    final trimmed = encryptionKey.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError(
        'Encryption key must not be empty for encrypted local database.',
      );
    }
    final escaped = trimmed.replaceAll("'", "''");
    return [
      "PRAGMA key = '$escaped';",
      'PRAGMA cipher_memory_security = ON;',
      'PRAGMA foreign_keys = ON;',
    ];
  }

  static QueryExecutor createExecutor(
    DatabaseCipherConfig config, {
    void Function(Database db)? onSetupOverride,
  }) {
    if (config.isInMemory) {
      return NativeDatabase.memory(
        setup: (db) {
          db.execute('PRAGMA foreign_keys = ON;');
          onSetupOverride?.call(db);
        },
      );
    }

    final pragmas = buildCipherPragmas(config.encryptionKey);

    return LazyDatabase(() async {
      final dbPath =
          config.databasePath ?? await _defaultDbPath(config.fileName);

      return NativeDatabase.createInBackground(
        File(dbPath),
        setup: (db) {
          for (final pragma in pragmas) {
            db.execute(pragma);
          }
          onSetupOverride?.call(db);
        },
      );
    });
  }

  static Future<String> _defaultDbPath(String fileName) async {
    final dir = await getApplicationDocumentsDirectory();
    return p.join(dir.path, fileName);
  }
}

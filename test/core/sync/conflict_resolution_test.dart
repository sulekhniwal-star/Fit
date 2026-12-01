import 'dart:async';

import 'package:fitkarma/core/database/app_database.dart';
import 'package:fitkarma/core/errors/failure.dart';
import 'package:fitkarma/core/localization/app_language.dart';
import 'package:fitkarma/core/localization/app_strings.dart';
import 'package:fitkarma/core/supabase/supabase_service_boundary.dart';
import 'package:fitkarma/core/sync/drift_outbox_queue.dart';
import 'package:fitkarma/core/sync/outbox_models.dart';
import 'package:fitkarma/core/sync/repository/conflict_resolution_service.dart';
import 'package:fitkarma/core/sync/repository/conflict_strategy.dart';
import 'package:fitkarma/core/sync/repository/sync_data_sources.dart';
import 'package:fitkarma/core/sync/repository/syncable_entity.dart';
import 'package:fitkarma/core/sync/repository/synced_repository.dart';
import 'package:fitkarma/shared/presentation/widgets/conflict_resolution_sheet.dart';
import 'package:fitkarma/shared/presentation/widgets/entity_sync_badge.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _RecipeEntity implements SyncableEntity {
  @override
  final String syncEntityId;
  final String title;
  final String notes;
  @override
  final DateTime syncUpdatedAt;
  @override
  final int syncVersion;
  @override
  final bool isSynced;
  @override
  final DateTime? lastSyncedAt;

  const _RecipeEntity({
    required this.syncEntityId,
    required this.title,
    this.notes = '',
    required this.syncUpdatedAt,
    this.syncVersion = 1,
    this.isSynced = false,
    this.lastSyncedAt,
  });

  factory _RecipeEntity.fromJson(Map<String, dynamic> json) {
    return _RecipeEntity(
      syncEntityId: json['id'] as String,
      title: json['title'] as String,
      notes: (json['notes'] as String?) ?? '',
      syncUpdatedAt: DateTime.parse(json['updated_at'] as String).toUtc(),
      syncVersion: (json['version'] as int?) ?? 1,
      isSynced: true,
    );
  }

  @override
  Map<String, dynamic> toSyncJson() => {
    'id': syncEntityId,
    'title': title,
    'notes': notes,
    'updated_at': syncUpdatedAt.toUtc().toIso8601String(),
    'version': syncVersion,
  };
}

class _MemoryRecipeLocal implements ILocalSyncDataSource<_RecipeEntity> {
  final Map<String, _RecipeEntity> _store = {};

  @override
  Future<void> deleteLocal(String id) async => _store.remove(id);

  @override
  Future<List<_RecipeEntity>> getAll() async => _store.values.toList();

  @override
  Future<_RecipeEntity?> getById(String id) async => _store[id];

  @override
  Future<void> upsertLocal(
    _RecipeEntity entity, {
    required bool isSynced,
    DateTime? lastSyncedAt,
  }) async {
    _store[entity.syncEntityId] = _RecipeEntity(
      syncEntityId: entity.syncEntityId,
      title: entity.title,
      notes: entity.notes,
      syncUpdatedAt: entity.syncUpdatedAt,
      syncVersion: entity.syncVersion,
      isSynced: isSynced,
      lastSyncedAt: lastSyncedAt ?? entity.lastSyncedAt,
    );
  }

  @override
  Stream<List<_RecipeEntity>> watchAll() => const Stream.empty();

  @override
  Stream<_RecipeEntity?> watchById(String id) => const Stream.empty();
}

void main() {
  final t0 = DateTime.utc(2026, 12, 1, 10, 0, 0);

  group('Conflict Creation & Resolution Service (FK-3003)', () {
    test('preserves local edit on FK-3003 and resolves via keepMine, keepServer, and merge', () async {
      final db = AppDatabase.forTesting();
      addTearDown(db.close);
      final queue = DriftOutboxQueue(db.syncOutboxDao, nowUtc: () => t0);
      final local = _MemoryRecipeLocal();
      final boundary = MockSupabaseServiceBoundary();
      final remote = SupabaseTableRemoteDataSource<_RecipeEntity>(
        boundary: boundary,
        table: 'recipes',
        fromJson: _RecipeEntity.fromJson,
      );

      final repo = SyncedRepository<_RecipeEntity>(
        entityType: 'recipe',
        local: local,
        remote: remote,
        outboxQueue: queue,
        conflictStrategy: const ManualConflictStrategy(),
        nowUtc: () => t0,
      );

      final localRecipe = _RecipeEntity(
        syncEntityId: 'rec-1',
        title: 'My Masala Oats',
        notes: 'Local spice note',
        syncUpdatedAt: t0,
        syncVersion: 1,
      );
      final remoteRecipe = _RecipeEntity(
        syncEntityId: 'rec-1',
        title: 'Cloud Oats',
        notes: 'Added chia seeds',
        syncUpdatedAt: t0.add(const Duration(minutes: 5)),
        syncVersion: 2,
      );

      // Save local mutation (pending outbox) & seed concurrent cloud version
      final saveRes = await repo.saveMutation(entity: localRecipe);
      final opId = saveRes.getOrThrow().operation.id;
      boundary.seedTable('recipes', [remoteRecipe.toSyncJson()]);

      // 1. fetchAndMerge detects conflict without overwriting local edit
      final mergeReport = (await repo.fetchAndMerge()).getOrThrow();
      expect(mergeReport.hasConflicts, isTrue);
      expect(mergeReport.conflicts.first.code, FailureCodes.conflictReconciliation);
      expect((await local.getById('rec-1'))?.title, 'My Masala Oats');

      final resolver = ConflictResolutionService<_RecipeEntity>(
        localDataSource: local,
        outboxQueue: queue,
        nowUtc: () => t0.add(const Duration(minutes: 10)),
      );

      final conflict = SyncConflictRecord<_RecipeEntity>(
        entityType: 'recipe',
        entityId: 'rec-1',
        localEntity: localRecipe,
        remoteEntity: remoteRecipe,
        localFields: {'Title': localRecipe.title, 'Notes': localRecipe.notes},
        remoteFields: {'Title': remoteRecipe.title, 'Notes': remoteRecipe.notes},
        detectedAt: t0,
      );

      _RecipeEntity bump(_RecipeEntity e, int nextVer, DateTime ts) =>
          _RecipeEntity(
            syncEntityId: e.syncEntityId,
            title: e.title,
            notes: e.notes,
            syncUpdatedAt: ts,
            syncVersion: nextVer,
          );

      // 2. Keep Mine -> bumps version to 3 and enqueues outbox push
      final keepMineRes = await resolver.resolveConflict(
        conflict: conflict,
        choice: ConflictUserChoice.keepMine,
        repository: repo,
        bumpVersion: bump,
      );
      expect(keepMineRes.getOrThrow().syncVersion, 3);
      expect((await local.getById('rec-1'))?.title, 'My Masala Oats');
      expect((await local.getById('rec-1'))?.isSynced, isFalse);

      // 3. Merge -> blends local title + remote notes, bumps version to 3
      final mergeRes = await resolver.resolveConflict(
        conflict: conflict,
        choice: ConflictUserChoice.merge,
        repository: repo,
        bumpVersion: bump,
        mergeFn: (l, r) => _RecipeEntity(
          syncEntityId: l.syncEntityId,
          title: l.title,
          notes: r.notes,
          syncUpdatedAt: l.syncUpdatedAt,
          syncVersion: l.syncVersion,
        ),
      );
      expect(mergeRes.getOrThrow().title, 'My Masala Oats');
      expect(mergeRes.getOrThrow().notes, 'Added chia seeds');

      // 4. Keep Server -> accepts remote, marks synced, and completes outbox op
      final keepServerRes = await resolver.resolveConflict(
        conflict: conflict,
        choice: ConflictUserChoice.keepServer,
        repository: repo,
        bumpVersion: bump,
        conflictingOutboxOpId: opId,
      );
      expect(keepServerRes.getOrThrow().title, 'Cloud Oats');
      expect((await local.getById('rec-1'))?.isSynced, isTrue);
      expect((await queue.getById(opId))?.status, OutboxStatus.completed);
    });
  });

  group('EntitySyncBadge & ConflictResolutionSheet Widget Tests', () {
    testWidgets('renders localized pending/synced/conflict badges in English and Hindi', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          locale: Locale('en'),
          supportedLocales: AppLanguage.supportedLocales,
          localizationsDelegates: [AppStrings.delegate],
          home: Scaffold(
            body: Column(
              children: [
                EntitySyncBadge(state: EntitySyncVisualState.pending),
                EntitySyncBadge(state: EntitySyncVisualState.synced),
                EntitySyncBadge(state: EntitySyncVisualState.conflict),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Pending sync'), findsOneWidget);
      expect(find.text('Synced'), findsOneWidget);
      expect(find.text('Conflict'), findsOneWidget);

      // Hindi localization check
      await tester.pumpWidget(
        const MaterialApp(
          locale: Locale('hi'),
          supportedLocales: AppLanguage.supportedLocales,
          localizationsDelegates: [
            AppStrings.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: Scaffold(
            body: EntitySyncBadge(state: EntitySyncVisualState.conflict),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('टकराव'), findsOneWidget);
    });

    testWidgets('tapping conflict badge opens ConflictResolutionSheet and returns user choice', (tester) async {
      ConflictUserChoice? chosen;

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          supportedLocales: AppLanguage.supportedLocales,
          localizationsDelegates: const [AppStrings.delegate],
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: EntitySyncBadge(
                  key: const Key('badge_conflict_tap'),
                  state: EntitySyncVisualState.conflict,
                  onTap: () async {
                    chosen = await ConflictResolutionSheet.show(
                      context,
                      localFields: const {'Title': 'My Masala Oats'},
                      remoteFields: const {'Title': 'Cloud Oats'},
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('badge_conflict_tap')));
      await tester.pumpAndSettle();

      expect(find.byType(ConflictResolutionSheet), findsOneWidget);
      expect(find.text(FailureCodes.conflictReconciliation), findsOneWidget);
      expect(find.byKey(const Key('conflict_local_card')), findsOneWidget);
      expect(find.byKey(const Key('conflict_server_card')), findsOneWidget);
      expect(find.text('Title: My Masala Oats'), findsOneWidget);
      expect(find.text('Title: Cloud Oats'), findsOneWidget);

      await tester.ensureVisible(
        find.byKey(const Key('conflict_merge_button')),
      );
      await tester.tap(find.byKey(const Key('conflict_merge_button')));
      await tester.pumpAndSettle();

      expect(chosen, ConflictUserChoice.merge);
    });
  });
}

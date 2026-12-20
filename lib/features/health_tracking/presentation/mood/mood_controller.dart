import 'dart:async';

import 'package:fitkarma/core/errors/failure.dart';
import 'package:fitkarma/core/providers/app_providers.dart';
import 'package:fitkarma/core/sync/repository/sync_data_sources.dart';
import 'package:fitkarma/core/sync/sync_providers.dart';
import 'package:fitkarma/features/health_tracking/data/local_first_mood_repository.dart';
import 'package:fitkarma/features/health_tracking/data/mood_local_data_source.dart';
import 'package:fitkarma/features/health_tracking/domain/mood/mood_entry.dart';
import 'package:fitkarma/features/health_tracking/domain/mood/mood_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

class MoodState {
  final List<MoodEntry> entries;
  final MoodLevel? selectedMood;
  final DateTime? selectedTimestamp;
  final bool hideNotesInHistory;
  final bool isLoading;
  final Failure? error;

  const MoodState({
    this.entries = const [],
    this.selectedMood,
    this.selectedTimestamp,
    this.hideNotesInHistory = true,
    this.isLoading = false,
    this.error,
  });

  MoodState copyWith({
    List<MoodEntry>? entries,
    MoodLevel? selectedMood,
    bool clearSelectedMood = false,
    DateTime? selectedTimestamp,
    bool clearSelectedTimestamp = false,
    bool? hideNotesInHistory,
    bool? isLoading,
    Failure? error,
    bool clearError = false,
  }) {
    return MoodState(
      entries: entries ?? this.entries,
      selectedMood:
          clearSelectedMood ? null : (selectedMood ?? this.selectedMood),
      selectedTimestamp: clearSelectedTimestamp
          ? null
          : (selectedTimestamp ?? this.selectedTimestamp),
      hideNotesInHistory: hideNotesInHistory ?? this.hideNotesInHistory,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

/// Manages local-first mood logging, sensitive note privacy, history, and sync.
class MoodController extends StateNotifier<MoodState> {
  final MoodRepository _repository;
  final String _userId;
  final Future<void> Function()? _onTriggerSync;
  StreamSubscription<List<MoodEntry>>? _historySub;

  MoodController({
    required this._repository,
    required this._userId,
    this._onTriggerSync,
  }) : super(const MoodState()) {
    _historySub = _repository.watchHistory(_userId).listen((entries) {
      if (!mounted) return;
      state = state.copyWith(entries: entries);
    });
  }

  void selectMood(MoodLevel mood) {
    state = state.copyWith(selectedMood: mood, clearError: true);
  }

  void setTimestamp(DateTime? timestamp) {
    state = state.copyWith(
      selectedTimestamp: timestamp,
      clearSelectedTimestamp: timestamp == null,
      clearError: true,
    );
  }

  void toggleNotePrivacy() {
    state = state.copyWith(hideNotesInHistory: !state.hideNotesInHistory);
  }

  void clearError() {
    if (state.error != null) {
      state = state.copyWith(clearError: true);
    }
  }

  Future<bool> submitMood({String? note, String? idempotencyKey}) async {
    final mood = state.selectedMood;
    if (mood == null) {
      state = state.copyWith(
        error: const ValidationFailure(message: 'Please select a mood.'),
      );
      return false;
    }

    state = state.copyWith(isLoading: true, clearError: true);
    final res = await _repository.logMood(
      userId: _userId,
      mood: mood,
      note: note,
      recordedAt: state.selectedTimestamp,
      idempotencyKey: idempotencyKey,
    );
    if (!mounted) return false;
    if (res.isFailure) {
      state = state.copyWith(isLoading: false, error: res.failureOrNull);
      return false;
    }
    state = state.copyWith(
      isLoading: false,
      clearSelectedMood: true,
      clearSelectedTimestamp: true,
      clearError: true,
    );
    return true;
  }

  Future<void> deleteEntry(String id) async {
    final res = await _repository.deleteMood(id);
    if (!mounted) return;
    if (res.isFailure) {
      state = state.copyWith(error: res.failureOrNull);
    }
  }

  Future<void> syncNow() async {
    await _onTriggerSync?.call();
    await _repository.syncFromServer(_userId);
  }

  @override
  void dispose() {
    _historySub?.cancel();
    super.dispose();
  }
}

final moodLocalDataSourceProvider = Provider<InMemoryMoodLocalDataSource>((
  ref,
) {
  final ds = InMemoryMoodLocalDataSource();
  ref.onDispose(ds.dispose);
  return ds;
});

final moodRepositoryProvider = Provider<MoodRepository>((ref) {
  final local = ref.watch(moodLocalDataSourceProvider);
  final boundary = ref.watch(supabaseServiceBoundaryProvider);
  final queue = ref.watch(outboxQueueProvider);
  final remote = SupabaseTableRemoteDataSource<MoodEntry>(
    boundary: boundary,
    table: 'health_observations',
    fromJson: MoodEntry.fromJson,
  );
  return LocalFirstMoodRepository(
    local: local,
    remote: remote,
    outboxQueue: queue,
  );
});

final moodControllerProvider =
    StateNotifierProvider<MoodController, MoodState>((ref) {
      final repo = ref.watch(moodRepositoryProvider);
      final userId =
          ref.watch(supabaseAuthGatewayProvider).currentUserId ??
          'local-onboarding-user';
      return MoodController(
        repository: repo,
        userId: userId,
        onTriggerSync: () =>
            ref.read(syncCoordinatorProvider.notifier).syncNow(),
      );
    });

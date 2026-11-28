import 'dart:async';

import 'package:fitkarma/core/errors/result.dart';
import 'package:fitkarma/features/profile/domain/profile_repository.dart';
import 'package:fitkarma/features/profile/domain/user_profile.dart';
import 'package:fitkarma/features/profile/domain/wellness/dosha_models.dart';
import 'package:fitkarma/features/profile/domain/wellness/wellness_profile_repository.dart';

/// Local-first [WellnessProfileRepository] with reactive stream and parent
/// [UserProfile.doshaPreference] synchronization (never alters clinical biometrics).
class LocalFirstWellnessRepository implements WellnessProfileRepository {
  final ProfileRepository? _profileRepository;
  final Map<String, WellnessProfile> _store = {};
  final Map<String, StreamController<WellnessProfile?>> _controllers = {};

  LocalFirstWellnessRepository({this._profileRepository});

  StreamController<WellnessProfile?> _controllerFor(String userId) {
    return _controllers.putIfAbsent(
      userId,
      () => StreamController<WellnessProfile?>.broadcast(),
    );
  }

  @override
  Future<Result<WellnessProfile?>> getWellnessProfile(String userId) async {
    return Result.success(_store[userId]);
  }

  @override
  Stream<WellnessProfile?> watchWellnessProfile(String userId) {
    final controller = _controllerFor(userId);
    return Stream<WellnessProfile?>.multi((emitter) {
      emitter.add(_store[userId]);
      final sub = controller.stream.listen(
        emitter.add,
        onError: emitter.addError,
        onDone: emitter.close,
      );
      emitter.onCancel = sub.cancel;
    });
  }

  @override
  Future<Result<WellnessProfile>> saveWellnessProfile(
    WellnessProfile profile,
  ) async {
    _store[profile.userId] = profile;
    _controllerFor(profile.userId).add(profile);

    await _syncParentDosha(
      profile.userId,
      _mapConstitutionToPreference(profile.scoreBreakdown?.constitution),
    );

    return Result.success(profile);
  }

  @override
  Future<Result<WellnessProfile>> skipAssessment(String userId) async {
    final skipped = WellnessProfile(
      userId: userId,
      isSkipped: true,
      updatedAt: DateTime.now().toUtc(),
    );
    _store[userId] = skipped;
    _controllerFor(userId).add(skipped);

    await _syncParentDosha(userId, null);
    return Result.success(skipped);
  }

  @override
  Future<Result<void>> resetWellnessProfile(String userId) async {
    _store.remove(userId);
    _controllerFor(userId).add(null);
    await _syncParentDosha(userId, null);
    return const Result.success(null);
  }

  Future<void> _syncParentDosha(
    String userId,
    DoshaPreference? preference,
  ) async {
    final repo = _profileRepository;
    if (repo == null) return;
    final existingRes = await repo.getProfile(userId);
    final existing = existingRes.dataOrNull;
    if (existing == null) return;

    await repo.saveProfile(
      existing.copyWith(
        doshaPreference: preference,
        clearDoshaPreference: preference == null,
        updatedAt: DateTime.now().toUtc(),
      ),
    );
  }

  static DoshaPreference? _mapConstitutionToPreference(
    DoshaConstitution? constitution,
  ) {
    if (constitution == null) return null;
    return switch (constitution) {
      DoshaConstitution.vataDominant ||
      DoshaConstitution.vataPitta ||
      DoshaConstitution.vataKapha => DoshaPreference.vata,
      DoshaConstitution.pittaDominant ||
      DoshaConstitution.pittaKapha => DoshaPreference.pitta,
      DoshaConstitution.kaphaDominant => DoshaPreference.kapha,
      DoshaConstitution.tridoshic => DoshaPreference.balanced,
    };
  }

  Future<void> dispose() async {
    for (final c in _controllers.values) {
      await c.close();
    }
    _controllers.clear();
  }
}

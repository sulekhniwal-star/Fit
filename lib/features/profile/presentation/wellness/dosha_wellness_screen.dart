import 'package:fitkarma/core/providers/app_providers.dart';
import 'package:fitkarma/features/profile/domain/wellness/dosha_models.dart';
import 'package:fitkarma/features/profile/domain/wellness/dosha_wellness_service.dart';
import 'package:fitkarma/features/profile/presentation/profile_providers.dart';
import 'package:fitkarma/shared/presentation/theme/app_colors.dart';
import 'package:fitkarma/shared/presentation/theme/app_spacing.dart';
import 'package:fitkarma/shared/presentation/theme/app_typography.dart';
import 'package:fitkarma/shared/presentation/widgets/app_error_panel.dart';
import 'package:fitkarma/shared/presentation/widgets/app_scaffold.dart';
import 'package:fitkarma/shared/presentation/widgets/app_top_bar.dart';
import 'package:fitkarma/shared/presentation/widgets/bento_card.dart';
import 'package:fitkarma/shared/presentation/widgets/primary_button.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Separate Ayurveda / Prakriti wellness personalization screen (`/wellness/dosha`).
///
/// Users can take, skip, revisit, retake, or reset their wellness profile at any time.
class DoshaWellnessScreen extends ConsumerStatefulWidget {
  const DoshaWellnessScreen({super.key});

  @override
  ConsumerState<DoshaWellnessScreen> createState() =>
      _DoshaWellnessScreenState();
}

class _DoshaWellnessScreenState extends ConsumerState<DoshaWellnessScreen> {
  final Map<PrakritiDimension, DoshaType> _answers = {};
  WellnessProfile? _profile;
  String? _errorMessage;
  bool _isEditing = false;

  String get _userId =>
      ref.read(supabaseAuthGatewayProvider).currentUserId ??
      'local-onboarding-user';

  @override
  void initState() {
    super.initState();
    _loadExisting();
  }

  Future<void> _loadExisting() async {
    final repo = ref.read(wellnessProfileRepositoryProvider);
    final res = await repo.getWellnessProfile(_userId);
    if (!mounted) return;
    final loaded = res.dataOrNull;
    setState(() {
      _profile = loaded;
      if (loaded != null) {
        _answers
          ..clear()
          ..addAll(loaded.answers);
      }
      _isEditing = loaded == null || loaded.isSkipped;
    });
  }

  Future<void> _onCalculateAndSave() async {
    final service = ref.read(doshaWellnessServiceProvider);
    final evaluated = service.evaluateAndBuildProfile(
      userId: _userId,
      answers: _answers,
    );
    if (evaluated.isFailure) {
      setState(() => _errorMessage = evaluated.failureOrNull?.message);
      return;
    }

    final repo = ref.read(wellnessProfileRepositoryProvider);
    final saved = await repo.saveWellnessProfile(evaluated.getOrThrow());
    if (!mounted) return;
    saved.fold(
      onSuccess: (p) => setState(() {
        _profile = p;
        _isEditing = false;
        _errorMessage = null;
      }),
      onFailure: (f) => setState(() => _errorMessage = f.message),
    );
  }

  Future<void> _onSkip() async {
    final repo = ref.read(wellnessProfileRepositoryProvider);
    final res = await repo.skipAssessment(_userId);
    if (!mounted) return;
    setState(() {
      _profile = res.dataOrNull;
      _isEditing = false;
      _errorMessage = null;
    });
  }

  Future<void> _onReset() async {
    final repo = ref.read(wellnessProfileRepositoryProvider);
    await repo.resetWellnessProfile(_userId);
    if (!mounted) return;
    setState(() {
      _profile = null;
      _answers.clear();
      _isEditing = true;
      _errorMessage = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      appBar: const AppTopBar(title: 'Ayurveda & Prakriti Wellness'),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            BentoCard(
              key: const Key('dosha_disclaimer_card'),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Traditional Wellness Personalization',
                    style: AppTypography.titleMedium.copyWith(
                      color: AppColors.saffron,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    WellnessProfile.nonMedicalDisclaimer,
                    style: AppTypography.bodyMedium,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            if (_errorMessage != null) ...[
              AppErrorPanel(
                key: const Key('dosha_error_panel'),
                message: _errorMessage!,
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            if (!_isEditing && _profile?.hasResult == true)
              _buildResultView(_profile!)
            else if (!_isEditing && _profile?.isSkipped == true)
              _buildSkippedView()
            else
              _buildQuestionnaire(),
          ],
        ),
      ),
    );
  }

  Widget _buildResultView(WellnessProfile profile) {
    final score = profile.scoreBreakdown!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        BentoCard(
          key: const Key('dosha_result_card'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _constitutionLabel(score.constitution),
                style: AppTypography.displayMedium.copyWith(
                  color: AppColors.saffron,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Vata ${score.vataPercent.round()}% • '
                'Pitta ${score.pittaPercent.round()}% • '
                'Kapha ${score.kaphaPercent.round()}%',
                style: AppTypography.bodyMedium,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        ...profile.recommendations.map(
          (rec) => Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: BentoCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(rec.title, style: AppTypography.titleMedium),
                  const SizedBox(height: AppSpacing.xs),
                  Text(rec.guidance, style: AppTypography.bodyMedium),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                key: const Key('dosha_retake_button'),
                onPressed: () => setState(() => _isEditing = true),
                child: const Text('Retake'),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: TextButton(
                key: const Key('dosha_reset_button'),
                onPressed: _onReset,
                child: const Text('Reset'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSkippedView() {
    return BentoCard(
      key: const Key('dosha_skipped_card'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Ayurveda Personalization Skipped',
            style: AppTypography.titleMedium,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'You can take the 7-dimension Prakriti reflection anytime.',
            style: AppTypography.bodyMedium,
          ),
          const SizedBox(height: AppSpacing.md),
          PrimaryButton(
            key: const Key('dosha_revisit_button'),
            label: 'Start Reflection',
            onPressed: () => setState(() => _isEditing = true),
          ),
        ],
      ),
    );
  }

  Widget _buildQuestionnaire() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ...DoshaWellnessService.questions.map(
          (q) => Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: BentoCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(q.prompt, style: AppTypography.titleMedium),
                  const SizedBox(height: AppSpacing.xs),
                  Material(
                    type: MaterialType.transparency,
                    child: RadioGroup<DoshaType>(
                      groupValue: _answers[q.dimension],
                      onChanged: (val) {
                        if (val != null) {
                          setState(() {
                            _answers[q.dimension] = val;
                            _errorMessage = null;
                          });
                        }
                      },
                      child: Column(
                        children: q.options
                            .map(
                              (opt) => RadioListTile<DoshaType>(
                                key: Key(
                                  'dosha_q_${q.dimension.name}_${opt.dosha.name}',
                                ),
                                title: Text(opt.label),
                                value: opt.dosha,
                              ),
                            )
                            .toList(growable: false),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        PrimaryButton(
          key: const Key('dosha_save_button'),
          label: 'Calculate & Save Wellness Profile',
          onPressed: _onCalculateAndSave,
        ),
        const SizedBox(height: AppSpacing.sm),
        Center(
          child: TextButton(
            key: const Key('dosha_skip_button'),
            onPressed: _onSkip,
            child: const Text('Skip for now'),
          ),
        ),
      ],
    );
  }

  static String _constitutionLabel(DoshaConstitution c) => switch (c) {
    DoshaConstitution.vataDominant => 'Vata Dominant',
    DoshaConstitution.pittaDominant => 'Pitta Dominant',
    DoshaConstitution.kaphaDominant => 'Kapha Dominant',
    DoshaConstitution.vataPitta => 'Vata-Pitta Dual',
    DoshaConstitution.pittaKapha => 'Pitta-Kapha Dual',
    DoshaConstitution.vataKapha => 'Vata-Kapha Dual',
    DoshaConstitution.tridoshic => 'Tridoshic Equilibrium',
  };
}

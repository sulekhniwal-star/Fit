import 'package:fitkarma/core/localization/app_strings.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_source.dart';
import 'package:fitkarma/features/health_tracking/domain/steps/step_entry.dart';
import 'package:fitkarma/features/health_tracking/presentation/steps/step_controller.dart';
import 'package:fitkarma/shared/presentation/theme/app_colors.dart';
import 'package:fitkarma/shared/presentation/theme/app_spacing.dart';
import 'package:fitkarma/shared/presentation/theme/app_typography.dart';
import 'package:fitkarma/shared/presentation/widgets/app_error_panel.dart';
import 'package:fitkarma/shared/presentation/widgets/app_scaffold.dart';
import 'package:fitkarma/shared/presentation/widgets/app_text_field.dart';
import 'package:fitkarma/shared/presentation/widgets/app_top_bar.dart';
import 'package:fitkarma/shared/presentation/widgets/bento_card.dart';
import 'package:fitkarma/shared/presentation/widgets/entity_sync_badge.dart';
import 'package:fitkarma/shared/presentation/widgets/primary_button.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Step tracking screen with daily total, source attribution, manual fallback,
/// historical days, and outbox synchronization.
class StepTrackingScreen extends ConsumerStatefulWidget {
  const StepTrackingScreen({super.key});

  @override
  ConsumerState<StepTrackingScreen> createState() => _StepTrackingScreenState();
}

class _StepTrackingScreenState extends ConsumerState<StepTrackingScreen> {
  final TextEditingController _stepsController = TextEditingController();

  @override
  void dispose() {
    _stepsController.dispose();
    super.dispose();
  }

  Future<void> _onLogManualSteps() async {
    final parsed = int.tryParse(_stepsController.text.trim()) ?? -1;
    final ok = await ref
        .read(stepControllerProvider.notifier)
        .logManualSteps(stepCount: parsed);
    if (ok && mounted) {
      _stepsController.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final state = ref.watch(stepControllerProvider);
    final controller = ref.read(stepControllerProvider.notifier);
    final today = state.todaySummary;

    return AppScaffold(
      autoSyncBanner: true,
      appBar: AppTopBar(
        title: strings.steps,
        actions: [
          IconButton(
            key: const Key('steps_sync_now_button'),
            tooltip: strings.refresh,
            onPressed: controller.syncNow,
            icon: const Icon(Icons.sync_rounded),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildDailyTotalCard(today, state.dailyGoal),
            const SizedBox(height: AppSpacing.lg),
            AppTextField(
              key: const Key('steps_manual_input'),
              label: 'Manual Steps Fallback',
              hint: 'e.g., 4500',
              controller: _stepsController,
              keyboardType: TextInputType.number,
              onChanged: (_) => controller.clearError(),
            ),
            if (state.error != null) ...[
              const SizedBox(height: AppSpacing.md),
              AppErrorPanel(
                key: const Key('steps_error_panel'),
                message: state.error!.message,
                errorCode: state.error!.code,
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            PrimaryButton(
              key: const Key('steps_submit_button'),
              label: 'Log Steps',
              isLoading: state.isSaving,
              onPressed: _onLogManualSteps,
            ),
            const SizedBox(height: AppSpacing.xl),
            Text('Historical Days', style: AppTypography.titleLarge),
            const SizedBox(height: AppSpacing.sm),
            if (state.historicalDays.isEmpty)
              BentoCard(
                key: const Key('steps_empty_history'),
                child: Text(
                  'No step history recorded yet.',
                  style: AppTypography.bodyMedium,
                ),
              )
            else
              ...state.historicalDays.map(
                (day) => Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: BentoCard(
                    key: Key(
                      'steps_day_${day.localDate.toIso8601String().substring(0, 10)}',
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${day.totalSteps} steps',
                                style: AppTypography.titleMedium,
                              ),
                              const SizedBox(height: AppSpacing.xxs),
                              Text(
                                '${day.localDate.toIso8601String().substring(0, 10)} • '
                                '${day.sources.map(_sourceLabel).join(', ')}',
                                style: AppTypography.labelSmall,
                              ),
                            ],
                          ),
                        ),
                        EntitySyncBadge(
                          state: day.allSynced
                              ? EntitySyncVisualState.synced
                              : EntitySyncVisualState.pending,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildDailyTotalCard(DailyStepSummary? today, int dailyGoal) {
    final total = today?.totalSteps ?? 0;
    final ratio = today?.progressRatio ?? 0.0;
    final sources = today?.sources ?? const <HealthSourceOrigin>[];

    return BentoCard(
      key: const Key('steps_daily_card'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("Today's Steps", style: AppTypography.titleMedium),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '$total / $dailyGoal',
            key: const Key('steps_daily_total'),
            style: AppTypography.displayMedium.copyWith(
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          LinearProgressIndicator(
            value: ratio,
            backgroundColor: AppColors.surfaceElevated,
            color: AppColors.primary,
            minHeight: 6,
          ),
          if (sources.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.xs,
              children: sources
                  .map(
                    (s) => Chip(
                      key: Key('steps_source_${s.name}'),
                      label: Text(_sourceLabel(s)),
                    ),
                  )
                  .toList(growable: false),
            ),
          ],
        ],
      ),
    );
  }

  static String _sourceLabel(HealthSourceOrigin origin) => switch (origin) {
    HealthSourceOrigin.manual => 'Manual',
    HealthSourceOrigin.healthConnect => 'Health Connect',
    HealthSourceOrigin.appleHealth => 'Apple Health',
    HealthSourceOrigin.bleDevice => 'BLE Device',
    HealthSourceOrigin.wearableDevice => 'Wearable',
    HealthSourceOrigin.cgmSensor => 'Sensor',
  };
}

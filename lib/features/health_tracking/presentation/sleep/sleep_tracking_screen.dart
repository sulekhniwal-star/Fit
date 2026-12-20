import 'package:fitkarma/core/localization/app_strings.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_source.dart';
import 'package:fitkarma/features/health_tracking/domain/sleep/sleep_entry.dart';
import 'package:fitkarma/features/health_tracking/presentation/sleep/sleep_controller.dart';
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

/// Nightly sleep & recovery logging screen (TASK 028).
class SleepTrackingScreen extends ConsumerStatefulWidget {
  const SleepTrackingScreen({super.key});

  @override
  ConsumerState<SleepTrackingScreen> createState() =>
      _SleepTrackingScreenState();
}

class _SleepTrackingScreenState extends ConsumerState<SleepTrackingScreen> {
  final TextEditingController _bedtimeController = TextEditingController(
    text: '23:00',
  );
  final TextEditingController _wakeTimeController = TextEditingController(
    text: '07:00',
  );
  final TextEditingController _deepController = TextEditingController();
  final TextEditingController _remController = TextEditingController();
  final TextEditingController _lightController = TextEditingController();
  final TextEditingController _awakeController = TextEditingController();
  final TextEditingController _sleepScoreController = TextEditingController();
  final TextEditingController _recoveryScoreController =
      TextEditingController();
  final TextEditingController _noteController = TextEditingController();

  int? _qualityRating;

  @override
  void dispose() {
    _bedtimeController.dispose();
    _wakeTimeController.dispose();
    _deepController.dispose();
    _remController.dispose();
    _lightController.dispose();
    _awakeController.dispose();
    _sleepScoreController.dispose();
    _recoveryScoreController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  double _parseOptionalDouble(TextEditingController c) {
    final text = c.text.trim();
    if (text.isEmpty) return 0;
    return double.tryParse(text) ?? -1;
  }

  double? _parseNullableDouble(TextEditingController c) {
    final text = c.text.trim();
    if (text.isEmpty) return null;
    return double.tryParse(text);
  }

  int? _parseNullableInt(TextEditingController c) {
    final text = c.text.trim();
    if (text.isEmpty) return null;
    return int.tryParse(text);
  }

  Future<void> _onLogSleep() async {
    final ok = await ref
        .read(sleepControllerProvider.notifier)
        .logSleepFromClockInputs(
          bedtimeHm: _bedtimeController.text,
          wakeTimeHm: _wakeTimeController.text,
          deepMinutes: _parseOptionalDouble(_deepController),
          remMinutes: _parseOptionalDouble(_remController),
          lightMinutes: _parseOptionalDouble(_lightController),
          awakeMinutes: _parseOptionalDouble(_awakeController),
          sleepScore: _parseNullableDouble(_sleepScoreController),
          recoveryScore: _parseNullableInt(_recoveryScoreController),
          qualityRating: _qualityRating,
          note: _noteController.text,
        );
    if (ok && mounted) {
      _deepController.clear();
      _remController.clear();
      _lightController.clear();
      _awakeController.clear();
      _sleepScoreController.clear();
      _recoveryScoreController.clear();
      _noteController.clear();
      setState(() => _qualityRating = null);
    }
  }

  Future<void> _onEditEntry(SleepEntry entry) async {
    final bedLocal = entry.bedtimeRange.start.toLocalWallClock();
    final wakeLocal = entry.bedtimeRange.end.toLocalWallClock();
    final result = await showDialog<_SleepEditResult>(
      context: context,
      builder: (_) => _EditSleepDialog(
        initialBedtime: _formatHm(bedLocal),
        initialWakeTime: _formatHm(wakeLocal),
        initialRecoveryScore: entry.recoveryScore?.toString() ?? '',
      ),
    );
    if (result != null && mounted) {
      await ref
          .read(sleepControllerProvider.notifier)
          .editEntry(
            entry: entry,
            bedtimeHm: result.bedtimeHm,
            wakeTimeHm: result.wakeTimeHm,
            recoveryScore: result.recoveryScore,
          );
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final state = ref.watch(sleepControllerProvider);
    final controller = ref.read(sleepControllerProvider.notifier);

    return AppScaffold(
      autoSyncBanner: true,
      appBar: AppTopBar(
        title: strings.sleep,
        actions: [
          IconButton(
            key: const Key('sleep_sync_now_button'),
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
            _buildSummaryCard(state.summary),
            const SizedBox(height: AppSpacing.lg),
            Text('Log Nightly Sleep', style: AppTypography.titleMedium),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: AppTextField(
                    key: const Key('sleep_bedtime_input'),
                    label: 'Bedtime (HH:MM)',
                    hint: '23:00',
                    controller: _bedtimeController,
                    onChanged: (_) => controller.clearError(),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: AppTextField(
                    key: const Key('sleep_waketime_input'),
                    label: 'Wake time (HH:MM)',
                    hint: '07:00',
                    controller: _wakeTimeController,
                    onChanged: (_) => controller.clearError(),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: AppTextField(
                    key: const Key('sleep_deep_input'),
                    label: 'Deep (min)',
                    hint: '90',
                    controller: _deepController,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => controller.clearError(),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: AppTextField(
                    key: const Key('sleep_rem_input'),
                    label: 'REM (min)',
                    hint: '110',
                    controller: _remController,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => controller.clearError(),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: AppTextField(
                    key: const Key('sleep_light_input'),
                    label: 'Light (min)',
                    hint: '240',
                    controller: _lightController,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => controller.clearError(),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: AppTextField(
                    key: const Key('sleep_awake_input'),
                    label: 'Awake (min)',
                    hint: '20',
                    controller: _awakeController,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => controller.clearError(),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: AppTextField(
                    key: const Key('sleep_score_input'),
                    label: 'Sleep Score (0-100)',
                    hint: '85',
                    controller: _sleepScoreController,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => controller.clearError(),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: AppTextField(
                    key: const Key('sleep_recovery_input'),
                    label: 'Readiness (0-100)',
                    hint: '82',
                    controller: _recoveryScoreController,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => controller.clearError(),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text('Sleep Quality (1-5)', style: AppTypography.labelSmall),
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.xs,
              children: List.generate(5, (idx) {
                final rating = idx + 1;
                return ChoiceChip(
                  key: Key('sleep_quality_$rating'),
                  label: Text('$rating'),
                  selected: _qualityRating == rating,
                  onSelected: (selected) {
                    setState(() => _qualityRating = selected ? rating : null);
                  },
                );
              }),
            ),
            const SizedBox(height: AppSpacing.sm),
            AppTextField(
              key: const Key('sleep_note_input'),
              label: 'Note (optional)',
              hint: 'Rested, minimal wakeups',
              controller: _noteController,
            ),
            if (state.error != null) ...[
              const SizedBox(height: AppSpacing.md),
              AppErrorPanel(
                key: const Key('sleep_error_panel'),
                message: state.error!.message,
                errorCode: state.error!.code,
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            PrimaryButton(
              key: const Key('sleep_submit_button'),
              label: 'Log Sleep',
              isLoading: state.isLoading,
              onPressed: _onLogSleep,
            ),
            const SizedBox(height: AppSpacing.xl),
            Text('Nightly History', style: AppTypography.titleMedium),
            const SizedBox(height: AppSpacing.sm),
            if (state.entries.isEmpty)
              const BentoCard(
                key: Key('sleep_empty_history'),
                child: Padding(
                  padding: EdgeInsets.all(AppSpacing.md),
                  child: Text('No sleep records logged yet.'),
                ),
              )
            else
              ...state.entries.map(_buildEntryTile),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryCard(SleepSummary summary) {
    final latest = summary.latest;
    final latestText =
        latest == null ? '--' : _formatDuration(latest.durationMinutes);
    final avgText = summary.sevenNightAverageMinutes == null
        ? '--'
        : _formatDuration(summary.sevenNightAverageMinutes!.round());

    return BentoCard(
      key: const Key('sleep_summary_card'),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Latest Night', style: AppTypography.labelSmall),
            const SizedBox(height: AppSpacing.xs),
            Text(
              latestText,
              key: const Key('sleep_latest_duration'),
              style: AppTypography.displayMedium,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              '7-night avg: $avgText (${summary.recordCount} nights)',
              style: AppTypography.labelSmall.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            if (latest?.sleep.sleepScore != null ||
                latest?.recoveryScore != null) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                [
                  if (latest?.sleep.sleepScore != null)
                    'Sleep score: ${latest!.sleep.sleepScore!.round()}',
                  if (latest?.recoveryScore != null)
                    'Readiness: ${latest!.recoveryScore}',
                ].join(' • '),
                style: AppTypography.labelSmall,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildEntryTile(SleepEntry entry) {
    final dateStr = entry.sleepDate.toIso8601String().substring(0, 10);
    final bedLocal = entry.bedtimeRange.start.toLocalWallClock();
    final wakeLocal = entry.bedtimeRange.end.toLocalWallClock();
    final timeRangeText = '${_formatHm(bedLocal)} -> ${_formatHm(wakeLocal)}';

    return Padding(
      key: Key('sleep_entry_${entry.id}'),
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: BentoCard(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '$dateStr • ${_formatDuration(entry.durationMinutes)}',
                          style: AppTypography.titleMedium,
                        ),
                        Text(
                          '$timeRangeText • ${_sourceLabel(entry.source.origin)}',
                          style: AppTypography.labelSmall.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  EntitySyncBadge(
                    state: entry.isSynced
                        ? EntitySyncVisualState.synced
                        : EntitySyncVisualState.pending,
                  ),
                  IconButton(
                    tooltip: 'Edit',
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: () => _onEditEntry(entry),
                  ),
                  IconButton(
                    tooltip: 'Delete',
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => ref
                        .read(sleepControllerProvider.notifier)
                        .deleteEntry(entry.id),
                  ),
                ],
              ),
              if (entry.hasStages) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Deep ${entry.sleep.deepMinutes.round()}m • REM ${entry.sleep.remMinutes.round()}m • Light ${entry.sleep.lightMinutes.round()}m • Awake ${entry.sleep.awakeMinutes.round()}m',
                  style: AppTypography.labelSmall,
                ),
              ],
              if (entry.sleep.sleepScore != null ||
                  entry.recoveryScore != null ||
                  entry.qualityRating != null) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  [
                    if (entry.sleep.sleepScore != null)
                      'Score ${entry.sleep.sleepScore!.round()}',
                    if (entry.recoveryScore != null)
                      'Readiness ${entry.recoveryScore}',
                    if (entry.qualityRating != null)
                      'Quality ${entry.qualityRating}/5',
                  ].join(' • '),
                  style: AppTypography.labelSmall,
                ),
              ],
              if (entry.note != null && entry.note!.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(entry.note!, style: AppTypography.labelSmall),
              ],
            ],
          ),
        ),
      ),
    );
  }

  static String _formatDuration(int totalMinutes) {
    final h = totalMinutes ~/ 60;
    final m = totalMinutes % 60;
    return '${h}h ${m}m';
  }

  static String _formatHm(DateTime dt) {
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  static String _sourceLabel(HealthSourceOrigin origin) {
    switch (origin) {
      case HealthSourceOrigin.manual:
        return 'Manual';
      case HealthSourceOrigin.healthConnect:
        return 'Health Connect';
      case HealthSourceOrigin.appleHealth:
        return 'Apple Health';
      case HealthSourceOrigin.bleDevice:
        return 'BLE Device';
      case HealthSourceOrigin.wearableDevice:
        return 'Wearable';
      case HealthSourceOrigin.cgmSensor:
        return 'CGM Sensor';
    }
  }
}

class _SleepEditResult {
  final String bedtimeHm;
  final String wakeTimeHm;
  final int? recoveryScore;

  const _SleepEditResult({
    required this.bedtimeHm,
    required this.wakeTimeHm,
    this.recoveryScore,
  });
}

class _EditSleepDialog extends StatefulWidget {
  final String initialBedtime;
  final String initialWakeTime;
  final String initialRecoveryScore;

  const _EditSleepDialog({
    required this.initialBedtime,
    required this.initialWakeTime,
    required this.initialRecoveryScore,
  });

  @override
  State<_EditSleepDialog> createState() => _EditSleepDialogState();
}

class _EditSleepDialogState extends State<_EditSleepDialog> {
  late final TextEditingController _bedController = TextEditingController(
    text: widget.initialBedtime,
  );
  late final TextEditingController _wakeController = TextEditingController(
    text: widget.initialWakeTime,
  );
  late final TextEditingController _recoveryController = TextEditingController(
    text: widget.initialRecoveryScore,
  );

  @override
  void dispose() {
    _bedController.dispose();
    _wakeController.dispose();
    _recoveryController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit Sleep'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppTextField(
            key: const Key('sleep_edit_bedtime_input'),
            label: 'Bedtime (HH:MM)',
            controller: _bedController,
          ),
          const SizedBox(height: AppSpacing.sm),
          AppTextField(
            key: const Key('sleep_edit_waketime_input'),
            label: 'Wake time (HH:MM)',
            controller: _wakeController,
          ),
          const SizedBox(height: AppSpacing.sm),
          AppTextField(
            key: const Key('sleep_edit_recovery_input'),
            label: 'Readiness (0-100)',
            controller: _recoveryController,
            keyboardType: TextInputType.number,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        TextButton(
          key: const Key('sleep_edit_save'),
          onPressed: () {
            Navigator.of(context).pop(
              _SleepEditResult(
                bedtimeHm: _bedController.text,
                wakeTimeHm: _wakeController.text,
                recoveryScore: int.tryParse(_recoveryController.text.trim()),
              ),
            );
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}

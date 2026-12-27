import 'package:fitkarma/core/localization/app_strings.dart';
import 'package:fitkarma/features/health_tracking/domain/body_measurements/body_measurement_entry.dart';
import 'package:fitkarma/features/health_tracking/presentation/body_measurements/body_measurement_controller.dart';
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

/// Local-first body measurements screen with unit normalization & edit/delete.
class BodyMeasurementScreen extends ConsumerStatefulWidget {
  const BodyMeasurementScreen({super.key});

  @override
  ConsumerState<BodyMeasurementScreen> createState() =>
      _BodyMeasurementScreenState();
}

class _BodyMeasurementScreenState extends ConsumerState<BodyMeasurementScreen> {
  final TextEditingController _waistController = TextEditingController();
  final TextEditingController _hipController = TextEditingController();
  final TextEditingController _chestController = TextEditingController();
  final TextEditingController _armController = TextEditingController();
  final TextEditingController _thighController = TextEditingController();
  final TextEditingController _bodyFatController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();

  @override
  void dispose() {
    _waistController.dispose();
    _hipController.dispose();
    _chestController.dispose();
    _armController.dispose();
    _thighController.dispose();
    _bodyFatController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  double? _parseNullable(TextEditingController c) {
    final text = c.text.trim();
    if (text.isEmpty) return null;
    return double.tryParse(text) ?? -1;
  }

  Future<void> _onSubmit() async {
    final ok = await ref
        .read(bodyMeasurementControllerProvider.notifier)
        .addEntry(
          waist: _parseNullable(_waistController),
          hip: _parseNullable(_hipController),
          chest: _parseNullable(_chestController),
          arm: _parseNullable(_armController),
          thigh: _parseNullable(_thighController),
          bodyFatPercent: _parseNullable(_bodyFatController),
          note: _noteController.text,
        );
    if (ok && mounted) {
      _waistController.clear();
      _hipController.clear();
      _chestController.clear();
      _armController.clear();
      _thighController.clear();
      _bodyFatController.clear();
      _noteController.clear();
    }
  }

  Future<void> _onEditEntry(
    BodyMeasurementEntry entry,
    LengthUnit unit,
  ) async {
    final initialWaist = entry.valueIn(entry.waistCm, unit);
    final result = await showDialog<_BodyMeasurementEditResult>(
      context: context,
      builder: (_) => _EditBodyMeasurementDialog(
        unitSymbol: unit.symbol,
        initialWaist: initialWaist?.toStringAsFixed(1) ?? '',
        initialBodyFat: entry.bodyFatPercent?.toStringAsFixed(1) ?? '',
      ),
    );
    if (result != null && mounted) {
      await ref
          .read(bodyMeasurementControllerProvider.notifier)
          .editEntry(
            id: entry.id,
            unit: unit,
            waist: result.waist,
            hip: entry.valueIn(entry.hipCm, unit),
            chest: entry.valueIn(entry.chestCm, unit),
            arm: entry.valueIn(entry.armCm, unit),
            thigh: entry.valueIn(entry.thighCm, unit),
            bodyFatPercent: result.bodyFatPercent,
            note: entry.note,
          );
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final state = ref.watch(bodyMeasurementControllerProvider);
    final controller = ref.read(bodyMeasurementControllerProvider.notifier);
    final unit = state.selectedUnit;

    return AppScaffold(
      autoSyncBanner: true,
      appBar: AppTopBar(
        title: 'Body Measurements',
        actions: [
          IconButton(
            key: const Key('bm_sync_now_button'),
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
            _buildSummaryCard(state.latest, unit),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                ChoiceChip(
                  key: const Key('bm_unit_cm'),
                  label: const Text('cm'),
                  selected: unit == LengthUnit.cm,
                  onSelected: (_) => controller.setUnit(LengthUnit.cm),
                ),
                const SizedBox(width: AppSpacing.sm),
                ChoiceChip(
                  key: const Key('bm_unit_in'),
                  label: const Text('in'),
                  selected: unit == LengthUnit.inches,
                  onSelected: (_) => controller.setUnit(LengthUnit.inches),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: AppTextField(
                    key: const Key('bm_waist_input'),
                    label: 'Waist (${unit.symbol})',
                    hint: unit == LengthUnit.cm ? '80.0' : '31.5',
                    controller: _waistController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    onChanged: (_) => controller.clearError(),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: AppTextField(
                    key: const Key('bm_hip_input'),
                    label: 'Hip (${unit.symbol})',
                    hint: unit == LengthUnit.cm ? '95.0' : '37.4',
                    controller: _hipController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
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
                    key: const Key('bm_chest_input'),
                    label: 'Chest (${unit.symbol})',
                    hint: unit == LengthUnit.cm ? '98.0' : '38.6',
                    controller: _chestController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    onChanged: (_) => controller.clearError(),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: AppTextField(
                    key: const Key('bm_arm_input'),
                    label: 'Arm (${unit.symbol})',
                    hint: unit == LengthUnit.cm ? '34.0' : '13.4',
                    controller: _armController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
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
                    key: const Key('bm_thigh_input'),
                    label: 'Thigh (${unit.symbol})',
                    hint: unit == LengthUnit.cm ? '56.0' : '22.0',
                    controller: _thighController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    onChanged: (_) => controller.clearError(),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: AppTextField(
                    key: const Key('bm_body_fat_input'),
                    label: 'Body Fat (%)',
                    hint: '18.5',
                    controller: _bodyFatController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    onChanged: (_) => controller.clearError(),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            AppTextField(
              key: const Key('bm_note_input'),
              label: 'Note (optional)',
              hint: 'Morning fasted check-in',
              controller: _noteController,
            ),
            if (state.error != null) ...[
              const SizedBox(height: AppSpacing.md),
              AppErrorPanel(
                key: const Key('bm_error_panel'),
                message: state.error!.message,
                errorCode: state.error!.code,
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            PrimaryButton(
              key: const Key('bm_submit_button'),
              label: 'Log Measurements',
              isLoading: state.isLoading,
              onPressed: _onSubmit,
            ),
            const SizedBox(height: AppSpacing.xl),
            Text('History', style: AppTypography.titleMedium),
            const SizedBox(height: AppSpacing.sm),
            if (state.entries.isEmpty)
              const BentoCard(
                key: Key('bm_empty_history'),
                child: Padding(
                  padding: EdgeInsets.all(AppSpacing.md),
                  child: Text('No body measurements logged yet.'),
                ),
              )
            else
              ...state.entries.map((entry) => _buildHistoryTile(entry, unit)),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryCard(BodyMeasurementEntry? latest, LengthUnit unit) {
    final parts = <String>[];
    if (latest != null) {
      if (latest.waistCm != null) {
        parts.add(
          'Waist ${latest.valueIn(latest.waistCm, unit)!.toStringAsFixed(1)} ${unit.symbol}',
        );
      }
      if (latest.hipCm != null) {
        parts.add(
          'Hip ${latest.valueIn(latest.hipCm, unit)!.toStringAsFixed(1)} ${unit.symbol}',
        );
      }
      if (latest.chestCm != null) {
        parts.add(
          'Chest ${latest.valueIn(latest.chestCm, unit)!.toStringAsFixed(1)} ${unit.symbol}',
        );
      }
      if (latest.bodyFatPercent != null) {
        parts.add('BF ${latest.bodyFatPercent!.toStringAsFixed(1)}%');
      }
    }

    return BentoCard(
      key: const Key('bm_summary_card'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Latest Measurements', style: AppTypography.titleMedium),
          const SizedBox(height: AppSpacing.xs),
          Text(
            parts.isEmpty ? '--' : parts.join(' • '),
            key: const Key('bm_latest_summary_text'),
            style: AppTypography.bodyMedium,
          ),
          if (latest?.waistToHipRatio != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Waist-to-Hip Ratio: ${latest!.waistToHipRatio!.toStringAsFixed(2)}',
              style: AppTypography.labelSmall.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildHistoryTile(BodyMeasurementEntry entry, LengthUnit unit) {
    final localDt = entry.recordedAt.toLocalWallClock();
    final dateStr = localDt.toIso8601String().substring(0, 10);
    final metrics = <String>[
      if (entry.waistCm != null)
        'Waist ${entry.valueIn(entry.waistCm, unit)!.toStringAsFixed(1)} ${unit.symbol}',
      if (entry.hipCm != null)
        'Hip ${entry.valueIn(entry.hipCm, unit)!.toStringAsFixed(1)} ${unit.symbol}',
      if (entry.chestCm != null)
        'Chest ${entry.valueIn(entry.chestCm, unit)!.toStringAsFixed(1)} ${unit.symbol}',
      if (entry.armCm != null)
        'Arm ${entry.valueIn(entry.armCm, unit)!.toStringAsFixed(1)} ${unit.symbol}',
      if (entry.thighCm != null)
        'Thigh ${entry.valueIn(entry.thighCm, unit)!.toStringAsFixed(1)} ${unit.symbol}',
      if (entry.bodyFatPercent != null)
        'BF ${entry.bodyFatPercent!.toStringAsFixed(1)}%',
    ];

    return Padding(
      key: Key('bm_entry_${entry.id}'),
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: BentoCard(
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(metrics.join(' • '), style: AppTypography.titleMedium),
                  Text(
                    dateStr,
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
              onPressed: () => _onEditEntry(entry, unit),
            ),
            IconButton(
              tooltip: 'Delete',
              icon: const Icon(Icons.delete_outline),
              onPressed: () => ref
                  .read(bodyMeasurementControllerProvider.notifier)
                  .deleteEntry(entry.id),
            ),
          ],
        ),
      ),
    );
  }
}

class _BodyMeasurementEditResult {
  final double? waist;
  final double? bodyFatPercent;

  const _BodyMeasurementEditResult({this.waist, this.bodyFatPercent});
}

class _EditBodyMeasurementDialog extends StatefulWidget {
  final String unitSymbol;
  final String initialWaist;
  final String initialBodyFat;

  const _EditBodyMeasurementDialog({
    required this.unitSymbol,
    required this.initialWaist,
    required this.initialBodyFat,
  });

  @override
  State<_EditBodyMeasurementDialog> createState() =>
      _EditBodyMeasurementDialogState();
}

class _EditBodyMeasurementDialogState
    extends State<_EditBodyMeasurementDialog> {
  late final TextEditingController _waistController = TextEditingController(
    text: widget.initialWaist,
  );
  late final TextEditingController _bodyFatController = TextEditingController(
    text: widget.initialBodyFat,
  );

  @override
  void dispose() {
    _waistController.dispose();
    _bodyFatController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit Measurements'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppTextField(
            key: const Key('bm_edit_waist_input'),
            label: 'Waist (${widget.unitSymbol})',
            controller: _waistController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
          ),
          const SizedBox(height: AppSpacing.sm),
          AppTextField(
            key: const Key('bm_edit_body_fat_input'),
            label: 'Body Fat (%)',
            controller: _bodyFatController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        TextButton(
          key: const Key('bm_edit_save'),
          onPressed: () {
            Navigator.of(context).pop(
              _BodyMeasurementEditResult(
                waist: double.tryParse(_waistController.text.trim()),
                bodyFatPercent: double.tryParse(_bodyFatController.text.trim()),
              ),
            );
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}

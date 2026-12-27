import 'package:fitkarma/core/localization/app_strings.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_unit.dart';
import 'package:fitkarma/features/health_tracking/domain/vitals/vitals_entry.dart';
import 'package:fitkarma/features/health_tracking/presentation/vitals/vitals_controller.dart';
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

/// Encrypted local-first Blood Pressure & Manual Glucose screen (TASK 032B).
///
/// Displays raw user-entered measurements with source attribution and zero
/// clinical interpretation, diagnosis, or medical advice.
class VitalsTrackingScreen extends ConsumerStatefulWidget {
  const VitalsTrackingScreen({super.key});

  @override
  ConsumerState<VitalsTrackingScreen> createState() =>
      _VitalsTrackingScreenState();
}

class _VitalsTrackingScreenState extends ConsumerState<VitalsTrackingScreen> {
  final TextEditingController _sysController = TextEditingController();
  final TextEditingController _diaController = TextEditingController();
  final TextEditingController _pulseController = TextEditingController();
  final TextEditingController _glucoseController = TextEditingController();

  @override
  void dispose() {
    _sysController.dispose();
    _diaController.dispose();
    _pulseController.dispose();
    _glucoseController.dispose();
    super.dispose();
  }

  Future<void> _onLogBp() async {
    final sys = double.tryParse(_sysController.text.trim()) ?? -1;
    final dia = double.tryParse(_diaController.text.trim()) ?? -1;
    final pulse = int.tryParse(_pulseController.text.trim());
    final ok = await ref
        .read(vitalsControllerProvider.notifier)
        .addBloodPressure(systolic: sys, diastolic: dia, pulseBpm: pulse);
    if (ok && mounted) {
      _sysController.clear();
      _diaController.clear();
      _pulseController.clear();
    }
  }

  Future<void> _onLogGlucose() async {
    final val = double.tryParse(_glucoseController.text.trim()) ?? -1;
    final ok = await ref
        .read(vitalsControllerProvider.notifier)
        .addGlucose(value: val);
    if (ok && mounted) {
      _glucoseController.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final state = ref.watch(vitalsControllerProvider);
    final controller = ref.read(vitalsControllerProvider.notifier);

    return AppScaffold(
      autoSyncBanner: true,
      appBar: AppTopBar(
        title: 'Blood Pressure & Glucose',
        actions: [
          IconButton(
            key: const Key('vitals_sync_now_button'),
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
            BentoCard(
              key: const Key('vitals_disclaimer_card'),
              child: Text(
                'Personal log only. FitKarma does not provide diagnosis, interpretation, or medical advice. Entries are encrypted locally.',
                style: AppTypography.labelSmall.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(strings.bloodPressure, style: AppTypography.titleLarge),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: AppTextField(
                    key: const Key('vitals_bp_sys_input'),
                    label: 'Systolic (mmHg)',
                    hint: '120',
                    controller: _sysController,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => controller.clearBpError(),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: AppTextField(
                    key: const Key('vitals_bp_dia_input'),
                    label: 'Diastolic (mmHg)',
                    hint: '80',
                    controller: _diaController,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => controller.clearBpError(),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            AppTextField(
              key: const Key('vitals_bp_pulse_input'),
              label: 'Pulse (bpm, optional)',
              hint: '72',
              controller: _pulseController,
              keyboardType: TextInputType.number,
              onChanged: (_) => controller.clearBpError(),
            ),
            if (state.bpError != null) ...[
              const SizedBox(height: AppSpacing.sm),
              AppErrorPanel(
                key: const Key('vitals_bp_error_panel'),
                message: state.bpError!.message,
                errorCode: state.bpError!.code,
              ),
            ],
            const SizedBox(height: AppSpacing.sm),
            PrimaryButton(
              key: const Key('vitals_bp_submit_button'),
              label: 'Log Blood Pressure',
              isLoading: state.isLoading,
              onPressed: _onLogBp,
            ),
            const SizedBox(height: AppSpacing.md),
            if (state.bpEntries.isEmpty)
              const BentoCard(
                key: Key('vitals_bp_empty'),
                child: Text('No blood pressure readings logged yet.'),
              )
            else
              ...state.bpEntries.map(_buildBpTile),
            const SizedBox(height: AppSpacing.xl),
            Text(strings.bloodGlucose, style: AppTypography.titleLarge),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                ChoiceChip(
                  key: const Key('vitals_glu_unit_mgdl'),
                  label: Text(HealthUnit.mgPerDl.symbol),
                  selected: state.selectedGlucoseUnit == HealthUnit.mgPerDl,
                  onSelected: (_) =>
                      controller.setGlucoseUnit(HealthUnit.mgPerDl),
                ),
                const SizedBox(width: AppSpacing.sm),
                ChoiceChip(
                  key: const Key('vitals_glu_unit_mmoll'),
                  label: Text(HealthUnit.mmolPerL.symbol),
                  selected: state.selectedGlucoseUnit == HealthUnit.mmolPerL,
                  onSelected: (_) =>
                      controller.setGlucoseUnit(HealthUnit.mmolPerL),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.xs,
              children: GlucoseMealContext.values
                  .map(
                    (ctx) => ChoiceChip(
                      key: Key('vitals_glu_ctx_${ctx.name}'),
                      label: Text(ctx.name),
                      selected: state.selectedMealContext == ctx,
                      onSelected: (_) => controller.setMealContext(ctx),
                    ),
                  )
                  .toList(growable: false),
            ),
            const SizedBox(height: AppSpacing.sm),
            AppTextField(
              key: const Key('vitals_glu_value_input'),
              label: 'Glucose (${state.selectedGlucoseUnit.symbol})',
              hint: state.selectedGlucoseUnit == HealthUnit.mgPerDl
                  ? '95'
                  : '5.3',
              controller: _glucoseController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              onChanged: (_) => controller.clearGlucoseError(),
            ),
            if (state.glucoseError != null) ...[
              const SizedBox(height: AppSpacing.sm),
              AppErrorPanel(
                key: const Key('vitals_glu_error_panel'),
                message: state.glucoseError!.message,
                errorCode: state.glucoseError!.code,
              ),
            ],
            const SizedBox(height: AppSpacing.sm),
            PrimaryButton(
              key: const Key('vitals_glu_submit_button'),
              label: 'Log Glucose',
              isLoading: state.isLoading,
              onPressed: _onLogGlucose,
            ),
            const SizedBox(height: AppSpacing.md),
            if (state.glucoseEntries.isEmpty)
              const BentoCard(
                key: Key('vitals_glu_empty'),
                child: Text('No glucose readings logged yet.'),
              )
            else
              ...state.glucoseEntries.map(
                (e) => _buildGlucoseTile(e, state.selectedGlucoseUnit),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildBpTile(BloodPressureEntry entry) {
    final sys = entry.bloodPressure.systolicMmHg.round();
    final dia = entry.bloodPressure.diastolicMmHg.round();
    return Padding(
      key: Key('vitals_bp_entry_${entry.id}'),
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: BentoCard(
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$sys/$dia mmHg${entry.pulseBpm != null ? ' • ${entry.pulseBpm} bpm' : ''}',
                    style: AppTypography.titleMedium,
                  ),
                  Text(
                    'Source: ${entry.source.origin.name}',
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
              key: Key('vitals_bp_delete_${entry.id}'),
              tooltip: 'Delete',
              icon: const Icon(Icons.delete_outline),
              onPressed: () => ref
                  .read(vitalsControllerProvider.notifier)
                  .deleteBloodPressure(entry.id),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGlucoseTile(GlucoseEntry entry, HealthUnit unit) {
    final val = entry.valueIn(unit).toStringAsFixed(1);
    return Padding(
      key: Key('vitals_glu_entry_${entry.id}'),
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: BentoCard(
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$val ${unit.symbol}',
                    style: AppTypography.titleMedium,
                  ),
                  Text(
                    '${entry.glucose.mealContext.name} • ${entry.source.origin.name}',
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
              key: Key('vitals_glu_delete_${entry.id}'),
              tooltip: 'Delete',
              icon: const Icon(Icons.delete_outline),
              onPressed: () => ref
                  .read(vitalsControllerProvider.notifier)
                  .deleteGlucose(entry.id),
            ),
          ],
        ),
      ),
    );
  }
}

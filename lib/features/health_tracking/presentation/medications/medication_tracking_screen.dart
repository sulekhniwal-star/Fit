import 'package:fitkarma/core/localization/app_strings.dart';
import 'package:fitkarma/features/health_tracking/domain/medications/medication_record.dart';
import 'package:fitkarma/features/health_tracking/presentation/medications/medication_controller.dart';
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

/// Encrypted local-first medication tracking screen (TASK 031).
class MedicationTrackingScreen extends ConsumerStatefulWidget {
  const MedicationTrackingScreen({super.key});

  @override
  ConsumerState<MedicationTrackingScreen> createState() =>
      _MedicationTrackingScreenState();
}

class _MedicationTrackingScreenState
    extends ConsumerState<MedicationTrackingScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _dosageController = TextEditingController();
  final TextEditingController _frequencyController = TextEditingController();
  final TextEditingController _instructionsController = TextEditingController();
  final TextEditingController _scheduleController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _dosageController.dispose();
    _frequencyController.dispose();
    _instructionsController.dispose();
    _scheduleController.dispose();
    super.dispose();
  }

  Future<void> _onSubmit() async {
    final ok = await ref
        .read(medicationControllerProvider.notifier)
        .addMedication(
          name: _nameController.text,
          dosage: _dosageController.text,
          frequency: _frequencyController.text,
          instructions: _instructionsController.text,
          scheduleRaw: _scheduleController.text,
        );
    if (ok && mounted) {
      _nameController.clear();
      _dosageController.clear();
      _frequencyController.clear();
      _instructionsController.clear();
      _scheduleController.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final state = ref.watch(medicationControllerProvider);
    final controller = ref.read(medicationControllerProvider.notifier);

    return AppScaffold(
      autoSyncBanner: true,
      appBar: AppTopBar(
        title: 'Medications',
        actions: [
          IconButton(
            key: const Key('med_sync_now_button'),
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
              key: const Key('med_disclaimer_card'),
              child: Text(
                'Personal log only. FitKarma does not provide medical recommendations. Records are encrypted locally.',
                style: AppTypography.labelSmall.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              key: const Key('med_name_input'),
              label: 'Medication Name',
              hint: 'e.g. Vitamin D3',
              controller: _nameController,
              onChanged: (_) => controller.clearError(),
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: AppTextField(
                    key: const Key('med_dosage_input'),
                    label: 'Dosage',
                    hint: 'e.g. 1000 IU',
                    controller: _dosageController,
                    onChanged: (_) => controller.clearError(),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: AppTextField(
                    key: const Key('med_frequency_input'),
                    label: 'Frequency',
                    hint: 'e.g. Once daily',
                    controller: _frequencyController,
                    onChanged: (_) => controller.clearError(),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            AppTextField(
              key: const Key('med_schedule_input'),
              label: 'Schedule Times (HH:MM, optional)',
              hint: '08:00, 20:00',
              controller: _scheduleController,
              onChanged: (_) => controller.clearError(),
            ),
            const SizedBox(height: AppSpacing.sm),
            AppTextField(
              key: const Key('med_instructions_input'),
              label: 'Instructions (optional)',
              hint: 'With food',
              controller: _instructionsController,
              onChanged: (_) => controller.clearError(),
            ),
            if (state.error != null) ...[
              const SizedBox(height: AppSpacing.md),
              AppErrorPanel(
                key: const Key('med_error_panel'),
                message: state.error!.message,
                errorCode: state.error!.code,
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            PrimaryButton(
              key: const Key('med_submit_button'),
              label: 'Save Medication',
              isLoading: state.isLoading,
              onPressed: _onSubmit,
            ),
            const SizedBox(height: AppSpacing.xl),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Medication List', style: AppTypography.titleMedium),
                TextButton.icon(
                  key: const Key('med_toggle_privacy'),
                  onPressed: controller.toggleSensitiveVisibility,
                  icon: Icon(
                    state.hideSensitiveDetails
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    size: 18,
                  ),
                  label: Text(
                    state.hideSensitiveDetails ? 'Show details' : 'Hide details',
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            if (state.records.isEmpty)
              const BentoCard(
                key: Key('med_empty_history'),
                child: Padding(
                  padding: EdgeInsets.all(AppSpacing.md),
                  child: Text('No medications logged yet.'),
                ),
              )
            else
              ...state.records.map(
                (record) => _buildRecordTile(
                  record,
                  hideDetails: state.hideSensitiveDetails,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecordTile(
    MedicationRecord record, {
    required bool hideDetails,
  }) {
    final title = hideDetails ? '•••••• (protected)' : record.name;
    final subtitle = hideDetails
        ? '${record.status.name} • ${record.scheduleSlots.length} reminder(s)'
        : '${record.dosage} • ${record.frequency} • ${record.status.name}';

    return Padding(
      key: Key('med_record_${record.id}'),
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: BentoCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: AppTypography.titleMedium),
                      Text(
                        subtitle,
                        style: AppTypography.labelSmall.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                EntitySyncBadge(
                  state: record.isSynced
                      ? EntitySyncVisualState.synced
                      : EntitySyncVisualState.pending,
                ),
                IconButton(
                  key: Key('med_delete_${record.id}'),
                  tooltip: 'Delete',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => ref
                      .read(medicationControllerProvider.notifier)
                      .deleteMedication(record.id),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.xs,
              children: [
                ActionChip(
                  key: Key('med_taken_${record.id}'),
                  label: const Text('Mark Taken'),
                  onPressed: () => ref
                      .read(medicationControllerProvider.notifier)
                      .logDose(record.id, MedicationDoseStatus.taken),
                ),
                ActionChip(
                  key: Key('med_skip_${record.id}'),
                  label: const Text('Skip'),
                  onPressed: () => ref
                      .read(medicationControllerProvider.notifier)
                      .logDose(record.id, MedicationDoseStatus.skipped),
                ),
              ],
            ),
            if (record.doseHistory.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Latest dose: ${record.doseHistory.first.status.name} (${record.doseHistory.length} logged)',
                style: AppTypography.labelSmall,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

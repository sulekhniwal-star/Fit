import 'package:fitkarma/core/localization/app_strings.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_unit.dart';
import 'package:fitkarma/features/health_tracking/domain/water/water_entry.dart';
import 'package:fitkarma/features/health_tracking/presentation/water/water_controller.dart';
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

/// Local-first water tracking screen with quick add, custom amount, goal, and sync.
class WaterTrackingScreen extends ConsumerStatefulWidget {
  const WaterTrackingScreen({super.key});

  @override
  ConsumerState<WaterTrackingScreen> createState() =>
      _WaterTrackingScreenState();
}

class _WaterTrackingScreenState extends ConsumerState<WaterTrackingScreen> {
  final TextEditingController _customController = TextEditingController();

  @override
  void dispose() {
    _customController.dispose();
    super.dispose();
  }

  String _formatVolume(AppStrings strings, int ml, HealthUnit unit) {
    if (unit == HealthUnit.liters) {
      return strings.waterLiters(ml / 1000.0);
    }
    return strings.waterMilliliters(ml);
  }

  Future<void> _onAddCustom() async {
    final parsed = double.tryParse(_customController.text.trim()) ?? -1;
    final ok = await ref
        .read(waterControllerProvider.notifier)
        .addCustomAmount(parsed);
    if (ok && mounted) {
      _customController.clear();
    }
  }

  Future<void> _onEditGoal(int currentGoalMl) async {
    final newGoal = await showDialog<int>(
      context: context,
      builder: (_) => _EditWaterGoalDialog(initialGoalMl: currentGoalMl),
    );
    if (newGoal != null && mounted) {
      ref.read(waterControllerProvider.notifier).setGoalMl(newGoal);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final state = ref.watch(waterControllerProvider);
    final controller = ref.read(waterControllerProvider.notifier);
    final unit = state.selectedUnit;

    return AppScaffold(
      autoSyncBanner: true,
      appBar: AppTopBar(
        title: strings.waterIntake,
        actions: [
          IconButton(
            key: const Key('water_sync_now_button'),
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
            _buildDailyCard(strings, state),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                ChoiceChip(
                  key: const Key('water_unit_ml'),
                  label: Text(HealthUnit.milliliters.symbol),
                  selected: unit == HealthUnit.milliliters,
                  onSelected: (_) => controller.setUnit(HealthUnit.milliliters),
                ),
                const SizedBox(width: AppSpacing.sm),
                ChoiceChip(
                  key: const Key('water_unit_l'),
                  label: Text(HealthUnit.liters.symbol),
                  selected: unit == HealthUnit.liters,
                  onSelected: (_) => controller.setUnit(HealthUnit.liters),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Text('Quick Add', style: AppTypography.titleMedium),
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                ActionChip(
                  key: const Key('water_quick_250'),
                  label: Text('+${strings.waterMilliliters(250)}'),
                  onPressed: () => controller.quickAddMl(250),
                ),
                ActionChip(
                  key: const Key('water_quick_500'),
                  label: Text('+${strings.waterMilliliters(500)}'),
                  onPressed: () => controller.quickAddMl(500),
                ),
                ActionChip(
                  key: const Key('water_quick_750'),
                  label: Text('+${strings.waterMilliliters(750)}'),
                  onPressed: () => controller.quickAddMl(750),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              key: const Key('water_custom_input'),
              label: 'Custom amount (${unit.symbol})',
              hint: unit == HealthUnit.milliliters ? '350' : '0.5',
              controller: _customController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              onChanged: (_) => controller.clearError(),
            ),
            if (state.error != null) ...[
              const SizedBox(height: AppSpacing.md),
              AppErrorPanel(
                key: const Key('water_error_panel'),
                message: state.error!.message,
                errorCode: state.error!.code,
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            PrimaryButton(
              key: const Key('water_submit_button'),
              label: 'Add Water',
              isLoading: state.isLoading,
              onPressed: _onAddCustom,
            ),
            const SizedBox(height: AppSpacing.xl),
            Text('History', style: AppTypography.titleMedium),
            const SizedBox(height: AppSpacing.sm),
            if (state.entries.isEmpty)
              const BentoCard(
                key: Key('water_empty_history'),
                child: Padding(
                  padding: EdgeInsets.all(AppSpacing.md),
                  child: Text('No water intake logged yet.'),
                ),
              )
            else
              ...state.entries.map(
                (entry) => _buildHistoryTile(strings, entry, unit),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildDailyCard(AppStrings strings, WaterState state) {
    final totalText = _formatVolume(
      strings,
      state.todayTotalMl,
      state.selectedUnit,
    );
    final goalText = _formatVolume(strings, state.goalMl, state.selectedUnit);
    final glasses = (state.todayTotalMl / 250).round();

    return BentoCard(
      key: const Key('water_daily_card'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text("Today's Total", style: AppTypography.titleMedium),
              IconButton(
                key: const Key('water_edit_goal_button'),
                tooltip: 'Edit Goal',
                icon: const Icon(Icons.flag_outlined, size: 20),
                onPressed: () => _onEditGoal(state.goalMl),
              ),
            ],
          ),
          Text(
            '$totalText / $goalText',
            key: const Key('water_daily_total'),
            style: AppTypography.displayMedium.copyWith(
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            strings.waterGlasses(glasses),
            key: const Key('water_glasses_text'),
            style: AppTypography.labelSmall.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          LinearProgressIndicator(
            key: const Key('water_goal_progress'),
            value: state.progressRatio,
            backgroundColor: AppColors.surfaceElevated,
            color: AppColors.primary,
            minHeight: 6,
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryTile(
    AppStrings strings,
    WaterEntry entry,
    HealthUnit unit,
  ) {
    final localDt = entry.recordedAt.toLocalWallClock();
    final dateStr = localDt.toIso8601String().substring(0, 10);
    final hh = localDt.hour.toString().padLeft(2, '0');
    final mm = localDt.minute.toString().padLeft(2, '0');

    return Padding(
      key: Key('water_entry_${entry.id}'),
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: BentoCard(
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _formatVolume(strings, entry.amountMl, unit),
                    style: AppTypography.titleMedium,
                  ),
                  Text(
                    '$dateStr $hh:$mm',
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
              key: Key('water_delete_${entry.id}'),
              tooltip: 'Delete',
              icon: const Icon(Icons.delete_outline),
              onPressed: () => ref
                  .read(waterControllerProvider.notifier)
                  .deleteEntry(entry.id),
            ),
          ],
        ),
      ),
    );
  }
}

class _EditWaterGoalDialog extends StatefulWidget {
  final int initialGoalMl;

  const _EditWaterGoalDialog({required this.initialGoalMl});

  @override
  State<_EditWaterGoalDialog> createState() => _EditWaterGoalDialogState();
}

class _EditWaterGoalDialogState extends State<_EditWaterGoalDialog> {
  late final TextEditingController _goalController = TextEditingController(
    text: widget.initialGoalMl.toString(),
  );

  @override
  void dispose() {
    _goalController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Daily Water Goal (mL)'),
      content: AppTextField(
        key: const Key('water_goal_dialog_input'),
        label: 'Goal (mL)',
        controller: _goalController,
        keyboardType: TextInputType.number,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        TextButton(
          key: const Key('water_goal_dialog_save'),
          onPressed: () {
            final parsed = int.tryParse(_goalController.text.trim());
            Navigator.of(context).pop(parsed);
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}

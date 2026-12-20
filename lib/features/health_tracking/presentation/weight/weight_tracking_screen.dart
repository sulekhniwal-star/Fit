import 'package:fitkarma/core/localization/app_strings.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_unit.dart';
import 'package:fitkarma/features/health_tracking/domain/weight/weight_entry.dart';
import 'package:fitkarma/features/health_tracking/presentation/weight/weight_controller.dart';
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

/// End-to-end local-first weight logging, trend, edit/delete, and sync screen.
class WeightTrackingScreen extends ConsumerStatefulWidget {
  const WeightTrackingScreen({super.key});

  @override
  ConsumerState<WeightTrackingScreen> createState() =>
      _WeightTrackingScreenState();
}

class _WeightTrackingScreenState extends ConsumerState<WeightTrackingScreen> {
  final TextEditingController _valueController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();

  @override
  void dispose() {
    _valueController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _onLogWeight() async {
    final parsed = double.tryParse(_valueController.text.trim()) ?? -1;
    final ok = await ref
        .read(weightControllerProvider.notifier)
        .addEntry(value: parsed, note: _noteController.text);
    if (ok && mounted) {
      _valueController.clear();
      _noteController.clear();
    }
  }

  Future<void> _onEditEntry(WeightEntry entry, HealthUnit unit) async {
    final updatedVal = await showDialog<double>(
      context: context,
      builder: (_) => _EditWeightDialog(
        initialValue: entry.valueIn(unit).toStringAsFixed(1),
        unitSymbol: unit.symbol,
      ),
    );
    if (updatedVal != null && mounted) {
      await ref
          .read(weightControllerProvider.notifier)
          .editEntry(id: entry.id, value: updatedVal, unit: unit);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final state = ref.watch(weightControllerProvider);
    final controller = ref.read(weightControllerProvider.notifier);
    final unit = state.selectedUnit;

    return AppScaffold(
      autoSyncBanner: true,
      appBar: AppTopBar(
        title: strings.weight,
        actions: [
          IconButton(
            key: const Key('weight_sync_now_button'),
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
            _buildTrendCard(state.trend, unit),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                ChoiceChip(
                  key: const Key('weight_unit_kg'),
                  label: const Text('kg'),
                  selected: unit == HealthUnit.kilograms,
                  onSelected: (_) => controller.setUnit(HealthUnit.kilograms),
                ),
                const SizedBox(width: AppSpacing.sm),
                ChoiceChip(
                  key: const Key('weight_unit_lb'),
                  label: const Text('lb'),
                  selected: unit == HealthUnit.pounds,
                  onSelected: (_) => controller.setUnit(HealthUnit.pounds),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              key: const Key('weight_value_input'),
              label: '${strings.weight} (${unit.symbol})',
              hint: unit == HealthUnit.kilograms ? '68.5' : '151.0',
              controller: _valueController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              onChanged: (_) => controller.clearError(),
            ),
            const SizedBox(height: AppSpacing.sm),
            AppTextField(
              key: const Key('weight_note_input'),
              label: 'Note (optional)',
              hint: 'Morning fasted',
              controller: _noteController,
            ),
            if (state.error != null) ...[
              const SizedBox(height: AppSpacing.md),
              AppErrorPanel(
                key: const Key('weight_error_panel'),
                message: state.error!.message,
                errorCode: state.error!.code,
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            PrimaryButton(
              key: const Key('weight_submit_button'),
              label: 'Log Weight',
              isLoading: state.isSaving,
              onPressed: _onLogWeight,
            ),
            const SizedBox(height: AppSpacing.xl),
            Text('History', style: AppTypography.titleLarge),
            const SizedBox(height: AppSpacing.sm),
            if (state.entries.isEmpty)
              BentoCard(
                key: const Key('weight_empty_history'),
                child: Text(
                  'No weight entries yet. Log your first measurement above.',
                  style: AppTypography.bodyMedium,
                ),
              )
            else
              ...state.entries.map(
                (entry) => Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: BentoCard(
                    key: Key('weight_entry_${entry.id}'),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${entry.valueIn(unit).toStringAsFixed(1)} ${unit.symbol}',
                                style: AppTypography.titleMedium,
                              ),
                              const SizedBox(height: AppSpacing.xxs),
                              Text(
                                entry.recordedAt
                                    .toLocalWallClock()
                                    .toIso8601String()
                                    .substring(0, 16)
                                    .replaceFirst('T', ' '),
                                style: AppTypography.labelSmall,
                              ),
                              if (entry.note != null) ...[
                                const SizedBox(height: AppSpacing.xxs),
                                Text(
                                  entry.note!,
                                  style: AppTypography.bodyMedium,
                                ),
                              ],
                            ],
                          ),
                        ),
                        EntitySyncBadge(
                          state: entry.isSynced
                              ? EntitySyncVisualState.synced
                              : EntitySyncVisualState.pending,
                        ),
                        IconButton(
                          key: Key('weight_edit_${entry.id}'),
                          tooltip: strings.edit,
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          onPressed: () => _onEditEntry(entry, unit),
                        ),
                        IconButton(
                          key: Key('weight_delete_${entry.id}'),
                          tooltip: strings.delete,
                          icon: const Icon(Icons.delete_outline, size: 18),
                          onPressed: () => controller.deleteEntry(entry.id),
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

  Widget _buildTrendCard(WeightTrendSummary trend, HealthUnit unit) {
    String fmt(double? kg) {
      if (kg == null) return '--';
      final converted = HealthQuantity(
        value: kg,
        unit: HealthUnit.kilograms,
      ).convertTo(unit).value;
      return '${converted.toStringAsFixed(1)} ${unit.symbol}';
    }

    String fmtDelta(double? deltaKg) {
      if (deltaKg == null) return '--';
      final converted = HealthQuantity(
        value: deltaKg,
        unit: HealthUnit.kilograms,
      ).convertTo(unit).value;
      final sign = converted > 0 ? '+' : '';
      return '$sign${converted.toStringAsFixed(1)} ${unit.symbol}';
    }

    return BentoCard(
      key: const Key('weight_trend_card'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Weight Trend', style: AppTypography.titleMedium),
          const SizedBox(height: AppSpacing.xs),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Latest', style: AppTypography.labelSmall),
                  Text(
                    fmt(trend.latestKg),
                    key: const Key('weight_trend_latest'),
                    style: AppTypography.displayMedium.copyWith(
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('Change', style: AppTypography.labelSmall),
                  Text(
                    fmtDelta(trend.deltaKg),
                    key: const Key('weight_trend_delta'),
                    style: AppTypography.titleLarge,
                  ),
                ],
              ),
            ],
          ),
          if (trend.entryCount > 0) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Avg ${fmt(trend.averageKg)} • Min ${fmt(trend.minKg)} • Max ${fmt(trend.maxKg)}',
              style: AppTypography.labelSmall,
            ),
          ],
        ],
      ),
    );
  }
}

class _EditWeightDialog extends StatefulWidget {
  const _EditWeightDialog({
    required this.initialValue,
    required this.unitSymbol,
  });

  final String initialValue;
  final String unitSymbol;

  @override
  State<_EditWeightDialog> createState() => _EditWeightDialogState();
}

class _EditWeightDialogState extends State<_EditWeightDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialValue);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.surface,
      title: Text('Edit Weight (${widget.unitSymbol})'),
      content: TextField(
        key: const Key('weight_edit_dialog_input'),
        controller: _controller,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(null),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          key: const Key('weight_edit_dialog_save'),
          onPressed: () {
            final v = double.tryParse(_controller.text.trim());
            Navigator.of(context).pop(v);
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}

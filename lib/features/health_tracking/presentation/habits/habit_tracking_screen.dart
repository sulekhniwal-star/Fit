import 'package:fitkarma/core/localization/app_strings.dart';
import 'package:fitkarma/features/health_tracking/domain/habits/habit_entity.dart';
import 'package:fitkarma/features/health_tracking/presentation/habits/habit_controller.dart';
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

/// Local-first habit tracking screen with non-spammy streaks & reminders (TASK 032A).
class HabitTrackingScreen extends ConsumerStatefulWidget {
  const HabitTrackingScreen({super.key});

  @override
  ConsumerState<HabitTrackingScreen> createState() =>
      _HabitTrackingScreenState();
}

class _HabitTrackingScreenState extends ConsumerState<HabitTrackingScreen> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _targetValueController = TextEditingController(
    text: '1',
  );
  final TextEditingController _targetUnitController = TextEditingController(
    text: 'session',
  );
  final TextEditingController _reminderController = TextEditingController();

  @override
  void dispose() {
    _titleController.dispose();
    _targetValueController.dispose();
    _targetUnitController.dispose();
    _reminderController.dispose();
    super.dispose();
  }

  Future<void> _onCreate() async {
    final targetVal = double.tryParse(_targetValueController.text.trim()) ?? 0;
    final ok = await ref
        .read(habitControllerProvider.notifier)
        .createHabit(
          title: _titleController.text,
          targetValue: targetVal,
          targetUnit: _targetUnitController.text,
          reminderRaw: _reminderController.text,
        );
    if (ok && mounted) {
      _titleController.clear();
      _reminderController.clear();
    }
  }

  Future<void> _onEdit(HabitEntity habit) async {
    final result = await showDialog<_HabitEditResult>(
      context: context,
      builder: (_) => _EditHabitDialog(habit: habit),
    );
    if (result != null && mounted) {
      await ref
          .read(habitControllerProvider.notifier)
          .editHabit(
            habit: habit,
            title: result.title,
            targetValue: result.targetValue,
            targetUnit: result.targetUnit,
            reminderRaw: result.reminderRaw,
          );
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final state = ref.watch(habitControllerProvider);
    final controller = ref.read(habitControllerProvider.notifier);

    return AppScaffold(
      autoSyncBanner: true,
      appBar: AppTopBar(
        title: 'Habits',
        actions: [
          IconButton(
            key: const Key('habit_sync_now_button'),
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
            AppTextField(
              key: const Key('habit_title_input'),
              label: 'Habit Title',
              hint: 'e.g. Morning Walk',
              controller: _titleController,
              onChanged: (_) => controller.clearError(),
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.xs,
              children: HabitFrequency.values
                  .map(
                    (f) => ChoiceChip(
                      key: Key('habit_freq_${f.name}'),
                      label: Text(f.label),
                      selected: state.selectedFrequency == f,
                      onSelected: (_) => controller.setFrequency(f),
                    ),
                  )
                  .toList(growable: false),
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: AppTextField(
                    key: const Key('habit_target_value_input'),
                    label: 'Target',
                    controller: _targetValueController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: AppTextField(
                    key: const Key('habit_target_unit_input'),
                    label: 'Unit',
                    controller: _targetUnitController,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            AppTextField(
              key: const Key('habit_reminder_input'),
              label: 'Optional Reminder (HH:MM)',
              hint: '08:30',
              controller: _reminderController,
              onChanged: (_) => controller.clearError(),
            ),
            if (state.error != null) ...[
              const SizedBox(height: AppSpacing.md),
              AppErrorPanel(
                key: const Key('habit_error_panel'),
                message: state.error!.message,
                errorCode: state.error!.code,
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            PrimaryButton(
              key: const Key('habit_submit_button'),
              label: 'Create Habit',
              isLoading: state.isLoading,
              onPressed: _onCreate,
            ),
            const SizedBox(height: AppSpacing.xl),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Your Habits', style: AppTypography.titleMedium),
                TextButton(
                  key: const Key('habit_show_archived_toggle'),
                  onPressed: controller.toggleShowArchived,
                  child: Text(
                    state.showArchived ? 'Hide Archived' : 'Show Archived',
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            if (state.habits.isEmpty)
              const BentoCard(
                key: Key('habit_empty_history'),
                child: Padding(
                  padding: EdgeInsets.all(AppSpacing.md),
                  child: Text('No habits created yet.'),
                ),
              )
            else
              ...state.habits.map(_buildHabitCard),
          ],
        ),
      ),
    );
  }

  Widget _buildHabitCard(HabitEntity habit) {
    final streak = habit.computeStreaks();
    final streakLabel = streak.currentStreak == 1
        ? '1 day streak'
        : '${streak.currentStreak} days streak';

    return Padding(
      key: Key('habit_card_${habit.id}'),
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
                      Text(habit.title, style: AppTypography.titleMedium),
                      Text(
                        '${habit.frequency.label} • ${habit.targetValue.toStringAsFixed(0)} ${habit.targetUnit}'
                        '${habit.hasReminder ? ' • Reminder ${habit.reminderHm}' : ''}'
                        '${!habit.isActive ? ' • Archived' : ''}',
                        style: AppTypography.labelSmall.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                EntitySyncBadge(
                  state: habit.isSynced
                      ? EntitySyncVisualState.synced
                      : EntitySyncVisualState.pending,
                ),
                IconButton(
                  key: Key('habit_edit_${habit.id}'),
                  tooltip: 'Edit',
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () => _onEdit(habit),
                ),
                IconButton(
                  key: Key('habit_archive_${habit.id}'),
                  tooltip: habit.isActive ? 'Archive' : 'Restore',
                  icon: Icon(
                    habit.isActive
                        ? Icons.archive_outlined
                        : Icons.unarchive_outlined,
                  ),
                  onPressed: () => ref
                      .read(habitControllerProvider.notifier)
                      .setArchived(habit.id, archived: habit.isActive),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '$streakLabel • ${streak.totalCheckIns} check-ins',
                  key: Key('habit_streak_${habit.id}'),
                  style: AppTypography.labelSmall,
                ),
                if (habit.isActive)
                  ActionChip(
                    key: Key('habit_checkin_${habit.id}'),
                    label: Text(
                      streak.isCompletedToday ? 'Checked In' : 'Check In',
                    ),
                    onPressed: () => ref
                        .read(habitControllerProvider.notifier)
                        .checkIn(habit.id),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _HabitEditResult {
  final String title;
  final double targetValue;
  final String targetUnit;
  final String reminderRaw;

  const _HabitEditResult({
    required this.title,
    required this.targetValue,
    required this.targetUnit,
    required this.reminderRaw,
  });
}

class _EditHabitDialog extends StatefulWidget {
  final HabitEntity habit;

  const _EditHabitDialog({required this.habit});

  @override
  State<_EditHabitDialog> createState() => _EditHabitDialogState();
}

class _EditHabitDialogState extends State<_EditHabitDialog> {
  late final TextEditingController _titleController = TextEditingController(
    text: widget.habit.title,
  );
  late final TextEditingController _targetController = TextEditingController(
    text: widget.habit.targetValue.toStringAsFixed(0),
  );
  late final TextEditingController _unitController = TextEditingController(
    text: widget.habit.targetUnit,
  );
  late final TextEditingController _reminderController = TextEditingController(
    text: widget.habit.reminderHm ?? '',
  );

  @override
  void dispose() {
    _titleController.dispose();
    _targetController.dispose();
    _unitController.dispose();
    _reminderController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit Habit'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppTextField(
            key: const Key('habit_edit_title_input'),
            label: 'Title',
            controller: _titleController,
          ),
          const SizedBox(height: AppSpacing.sm),
          AppTextField(
            key: const Key('habit_edit_target_input'),
            label: 'Target',
            controller: _targetController,
            keyboardType: TextInputType.number,
          ),
          const SizedBox(height: AppSpacing.sm),
          AppTextField(
            key: const Key('habit_edit_reminder_input'),
            label: 'Reminder (HH:MM)',
            controller: _reminderController,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        TextButton(
          key: const Key('habit_edit_save'),
          onPressed: () {
            Navigator.of(context).pop(
              _HabitEditResult(
                title: _titleController.text,
                targetValue:
                    double.tryParse(_targetController.text.trim()) ?? 1.0,
                targetUnit: _unitController.text,
                reminderRaw: _reminderController.text,
              ),
            );
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}

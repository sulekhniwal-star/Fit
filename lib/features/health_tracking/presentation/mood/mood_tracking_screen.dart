import 'package:fitkarma/core/localization/app_strings.dart';
import 'package:fitkarma/features/health_tracking/domain/mood/mood_entry.dart';
import 'package:fitkarma/features/health_tracking/presentation/mood/mood_controller.dart';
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

/// Local-first mood logging screen with sensitive note masking (TASK 029).
class MoodTrackingScreen extends ConsumerStatefulWidget {
  const MoodTrackingScreen({super.key});

  @override
  ConsumerState<MoodTrackingScreen> createState() => _MoodTrackingScreenState();
}

class _MoodTrackingScreenState extends ConsumerState<MoodTrackingScreen> {
  final TextEditingController _noteController = TextEditingController();

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _onSubmit() async {
    final ok = await ref
        .read(moodControllerProvider.notifier)
        .submitMood(note: _noteController.text);
    if (ok && mounted) {
      _noteController.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final state = ref.watch(moodControllerProvider);
    final controller = ref.read(moodControllerProvider.notifier);

    return AppScaffold(
      autoSyncBanner: true,
      appBar: AppTopBar(
        title: 'Mood',
        actions: [
          IconButton(
            key: const Key('mood_sync_now_button'),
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
            Text('How are you feeling?', style: AppTypography.titleMedium),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: MoodLevel.values
                  .map(
                    (level) => ChoiceChip(
                      key: Key('mood_level_${level.name}'),
                      label: Text(level.label),
                      selected: state.selectedMood == level,
                      onSelected: (_) => controller.selectMood(level),
                    ),
                  )
                  .toList(growable: false),
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              key: const Key('mood_note_input'),
              label: 'Private note (optional)',
              hint: 'Stored encrypted locally and excluded from logs',
              controller: _noteController,
              onChanged: (_) => controller.clearError(),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Sensitive: notes are encrypted locally and hidden in history by default.',
              style: AppTypography.labelSmall.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            if (state.error != null) ...[
              const SizedBox(height: AppSpacing.md),
              AppErrorPanel(
                key: const Key('mood_error_panel'),
                message: state.error!.message,
                errorCode: state.error!.code,
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            PrimaryButton(
              key: const Key('mood_submit_button'),
              label: 'Log Mood',
              isLoading: state.isLoading,
              onPressed: _onSubmit,
            ),
            const SizedBox(height: AppSpacing.xl),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Mood History', style: AppTypography.titleMedium),
                TextButton.icon(
                  key: const Key('mood_toggle_note_privacy'),
                  onPressed: controller.toggleNotePrivacy,
                  icon: Icon(
                    state.hideNotesInHistory
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    size: 18,
                  ),
                  label: Text(
                    state.hideNotesInHistory ? 'Show notes' : 'Hide notes',
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            if (state.entries.isEmpty)
              const BentoCard(
                key: Key('mood_empty_history'),
                child: Padding(
                  padding: EdgeInsets.all(AppSpacing.md),
                  child: Text('No mood entries logged yet.'),
                ),
              )
            else
              ...state.entries.map(
                (entry) => _buildHistoryTile(
                  entry,
                  hideNotes: state.hideNotesInHistory,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildHistoryTile(MoodEntry entry, {required bool hideNotes}) {
    final localDt = entry.recordedAt.toLocalWallClock();
    final dateStr = localDt.toIso8601String().substring(0, 10);
    final hh = localDt.hour.toString().padLeft(2, '0');
    final mm = localDt.minute.toString().padLeft(2, '0');

    return Padding(
      key: Key('mood_entry_${entry.id}'),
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
                        Text(entry.mood.label, style: AppTypography.titleMedium),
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
                    key: Key('mood_delete_${entry.id}'),
                    tooltip: 'Delete',
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => ref
                        .read(moodControllerProvider.notifier)
                        .deleteEntry(entry.id),
                  ),
                ],
              ),
              if (entry.hasNote) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  hideNotes ? '•••••• (private note)' : entry.note!,
                  key: Key('mood_note_text_${entry.id}'),
                  style: AppTypography.labelSmall,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

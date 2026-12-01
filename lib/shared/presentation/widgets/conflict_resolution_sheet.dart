import 'package:fitkarma/core/errors/failure.dart';
import 'package:fitkarma/core/localization/app_strings.dart';
import 'package:fitkarma/core/sync/repository/conflict_resolution_service.dart';
import 'package:fitkarma/shared/presentation/theme/app_colors.dart';
import 'package:fitkarma/shared/presentation/theme/app_spacing.dart';
import 'package:fitkarma/shared/presentation/theme/app_typography.dart';
import 'package:fitkarma/shared/presentation/widgets/bento_card.dart';
import 'package:fitkarma/shared/presentation/widgets/primary_button.dart';
import 'package:material_ui/material_ui.dart';

/// User-facing, non-blaming FK-3003 conflict resolution sheet (ADR-033).
class ConflictResolutionSheet extends StatelessWidget {
  const ConflictResolutionSheet({
    super.key,
    required this.localFields,
    required this.remoteFields,
    this.canMerge = true,
    required this.onResolve,
  });

  final Map<String, dynamic> localFields;
  final Map<String, dynamic> remoteFields;
  final bool canMerge;
  final ValueChanged<ConflictUserChoice> onResolve;

  static Future<ConflictUserChoice?> show(
    BuildContext context, {
    required Map<String, dynamic> localFields,
    required Map<String, dynamic> remoteFields,
    bool canMerge = true,
  }) {
    return showModalBottomSheet<ConflictUserChoice>(
      context: context,
      backgroundColor: AppColors.surface,
      isScrollControlled: true,
      builder: (ctx) => ConflictResolutionSheet(
        localFields: localFields,
        remoteFields: remoteFields,
        canMerge: canMerge,
        onResolve: (choice) => Navigator.of(ctx).pop(choice),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.warning_amber_rounded,
                  color: AppColors.error,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    strings.conflictTitle,
                    style: AppTypography.titleLarge,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xs,
                    vertical: AppSpacing.xxs,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.error.withAlpha(35),
                    borderRadius: AppRadius.radiusXs,
                  ),
                  child: Text(
                    FailureCodes.conflictReconciliation,
                    style: AppTypography.labelSmall.copyWith(
                      color: AppColors.error,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              strings.conflictExplanation,
              style: AppTypography.bodyMedium,
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _VersionCard(
                    key: const Key('conflict_local_card'),
                    title: strings.conflictLocalLabel,
                    fields: localFields,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: _VersionCard(
                    key: const Key('conflict_server_card'),
                    title: strings.conflictServerLabel,
                    fields: remoteFields,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            PrimaryButton(
              key: const Key('conflict_keep_mine_button'),
              label: strings.conflictKeepMine,
              onPressed: () => onResolve(ConflictUserChoice.keepMine),
            ),
            const SizedBox(height: AppSpacing.sm),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                key: const Key('conflict_keep_server_button'),
                onPressed: () => onResolve(ConflictUserChoice.keepServer),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(
                    AppSpacing.minTouchTarget,
                    AppSpacing.minTouchTarget,
                  ),
                ),
                child: Text(strings.conflictKeepServer),
              ),
            ),
            if (canMerge) ...[
              const SizedBox(height: AppSpacing.sm),
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  key: const Key('conflict_merge_button'),
                  onPressed: () => onResolve(ConflictUserChoice.merge),
                  style: TextButton.styleFrom(
                    minimumSize: const Size(
                      AppSpacing.minTouchTarget,
                      AppSpacing.minTouchTarget,
                    ),
                  ),
                  child: Text(strings.conflictMerge),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _VersionCard extends StatelessWidget {
  const _VersionCard({
    super.key,
    required this.title,
    required this.fields,
  });

  final String title;
  final Map<String, dynamic> fields;

  @override
  Widget build(BuildContext context) {
    return BentoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppTypography.titleMedium),
          const SizedBox(height: AppSpacing.xs),
          ...fields.entries.map(
            (e) => Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xxs),
              child: Text(
                '${e.key}: ${e.value}',
                style: AppTypography.bodyMedium,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

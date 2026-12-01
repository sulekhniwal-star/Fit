import 'package:fitkarma/core/localization/app_strings.dart';
import 'package:fitkarma/shared/presentation/theme/app_colors.dart';
import 'package:fitkarma/shared/presentation/theme/app_spacing.dart';
import 'package:fitkarma/shared/presentation/theme/app_typography.dart';
import 'package:material_ui/material_ui.dart';

enum EntitySyncVisualState { pending, synced, conflict }

/// Compact visible badge surfacing per-entity pending / synced / conflict states (ADR-033).
class EntitySyncBadge extends StatelessWidget {
  const EntitySyncBadge({
    super.key,
    required this.state,
    this.onTap,
  });

  final EntitySyncVisualState state;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);

    final (IconData icon, Color color, String label) = switch (state) {
      EntitySyncVisualState.pending => (
        Icons.cloud_queue_rounded,
        AppColors.saffron,
        strings.syncStatusPending,
      ),
      EntitySyncVisualState.synced => (
        Icons.cloud_done_rounded,
        AppColors.primary,
        strings.syncStatusSynced,
      ),
      EntitySyncVisualState.conflict => (
        Icons.warning_amber_rounded,
        AppColors.error,
        strings.syncStatusConflict,
      ),
    };

    final badge = Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xxs,
      ),
      decoration: BoxDecoration(
        color: color.withAlpha(28),
        borderRadius: AppRadius.radiusFull,
        border: Border.all(color: color.withAlpha(90), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: AppSpacing.xs),
          Text(
            label,
            style: AppTypography.labelSmall.copyWith(
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );

    if (onTap == null) return badge;
    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.radiusFull,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minHeight: AppSpacing.minTouchTarget,
          minWidth: AppSpacing.minTouchTarget,
        ),
        child: Center(child: badge),
      ),
    );
  }
}

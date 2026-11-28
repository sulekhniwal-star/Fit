import 'package:fitkarma/core/localization/app_strings.dart';
import 'package:fitkarma/shared/presentation/theme/app_colors.dart';
import 'package:fitkarma/shared/presentation/theme/app_spacing.dart';
import 'package:fitkarma/shared/presentation/theme/app_typography.dart';
import 'package:material_ui/material_ui.dart';

/// Full-width banner notifying user of offline state or pending sync operations.
class AppOfflineBanner extends StatelessWidget {
  const AppOfflineBanner({
    super.key,
    this.isOffline = true,
    this.pendingSyncCount,
    this.onRetry,
    this.customMessage,
  });

  final bool isOffline;
  final int? pendingSyncCount;
  final VoidCallback? onRetry;
  final String? customMessage;

  @override
  Widget build(BuildContext context) {
    if (!isOffline && (pendingSyncCount == null || pendingSyncCount == 0)) {
      return const SizedBox.shrink();
    }

    final strings = AppStrings.of(context);
    final String message;
    if (customMessage != null) {
      message = customMessage!;
    } else if (isOffline) {
      message = pendingSyncCount != null && pendingSyncCount! > 0
          ? '${strings.offlineMode} Ã¢â‚¬Â¢ ${strings.syncPending} ($pendingSyncCount)'
          : strings.offlineMode;
    } else {
      message = '${strings.syncPending} ($pendingSyncCount)';
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      color: AppColors.saffron.withAlpha(40),
      child: SafeArea(
        bottom: false,
        top: false,
        child: Row(
          children: [
            const Icon(
              Icons.cloud_off_rounded,
              size: 16,
              color: AppColors.saffron,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                message,
                style: AppTypography.labelSmall.copyWith(
                  color: AppColors.saffron,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (onRetry != null) ...[
              TextButton(
                onPressed: onRetry,
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.xxs,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(
                  strings.retry,
                  style: AppTypography.labelSmall.copyWith(
                    color: AppColors.saffron,
                    fontWeight: FontWeight.bold,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Compact pill/badge indicating offline status.
class AppOfflineBadge extends StatelessWidget {
  const AppOfflineBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);

    return Semantics(
      container: true,
      label: strings.offlineMode,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xxs,
        ),
        decoration: BoxDecoration(
          color: AppColors.saffron.withAlpha(30),
          borderRadius: AppRadius.radiusFull,
          border: Border.all(
            color: AppColors.saffron.withAlpha(80),
            width: 1.0,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 6,
              height: 6,
              decoration: const BoxDecoration(
                color: AppColors.saffron,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Text(
              strings.offlineMode,
              style: AppTypography.labelSmall.copyWith(
                color: AppColors.saffron,
                fontWeight: FontWeight.w600,
                fontSize: 10,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:fitkarma/shared/presentation/accessibility/accessible_semantics.dart';
import 'package:fitkarma/shared/presentation/theme/app_colors.dart';
import 'package:fitkarma/shared/presentation/theme/app_spacing.dart';
import 'package:fitkarma/shared/presentation/theme/app_typography.dart';
import 'package:fitkarma/shared/presentation/widgets/app_progress_indicator.dart';
import 'package:fitkarma/shared/presentation/widgets/bento_card.dart';
import 'package:material_ui/material_ui.dart';

/// Reusable Metric Card displaying vitals, caloric targets, or biomarker measurements.
class AppMetricCard extends StatelessWidget {
  const AppMetricCard({
    super.key,
    required this.title,
    required this.value,
    this.unit,
    this.target,
    this.icon,
    this.iconColor = AppColors.primary,
    this.progress,
    this.deltaText,
    this.isDeltaPositive,
    this.statusBadge,
    this.onTap,
  });

  final String title;
  final String value;
  final String? unit;
  final String? target;
  final IconData? icon;
  final Color iconColor;
  final double? progress;
  final String? deltaText;
  final bool? isDeltaPositive;
  final Widget? statusBadge;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final statusString = statusBadge != null ? 'Active' : null;

    return AccessibleSemantics.biomarker(
      metricName: title,
      value: value,
      unit: unit,
      status: statusString,
      child: BentoCard(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (icon != null) ...[
                      Container(
                        padding: const EdgeInsets.all(AppSpacing.xs),
                        decoration: BoxDecoration(
                          color: iconColor.withAlpha(25),
                          borderRadius: AppRadius.radiusSm,
                        ),
                        child: Icon(icon, size: 18, color: iconColor),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                    ],
                    Text(
                      title,
                      style: AppTypography.titleMedium.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
                ?statusBadge,
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  value,
                  style: AppTypography.displayLarge.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (unit != null) ...[
                  const SizedBox(width: AppSpacing.xs),
                  Text(
                    unit!,
                    style: AppTypography.bodyMedium.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
                if (target != null) ...[
                  const Spacer(),
                  Text(
                    target!,
                    style: AppTypography.labelSmall.copyWith(
                      color: AppColors.textTertiary,
                    ),
                  ),
                ],
              ],
            ),
            if (progress != null) ...[
              const SizedBox(height: AppSpacing.sm),
              AppLinearProgressIndicator(
                value: progress!.clamp(0.0, 1.0),
                color: iconColor,
              ),
            ],
            if (deltaText != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    isDeltaPositive == true
                        ? Icons.arrow_upward_rounded
                        : Icons.arrow_downward_rounded,
                    size: 14,
                    color: isDeltaPositive == true
                        ? AppColors.primary
                        : AppColors.saffron,
                  ),
                  const SizedBox(width: AppSpacing.xxs),
                  Text(
                    deltaText!,
                    style: AppTypography.labelSmall.copyWith(
                      color: isDeltaPositive == true
                          ? AppColors.primary
                          : AppColors.saffron,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

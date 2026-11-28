import 'package:fitkarma/core/localization/app_strings.dart';
import 'package:fitkarma/shared/presentation/accessibility/accessible_touch_target.dart';
import 'package:fitkarma/shared/presentation/theme/app_colors.dart';
import 'package:fitkarma/shared/presentation/theme/app_spacing.dart';
import 'package:fitkarma/shared/presentation/theme/app_typography.dart';
import 'package:material_ui/material_ui.dart';

/// Navigation item data contract for bottom navigation shell.
class AppNavItem {
  const AppNavItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
    required this.route,
  });

  final String label;
  final IconData icon;
  final IconData activeIcon;
  final String route;
}

/// Accessible, glassmorphic bottom navigation bar shell for FitKarma.
class AppBottomNavShell extends StatelessWidget {
  const AppBottomNavShell({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.items,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;
  final List<AppNavItem>? items;

  /// Default 5-slot navigation items localized with [AppStrings].
  static List<AppNavItem> defaultItems(BuildContext context) {
    final strings = AppStrings.of(context);
    return [
      AppNavItem(
        label: strings.dashboard,
        icon: Icons.dashboard_outlined,
        activeIcon: Icons.dashboard_rounded,
        route: '/dashboard',
      ),
      AppNavItem(
        label: strings.nutrition,
        icon: Icons.restaurant_outlined,
        activeIcon: Icons.restaurant_rounded,
        route: '/nutrition',
      ),
      AppNavItem(
        label: strings.healthTracking,
        icon: Icons.favorite_outline_rounded,
        activeIcon: Icons.favorite_rounded,
        route: '/workouts',
      ),
      AppNavItem(
        label: strings.family,
        icon: Icons.people_outline_rounded,
        activeIcon: Icons.people_rounded,
        route: '/family',
      ),
      AppNavItem(
        label: strings.profile,
        icon: Icons.person_outline_rounded,
        activeIcon: Icons.person_rounded,
        route: '/profile',
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final navItems = items ?? defaultItems(context);

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface.withAlpha(240),
        border: Border(
          top: BorderSide(color: Colors.white.withAlpha(20), width: 1.0),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.xs,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List.generate(navItems.length, (index) {
              final item = navItems[index];
              final isSelected = index == currentIndex;

              return Expanded(
                child: AccessibleTouchTarget(
                  child: InkWell(
                    onTap: () => onTap(index),
                    borderRadius: AppRadius.radiusSm,
                    child: Semantics(
                      selected: isSelected,
                      button: true,
                      label: item.label,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: AppSpacing.xs,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              isSelected ? item.activeIcon : item.icon,
                              size: 22,
                              color: isSelected
                                  ? AppColors.primary
                                  : AppColors.textSecondary,
                            ),
                            const SizedBox(height: AppSpacing.xxs),
                            Text(
                              item.label,
                              style: AppTypography.labelSmall.copyWith(
                                color: isSelected
                                    ? AppColors.primary
                                    : AppColors.textSecondary,
                                fontWeight: isSelected
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                                fontSize: 10,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

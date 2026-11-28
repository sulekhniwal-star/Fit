import 'package:fitkarma/shared/presentation/accessibility/reduced_motion_helper.dart';
import 'package:fitkarma/shared/presentation/theme/app_colors.dart';
import 'package:fitkarma/shared/presentation/theme/app_spacing.dart';
import 'package:material_ui/material_ui.dart';

/// Shimmer/pulse loading skeleton placeholder for content loading states.
class AppSkeleton extends StatefulWidget {
  const AppSkeleton({
    super.key,
    this.width,
    this.height = 16.0,
    this.borderRadius = AppRadius.radiusSm,
  });

  final double? width;
  final double height;
  final BorderRadius borderRadius;

  @override
  State<AppSkeleton> createState() => _AppSkeletonState();
}

class _AppSkeletonState extends State<AppSkeleton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _animation = Tween<double>(
      begin: 0.25,
      end: 0.65,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
    _controller.repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reducedMotion = ReducedMotionHelper.prefersReducedMotion(context);

    if (reducedMotion) {
      return Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          color: AppColors.surfaceElevated,
          borderRadius: widget.borderRadius,
        ),
      );
    }

    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            color: AppColors.surfaceElevated.withValues(
              alpha: _animation.value,
            ),
            borderRadius: widget.borderRadius,
          ),
        );
      },
    );
  }
}

/// Skeleton placeholder representing a Bento metric card.
class AppSkeletonCard extends StatelessWidget {
  const AppSkeletonCard({super.key, this.height = 120.0});

  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surfaceGlass,
        borderRadius: AppRadius.radiusMd,
        border: Border.all(color: Colors.white.withAlpha(15)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              AppSkeleton(
                width: 24,
                height: 24,
                borderRadius: AppRadius.radiusSm,
              ),
              SizedBox(width: AppSpacing.sm),
              AppSkeleton(width: 100, height: 16),
            ],
          ),
          const Spacer(),
          const AppSkeleton(width: 140, height: 28),
          const SizedBox(height: AppSpacing.sm),
          const AppSkeleton(width: double.infinity, height: 8),
        ],
      ),
    );
  }
}

/// Skeleton placeholder representing lines of text.
class AppSkeletonText extends StatelessWidget {
  const AppSkeletonText({super.key, this.lines = 2, this.lineHeight = 14.0});

  final int lines;
  final double lineHeight;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: List.generate(lines, (index) {
        final isLast = index == lines - 1;
        return Padding(
          padding: EdgeInsets.only(bottom: isLast ? 0.0 : AppSpacing.xs),
          child: AppSkeleton(
            width: isLast && lines > 1 ? 160.0 : double.infinity,
            height: lineHeight,
          ),
        );
      }),
    );
  }
}

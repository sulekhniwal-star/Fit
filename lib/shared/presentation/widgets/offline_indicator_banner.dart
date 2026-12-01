import 'package:fitkarma/core/localization/app_strings.dart';
import 'package:fitkarma/core/sync/sync_providers.dart';
import 'package:fitkarma/core/sync/sync_state.dart';
import 'package:fitkarma/shared/presentation/theme/app_colors.dart';
import 'package:fitkarma/shared/presentation/theme/app_spacing.dart';
import 'package:fitkarma/shared/presentation/theme/app_typography.dart';
import 'package:fitkarma/shared/presentation/widgets/sync_failure_details_sheet.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Unobtrusive global offline & sync status banner per ADR-032.
///
/// Quietly hides when online, idle/synced, and zero pending outbox items.
class OfflineIndicatorBanner extends StatelessWidget {
  const OfflineIndicatorBanner({
    super.key,
    required this.isOffline,
    required this.pendingCount,
    required this.syncState,
    this.onRetry,
  });

  final bool isOffline;
  final int pendingCount;
  final SyncState syncState;
  final VoidCallback? onRetry;

  /// Reactive Riverpod-connected variant wired to [syncCoordinatorProvider].
  static Widget connected({Key? key}) => _ConnectedOfflineBanner(key: key);

  bool get shouldHide =>
      !isOffline &&
      pendingCount == 0 &&
      (syncState.status == SyncStatus.idle ||
          syncState.status == SyncStatus.synced);

  @override
  Widget build(BuildContext context) {
    if (shouldHide) {
      return const SizedBox.shrink();
    }

    final strings = AppStrings.of(context);
    final bool isError =
        syncState.status == SyncStatus.error ||
        syncState.status == SyncStatus.conflict;
    final bool isSyncing = syncState.status == SyncStatus.syncing;

    final Color accent = isError && !isOffline
        ? AppColors.error
        : isSyncing
        ? AppColors.primary
        : AppColors.saffron;

    final IconData icon = isOffline
        ? Icons.cloud_off_rounded
        : isError
        ? Icons.sync_problem_rounded
        : Icons.sync_rounded;

    final String label = _buildMessage(strings);

    return Material(
      color: AppColors.surface,
      child: InkWell(
        key: const Key('offline_banner_tap_target'),
        onTap: () => SyncFailureDetailsSheet.show(
          context,
          isOffline: isOffline,
          pendingCount: pendingCount,
          syncState: syncState,
          onRetry: onRetry,
        ),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xs,
          ),
          decoration: BoxDecoration(
            color: accent.withAlpha(28),
            border: Border(
              bottom: BorderSide(color: accent.withAlpha(90), width: 1),
            ),
          ),
          child: Row(
            children: [
              Icon(icon, size: 18, color: accent),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  label,
                  style: AppTypography.labelSmall.copyWith(
                    color: accent,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (onRetry != null)
                SizedBox(
                  height: AppSpacing.minTouchTarget,
                  width: AppSpacing.minTouchTarget,
                  child: IconButton(
                    key: const Key('offline_banner_retry_button'),
                    tooltip: strings.retry,
                    onPressed: isSyncing ? null : onRetry,
                    icon: isSyncing
                        ? SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: accent,
                            ),
                          )
                        : Icon(Icons.refresh_rounded, size: 18, color: accent),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  String _buildMessage(AppStrings strings) {
    if (isOffline) {
      return pendingCount > 0
          ? '${strings.offlineMode} • $pendingCount pending'
          : strings.offlineMode;
    }
    if (syncState.status == SyncStatus.syncing) {
      return pendingCount > 0 ? 'Syncing ($pendingCount)...' : 'Syncing...';
    }
    if (syncState.status == SyncStatus.conflict) {
      return 'Sync conflict • Tap for details';
    }
    if (syncState.status == SyncStatus.error) {
      return 'Sync paused • Tap for details';
    }
    return '$pendingCount ${strings.syncPending}';
  }
}

class _ConnectedOfflineBanner extends ConsumerWidget {
  const _ConnectedOfflineBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isOffline = ref.watch(isOfflineProvider);
    final pendingCount = ref.watch(pendingOutboxCountProvider);
    final syncState = ref.watch(syncCoordinatorProvider);

    return OfflineIndicatorBanner(
      isOffline: isOffline,
      pendingCount: pendingCount,
      syncState: syncState,
      onRetry: () => ref.read(syncCoordinatorProvider.notifier).syncNow(),
    );
  }
}

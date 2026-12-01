import 'package:fitkarma/core/errors/failure.dart';
import 'package:fitkarma/core/localization/app_strings.dart';
import 'package:fitkarma/core/sync/sync_state.dart';
import 'package:fitkarma/shared/presentation/theme/app_colors.dart';
import 'package:fitkarma/shared/presentation/theme/app_spacing.dart';
import 'package:fitkarma/shared/presentation/theme/app_typography.dart';
import 'package:fitkarma/shared/presentation/widgets/bento_card.dart';
import 'package:fitkarma/shared/presentation/widgets/primary_button.dart';
import 'package:material_ui/material_ui.dart';

/// Accessible bottom sheet explaining connectivity, outbox count, sync error
/// classification (FK-3001 / FK-3002 / FK-3003), and SQLCipher local encryption.
class SyncFailureDetailsSheet extends StatelessWidget {
  const SyncFailureDetailsSheet({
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

  static Future<void> show(
    BuildContext context, {
    required bool isOffline,
    required int pendingCount,
    required SyncState syncState,
    VoidCallback? onRetry,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      isScrollControlled: true,
      builder: (_) => SyncFailureDetailsSheet(
        isOffline: isOffline,
        pendingCount: pendingCount,
        syncState: syncState,
        onRetry: onRetry,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final classification = _classify(syncState, isOffline);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  isOffline
                      ? Icons.cloud_off_rounded
                      : Icons.sync_problem_rounded,
                  color: classification.accentColor,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    classification.title,
                    style: AppTypography.titleLarge,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            BentoCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Connectivity: ${isOffline ? "Offline" : "Online"}',
                    style: AppTypography.titleMedium,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Pending sync items: $pendingCount',
                    style: AppTypography.bodyMedium,
                  ),
                  if (syncState.errorCode != null) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Code: ${syncState.errorCode}',
                      style: AppTypography.labelSmall.copyWith(
                        color: classification.accentColor,
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    classification.explanation,
                    style: AppTypography.bodyMedium,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            BentoCard(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.lock_outline_rounded,
                    size: 18,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      'Your entries are safely stored on this device using SQLCipher '
                      'encrypted local persistence and will sync automatically when ready.',
                      style: AppTypography.bodyMedium,
                    ),
                  ),
                ],
              ),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: AppSpacing.lg),
              PrimaryButton(
                key: const Key('sync_sheet_retry_button'),
                label: strings.retry,
                isLoading: syncState.isSyncing,
                onPressed: syncState.isSyncing
                    ? null
                    : () {
                        Navigator.of(context).pop();
                        onRetry!();
                      },
              ),
            ],
          ],
        ),
      ),
    );
  }

  static ({String title, String explanation, Color accentColor}) _classify(
    SyncState state,
    bool isOffline,
  ) {
    final code = state.errorCode;
    if (isOffline || code == FailureCodes.offlineQueued) {
      return (
        title: 'Offline Mode Active',
        explanation:
            'Changes are queued locally (FK-3001) and will sync automatically once your connection returns.',
        accentColor: AppColors.saffron,
      );
    }
    if (state.status == SyncStatus.conflict ||
        code == FailureCodes.conflictReconciliation) {
      return (
        title: 'Sync Conflict Needs Review',
        explanation:
            state.errorMessage ??
            'A newer server update conflicts with a local edit (FK-3003). Local data is preserved.',
        accentColor: AppColors.error,
      );
    }
    if (code == FailureCodes.syncTransient) {
      return (
        title: 'Temporary Sync Issue',
        explanation:
            state.errorMessage ??
            'A temporary network or server error occurred (FK-3002). Retrying with backoff.',
        accentColor: AppColors.error,
      );
    }
    if (state.status == SyncStatus.error) {
      return (
        title: 'Sync Attention Needed',
        explanation:
            state.errorMessage ??
            'Some changes could not be synchronized yet.',
        accentColor: AppColors.error,
      );
    }
    return (
      title: 'Sync Status',
      explanation: 'All local changes are ready to synchronize.',
      accentColor: AppColors.primary,
    );
  }
}

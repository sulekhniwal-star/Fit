import 'package:fitkarma/shared/presentation/theme/app_colors.dart';
import 'package:fitkarma/shared/presentation/theme/app_spacing.dart';
import 'package:fitkarma/shared/presentation/theme/app_typography.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class DeleteAccountDialogResult {
  final bool confirmed;
  final String? reason;

  const DeleteAccountDialogResult({
    required this.confirmed,
    this.reason,
  });
}

/// Intentional DPDP account deletion confirmation dialog per ADR-026.
class DeleteAccountDialog extends ConsumerStatefulWidget {
  const DeleteAccountDialog({super.key});

  @override
  ConsumerState<DeleteAccountDialog> createState() =>
      _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends ConsumerState<DeleteAccountDialog> {
  bool _confirmDataLoss = false;
  final TextEditingController _reasonController = TextEditingController();

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.surface,
      title: Text(
        'Delete Account & Data',
        style: AppTypography.titleLarge.copyWith(color: AppColors.error),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Under DPDP guidelines, requesting deletion schedules cloud erasure '
              'with a 30-day statutory grace period during which you may cancel. '
              'Your local device cache will be wiped immediately.',
              style: AppTypography.bodyMedium,
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              key: const Key('delete_account_reason_input'),
              controller: _reasonController,
              decoration: const InputDecoration(
                labelText: 'Reason (optional)',
                hintText: 'Help us improve FitKarma',
              ),
              maxLines: 2,
            ),
            const SizedBox(height: AppSpacing.sm),
            CheckboxListTile(
              key: const Key('delete_account_confirm_checkbox'),
              contentPadding: EdgeInsets.zero,
              value: _confirmDataLoss,
              onChanged: (val) =>
                  setState(() => _confirmDataLoss = val ?? false),
              title: Text(
                'I understand local data will be wiped now and cloud data '
                'will be erased after 30 days.',
                style: AppTypography.bodyMedium,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          key: const Key('delete_account_cancel_button'),
          onPressed: () => Navigator.of(context).pop(null),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          key: const Key('delete_account_submit_button'),
          onPressed: _confirmDataLoss
              ? () => Navigator.of(context).pop(
                  DeleteAccountDialogResult(
                    confirmed: true,
                    reason: _reasonController.text.trim().isEmpty
                        ? null
                        : _reasonController.text.trim(),
                  ),
                )
              : null,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.error,
            foregroundColor: AppColors.background,
          ),
          child: const Text('Delete Account'),
        ),
      ],
    );
  }
}

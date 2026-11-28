import 'package:fitkarma/core/localization/app_strings.dart';
import 'package:fitkarma/core/routing/app_routes.dart';
import 'package:fitkarma/features/auth/presentation/phone_otp_controller.dart';
import 'package:fitkarma/shared/presentation/theme/app_colors.dart';
import 'package:fitkarma/shared/presentation/theme/app_spacing.dart';
import 'package:fitkarma/shared/presentation/theme/app_typography.dart';
import 'package:fitkarma/shared/presentation/widgets/app_error_panel.dart';
import 'package:fitkarma/shared/presentation/widgets/app_scaffold.dart';
import 'package:fitkarma/shared/presentation/widgets/app_text_field.dart';
import 'package:fitkarma/shared/presentation/widgets/app_top_bar.dart';
import 'package:fitkarma/shared/presentation/widgets/primary_button.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Phone number entry screen for Supabase Phone OTP authentication.
class PhoneEntryScreen extends ConsumerStatefulWidget {
  const PhoneEntryScreen({super.key});

  @override
  ConsumerState<PhoneEntryScreen> createState() => _PhoneEntryScreenState();
}

class _PhoneEntryScreenState extends ConsumerState<PhoneEntryScreen> {
  late final TextEditingController _phoneController;

  @override
  void initState() {
    super.initState();
    final initialPhone = ref.read(phoneOtpControllerProvider).phoneInput;
    _phoneController = TextEditingController(text: initialPhone);
  }

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _onContinue() async {
    final controller = ref.read(phoneOtpControllerProvider.notifier);
    final sent = await controller.submitPhone(_phoneController.text);
    if (sent && mounted) {
      context.go(AppRoutes.otp);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final authState = ref.watch(phoneOtpControllerProvider);
    final controller = ref.read(phoneOtpControllerProvider.notifier);

    return AppScaffold(
      appBar: AppTopBar(title: strings.login),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: AppSpacing.md),
            Text(
              strings.welcomeTitle,
              style: AppTypography.displayMedium.copyWith(
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              strings.welcomeSubtitle,
              style: AppTypography.bodyLarge.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            AppTextField(
              key: const Key('phone_entry_input'),
              label: strings.phoneNumber,
              hint: '+91 98765 43210',
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              onChanged: controller.updatePhoneInput,
              prefixIcon: const Icon(Icons.phone_android_rounded),
            ),
            if (authState.wasGoogleCancelled) ...[
              const SizedBox(height: AppSpacing.md),
              Text(
                strings.signInCancelled,
                key: const Key('google_cancelled_notice'),
                style: AppTypography.bodyMedium.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
            if (authState.error != null) ...[
              const SizedBox(height: AppSpacing.md),
              AppErrorPanel(
                key: const Key('phone_entry_error'),
                message: authState.error!.message,
                errorCode: authState.error!.code,
                onRetry: authState.error!.retryable ? _onContinue : null,
              ),
            ],
            const SizedBox(height: AppSpacing.xl),
            PrimaryButton(
              key: const Key('phone_entry_submit'),
              label: strings.continueText,
              isLoading: authState.isLoading,
              onPressed: authState.isGoogleLoading ? null : _onContinue,
            ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: [
                const Expanded(child: Divider()),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                  child: Text(
                    'OR',
                    style: AppTypography.labelSmall.copyWith(
                      color: AppColors.textTertiary,
                    ),
                  ),
                ),
                const Expanded(child: Divider()),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                key: const Key('google_sign_in_button'),
                onPressed: authState.isAnyLoading
                    ? null
                    : controller.signInWithGoogle,
                icon: authState.isGoogleLoading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.account_circle_outlined),
                label: Text(strings.continueWithGoogle),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(
                    AppSpacing.minTouchTarget,
                    AppSpacing.minTouchTarget,
                  ),
                  side: const BorderSide(color: AppColors.surfaceElevated),
                  foregroundColor: AppColors.textPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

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

/// OTP verification screen with invalid-OTP handling, timeout retry, and resend cooldown.
class OtpVerificationScreen extends ConsumerStatefulWidget {
  const OtpVerificationScreen({super.key});

  @override
  ConsumerState<OtpVerificationScreen> createState() =>
      _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends ConsumerState<OtpVerificationScreen> {
  late final TextEditingController _otpController;

  @override
  void initState() {
    super.initState();
    _otpController = TextEditingController();
  }

  @override
  void dispose() {
    _otpController.dispose();
    super.dispose();
  }

  Future<void> _onVerify() async {
    final controller = ref.read(phoneOtpControllerProvider.notifier);
    await controller.verifyOtp(_otpController.text);
  }

  void _onEditPhone() {
    ref.read(phoneOtpControllerProvider.notifier).editPhoneNumber();
    context.go(AppRoutes.login);
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final authState = ref.watch(phoneOtpControllerProvider);
    final controller = ref.read(phoneOtpControllerProvider.notifier);

    final cooldown = authState.resendSecondsRemaining;
    final resendLabel = cooldown > 0
        ? '${strings.resendOtp} (${cooldown}s)'
        : strings.resendOtp;

    return AppScaffold(
      appBar: AppTopBar(
        title: strings.verifyOtp,
        leading: IconButton(
          key: const Key('otp_back_to_phone'),
          icon: const Icon(Icons.arrow_back_rounded),
          tooltip: strings.back,
          onPressed: authState.isLoading ? null : _onEditPhone,
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: AppSpacing.md),
            Text(
              strings.enterOtp,
              style: AppTypography.displayMedium.copyWith(
                color: AppColors.textPrimary,
              ),
            ),
            if (authState.normalizedPhone != null) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                authState.normalizedPhone!,
                key: const Key('otp_phone_display'),
                style: AppTypography.titleMedium.copyWith(
                  color: AppColors.primary,
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.xl),
            AppTextField(
              key: const Key('otp_code_input'),
              label: strings.enterOtp,
              hint: '123456',
              controller: _otpController,
              keyboardType: TextInputType.number,
              onChanged: controller.updateOtpInput,
              prefixIcon: const Icon(Icons.lock_outline_rounded),
            ),
            if (authState.error != null) ...[
              const SizedBox(height: AppSpacing.md),
              AppErrorPanel(
                key: const Key('otp_error_panel'),
                message: authState.error!.message,
                errorCode: authState.error!.code,
                onRetry: authState.error!.retryable ? _onVerify : null,
              ),
            ],
            const SizedBox(height: AppSpacing.xl),
            PrimaryButton(
              key: const Key('otp_verify_button'),
              label: strings.verifyOtp,
              isLoading: authState.isLoading,
              onPressed: _onVerify,
            ),
            const SizedBox(height: AppSpacing.md),
            Center(
              child: TextButton(
                key: const Key('otp_resend_button'),
                onPressed: authState.canResend ? controller.resendOtp : null,
                style: TextButton.styleFrom(
                  minimumSize: const Size(48, 48),
                ),
                child: Text(resendLabel),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

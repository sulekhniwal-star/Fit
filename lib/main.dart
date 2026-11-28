import 'package:fitkarma/app/bootstrap.dart';
import 'package:fitkarma/app/fitkarma_app.dart';
import 'package:fitkarma/core/providers/app_providers.dart';
import 'package:fitkarma/core/providers/app_state_observer.dart';
import 'package:fitkarma/core/routing/app_router.dart';
import 'package:fitkarma/features/auth/presentation/otp_verification_screen.dart';
import 'package:fitkarma/features/auth/presentation/phone_entry_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

void main() async {
  final boot = await bootstrap();

  runApp(
    ProviderScope(
      observers: const [AppProviderObserver()],
      overrides: [
        appConfigProvider.overrideWithValue(boot.config),
        supabaseConfigProvider.overrideWithValue(boot.supabase.config),
        supabaseAuthGatewayProvider.overrideWithValue(boot.supabase.auth),
        supabaseServiceBoundaryProvider.overrideWithValue(
          boot.supabase.service,
        ),
        loginScreenBuilderProvider.overrideWithValue(
          (_) => const PhoneEntryScreen(),
        ),
        otpScreenBuilderProvider.overrideWithValue(
          (_) => const OtpVerificationScreen(),
        ),
      ],
      child: const FitKarmaApp(),
    ),
  );
}

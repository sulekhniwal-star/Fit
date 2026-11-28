import 'package:fitkarma/core/errors/failure.dart';
import 'package:fitkarma/core/errors/result.dart';

/// Pure domain validator and normalizer for Phone OTP authentication.
///
/// Accepts 10-digit Indian mobile numbers (normalizing to `+91XXXXXXXXXX`)
/// or explicit E.164 numbers (`+<country><subscriber>`).
class PhoneNumberValidator {
  const PhoneNumberValidator._();

  static final RegExp _indianTenDigit = RegExp(r'^[6-9]\d{9}$');
  static final RegExp _e164 = RegExp(r'^\+[1-9]\d{7,14}$');
  static final RegExp _sixDigitOtp = RegExp(r'^\d{6}$');

  static Result<String> normalizePhone(String rawInput) {
    final cleaned = rawInput.replaceAll(RegExp(r'[\s\-\(\)]'), '').trim();
    if (cleaned.isEmpty) {
      return const Result.failure(
        ValidationFailure(message: 'Please enter your phone number.'),
      );
    }

    if (_indianTenDigit.hasMatch(cleaned)) {
      return Result.success('+91$cleaned');
    }

    if (cleaned.startsWith('91') &&
        cleaned.length == 12 &&
        _indianTenDigit.hasMatch(cleaned.substring(2))) {
      return Result.success('+$cleaned');
    }

    if (_e164.hasMatch(cleaned)) {
      return Result.success(cleaned);
    }

    return const Result.failure(
      ValidationFailure(
        message: 'Enter a valid 10-digit mobile number or E.164 number.',
      ),
    );
  }

  static Result<String> validateOtp(String rawOtp) {
    final trimmed = rawOtp.trim();
    if (!_sixDigitOtp.hasMatch(trimmed)) {
      return const Result.failure(
        ValidationFailure(message: 'Enter the 6-digit verification code.'),
      );
    }
    return Result.success(trimmed);
  }
}

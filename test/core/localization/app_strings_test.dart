import 'package:fitkarma/core/localization/app_language.dart';
import 'package:fitkarma/core/localization/app_strings.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

// Partial test catalog demonstrating fallback behavior
class _TestPartialRegionalStrings extends EnglishStrings {
  const _TestPartialRegionalStrings();

  @override
  String get dashboard => 'Ã Â¤Â°Ã Â¥â‚¬Ã Â¤Å“Ã Â¤Â¨Ã Â¤Â² Ã Â¤Â¡Ã Â¥Ë†Ã Â¤Â¶Ã Â¤Â¬Ã Â¥â€¹Ã Â¤Â°Ã Â¥ÂÃ Â¤Â¡';
  // All other strings omitted to test fallback to English
}

void main() {
  group('AppStrings Typed Catalogs & Deterministic Fallback', () {
    test('EnglishStrings contains non-empty strings across all categories', () {
      const en = EnglishStrings();

      // Buttons & Actions
      expect(en.save, 'Save');
      expect(en.cancel, 'Cancel');
      expect(en.continueText, 'Continue');
      expect(en.retry, 'Retry');
      expect(en.tryAgain, 'Try Again');
      expect(en.delete, 'Delete');
      expect(en.done, 'Done');
      expect(en.edit, 'Edit');
      expect(en.back, 'Back');
      expect(en.next, 'Next');
      expect(en.close, 'Close');
      expect(en.confirm, 'Confirm');
      expect(en.dismiss, 'Dismiss');
      expect(en.apply, 'Apply');
      expect(en.search, 'Search');
      expect(en.refresh, 'Refresh');

      // Navigation & Core Modules
      expect(en.appTitle, 'FitKarma');
      expect(en.dashboard, 'Dashboard');
      expect(en.nutrition, 'Nutrition');
      expect(en.healthTracking, 'Health Tracking');
      expect(en.family, 'Family');
      expect(en.dataVault, 'Data Vault');
      expect(en.profile, 'Profile');
      expect(en.settings, 'Settings');

      // Greetings & Dashboard
      expect(en.greetingMorning, 'Good morning');
      expect(en.greetingAfternoon, 'Good afternoon');
      expect(en.greetingEvening, 'Good evening');
      expect(en.dailyScore, 'Daily Score');
      expect(en.streakCount, 'Day Streak');
      expect(en.healthStatus, 'Health Status');
      expect(en.recentActivity, 'Recent Activity');
      expect(en.streakDays(1), '1 day streak');
      expect(en.streakDays(7), '7 days streak');

      // Nutrition & Diet
      expect(en.logMeal, 'Log Meal');
      expect(en.fastingActive, 'Fasting Active');
      expect(en.calories, 'Calories');
      expect(en.macros, 'Macros');
      expect(en.protein, 'Protein');
      expect(en.carbs, 'Carbs');
      expect(en.fats, 'Fats');
      expect(en.waterIntake, 'Water Intake');
      expect(en.breakfast, 'Breakfast');
      expect(en.lunch, 'Lunch');
      expect(en.dinner, 'Dinner');
      expect(en.snacks, 'Snacks');
      expect(en.caloriesValue(1850), '1850 kcal');
      expect(en.waterGlasses(1), '1 glass');
      expect(en.waterGlasses(8), '8 glasses');

      // Vitals & Biomarkers
      expect(en.steps, 'Steps');
      expect(en.heartRate, 'Heart Rate');
      expect(en.sleep, 'Sleep');
      expect(en.bloodGlucose, 'Blood Glucose');
      expect(en.bloodPressure, 'Blood Pressure');
      expect(en.hba1c, 'HbA1c');
      expect(en.weight, 'Weight');
      expect(en.stepsValue(10000), '10000 steps');

      // UI States & Errors
      expect(en.loading, 'Loading...');
      expect(en.errorTitle, 'Something went wrong');
      expect(en.errorMessage, contains('Please try again'));
      expect(en.emptyTitle, 'No items found');
      expect(en.emptyMessage, 'Nothing to display right now.');
      expect(en.offlineMode, 'Offline Mode');
      expect(en.syncPending, 'Changes pending sync');
      expect(en.syncSuccess, 'Synced successfully');
      expect(en.noInternet, 'No internet connection');

      // Auth & Account
      expect(en.login, 'Log In');
      expect(en.logout, 'Log Out');
      expect(en.phoneNumber, 'Phone Number');
      expect(en.verifyOtp, 'Verify OTP');
      expect(en.enterOtp, 'Enter OTP');
      expect(en.resendOtp, 'Resend OTP');
      expect(en.welcomeTitle, 'Welcome to FitKarma');
      expect(en.welcomeSubtitle, contains('India-first'));

      // AI Coaching
      expect(en.aiCoach, 'FitKarma AI Coach');
      expect(en.aiCoachHint, contains('meals, workouts'));
      expect(en.aiDisclaimer, contains('not medical diagnosis'));
    });

    test('HindiStrings overrides catalog with vernacular translations', () {
      const hi = HindiStrings();

      // Buttons & Actions
      expect(hi.save, 'Ã Â¤Â¸Ã Â¤Â¹Ã Â¥â€¡Ã Â¤Å“Ã Â¥â€¡Ã Â¤â€š');
      expect(hi.cancel, 'Ã Â¤Â°Ã Â¤Â¦Ã Â¥ÂÃ Â¤Â¦ Ã Â¤â€¢Ã Â¤Â°Ã Â¥â€¡Ã Â¤â€š');
      expect(hi.continueText, 'Ã Â¤â€ Ã Â¤â€”Ã Â¥â€¡ Ã Â¤Â¬Ã Â¤Â¢Ã Â¤Â¼Ã Â¥â€¡Ã Â¤â€š');
      expect(hi.retry, 'Ã Â¤ÂªÃ Â¥ÂÃ Â¤Â¨Ã Â¤Æ’ Ã Â¤ÂªÃ Â¥ÂÃ Â¤Â°Ã Â¤Â¯Ã Â¤Â¾Ã Â¤Â¸ Ã Â¤â€¢Ã Â¤Â°Ã Â¥â€¡Ã Â¤â€š');
      expect(hi.tryAgain, 'Ã Â¤ÂªÃ Â¥ÂÃ Â¤Â¨Ã Â¤Æ’ Ã Â¤ÂªÃ Â¥ÂÃ Â¤Â°Ã Â¤Â¯Ã Â¤Â¾Ã Â¤Â¸ Ã Â¤â€¢Ã Â¤Â°Ã Â¥â€¡Ã Â¤â€š');
      expect(hi.delete, 'Ã Â¤Â¹Ã Â¤Å¸Ã Â¤Â¾Ã Â¤ÂÃ Â¤â€š');
      expect(hi.done, 'Ã Â¤ÂªÃ Â¥â€šÃ Â¤Â°Ã Â¥ÂÃ Â¤Â£');
      expect(hi.edit, 'Ã Â¤Â¸Ã Â¤â€šÃ Â¤ÂªÃ Â¤Â¾Ã Â¤Â¦Ã Â¤Â¿Ã Â¤Â¤ Ã Â¤â€¢Ã Â¤Â°Ã Â¥â€¡Ã Â¤â€š');
      expect(hi.back, 'Ã Â¤ÂªÃ Â¥â‚¬Ã Â¤â€ºÃ Â¥â€¡');
      expect(hi.next, 'Ã Â¤â€ Ã Â¤â€”Ã Â¥â€¡');
      expect(hi.close, 'Ã Â¤Â¬Ã Â¤â€šÃ Â¤Â¦ Ã Â¤â€¢Ã Â¤Â°Ã Â¥â€¡Ã Â¤â€š');
      expect(hi.confirm, 'Ã Â¤ÂªÃ Â¥ÂÃ Â¤Â·Ã Â¥ÂÃ Â¤Å¸Ã Â¤Â¿ Ã Â¤â€¢Ã Â¤Â°Ã Â¥â€¡Ã Â¤â€š');
      expect(hi.dismiss, 'Ã Â¤â€“Ã Â¤Â¾Ã Â¤Â°Ã Â¤Â¿Ã Â¤Å“ Ã Â¤â€¢Ã Â¤Â°Ã Â¥â€¡Ã Â¤â€š');
      expect(hi.apply, 'Ã Â¤Â²Ã Â¤Â¾Ã Â¤â€”Ã Â¥â€š Ã Â¤â€¢Ã Â¤Â°Ã Â¥â€¡Ã Â¤â€š');
      expect(hi.search, 'Ã Â¤â€“Ã Â¥â€¹Ã Â¤Å“Ã Â¥â€¡Ã Â¤â€š');
      expect(hi.refresh, 'Ã Â¤Â¤Ã Â¤Â¾Ã Â¤Å“Ã Â¤Â¼Ã Â¤Â¾ Ã Â¤â€¢Ã Â¤Â°Ã Â¥â€¡Ã Â¤â€š');

      // Navigation & Core Modules
      expect(hi.appTitle, 'Ã Â¤Â«Ã Â¤Â¿Ã Â¤Å¸Ã Â¤â€¢Ã Â¤Â°Ã Â¥ÂÃ Â¤Â®Ã Â¤Â¾');
      expect(hi.dashboard, 'Ã Â¤Â¡Ã Â¥Ë†Ã Â¤Â¶Ã Â¤Â¬Ã Â¥â€¹Ã Â¤Â°Ã Â¥ÂÃ Â¤Â¡');
      expect(hi.nutrition, 'Ã Â¤ÂªÃ Â¥â€¹Ã Â¤Â·Ã Â¤Â£');
      expect(hi.healthTracking, 'Ã Â¤Â¸Ã Â¥ÂÃ Â¤ÂµÃ Â¤Â¾Ã Â¤Â¸Ã Â¥ÂÃ Â¤Â¥Ã Â¥ÂÃ Â¤Â¯ Ã Â¤Å¸Ã Â¥ÂÃ Â¤Â°Ã Â¥Ë†Ã Â¤â€¢Ã Â¤Â¿Ã Â¤â€šÃ Â¤â€”');
      expect(hi.family, 'Ã Â¤ÂªÃ Â¤Â°Ã Â¤Â¿Ã Â¤ÂµÃ Â¤Â¾Ã Â¤Â°');
      expect(hi.dataVault, 'Ã Â¤Â¡Ã Â¥â€¡Ã Â¤Å¸Ã Â¤Â¾ Ã Â¤ÂµÃ Â¥â€°Ã Â¤Â²Ã Â¥ÂÃ Â¤Å¸');
      expect(hi.profile, 'Ã Â¤ÂªÃ Â¥ÂÃ Â¤Â°Ã Â¥â€¹Ã Â¤Â«Ã Â¤Â¼Ã Â¤Â¾Ã Â¤â€¡Ã Â¤Â²');
      expect(hi.settings, 'Ã Â¤Â¸Ã Â¥â€¡Ã Â¤Å¸Ã Â¤Â¿Ã Â¤â€šÃ Â¤â€”Ã Â¥ÂÃ Â¤Â¸');

      // Greetings & Dashboard
      expect(hi.greetingMorning, 'Ã Â¤Â¶Ã Â¥ÂÃ Â¤Â­ Ã Â¤ÂªÃ Â¥ÂÃ Â¤Â°Ã Â¤Â­Ã Â¤Â¾Ã Â¤Â¤');
      expect(hi.greetingAfternoon, 'Ã Â¤Â¶Ã Â¥ÂÃ Â¤Â­ Ã Â¤Â¦Ã Â¥â€¹Ã Â¤ÂªÃ Â¤Â¹Ã Â¤Â°');
      expect(hi.greetingEvening, 'Ã Â¤Â¶Ã Â¥ÂÃ Â¤Â­ Ã Â¤Â¸Ã Â¤â€šÃ Â¤Â§Ã Â¥ÂÃ Â¤Â¯Ã Â¤Â¾');
      expect(hi.dailyScore, 'Ã Â¤Â¦Ã Â¥Ë†Ã Â¤Â¨Ã Â¤Â¿Ã Â¤â€¢ Ã Â¤Â¸Ã Â¥ÂÃ Â¤â€¢Ã Â¥â€¹Ã Â¤Â°');
      expect(hi.streakCount, 'Ã Â¤Â¦Ã Â¤Â¿Ã Â¤Â¨Ã Â¥â€¹Ã Â¤â€š Ã Â¤â€¢Ã Â¤Â¾ Ã Â¤Â¸Ã Â¤Â¿Ã Â¤Â²Ã Â¤Â¸Ã Â¤Â¿Ã Â¤Â²Ã Â¤Â¾');
      expect(hi.healthStatus, 'Ã Â¤Â¸Ã Â¥ÂÃ Â¤ÂµÃ Â¤Â¾Ã Â¤Â¸Ã Â¥ÂÃ Â¤Â¥Ã Â¥ÂÃ Â¤Â¯ Ã Â¤Â¸Ã Â¥ÂÃ Â¤Â¥Ã Â¤Â¿Ã Â¤Â¤Ã Â¤Â¿');
      expect(hi.recentActivity, 'Ã Â¤Â¹Ã Â¤Â¾Ã Â¤Â² Ã Â¤â€¢Ã Â¥â‚¬ Ã Â¤â€”Ã Â¤Â¤Ã Â¤Â¿Ã Â¤ÂµÃ Â¤Â¿Ã Â¤Â§Ã Â¤Â¿');
      expect(hi.streakDays(5), '5 Ã Â¤Â¦Ã Â¤Â¿Ã Â¤Â¨Ã Â¥â€¹Ã Â¤â€š Ã Â¤â€¢Ã Â¤Â¾ Ã Â¤Â¸Ã Â¤Â¿Ã Â¤Â²Ã Â¤Â¸Ã Â¤Â¿Ã Â¤Â²Ã Â¤Â¾');

      // Nutrition
      expect(hi.logMeal, 'Ã Â¤Â­Ã Â¥â€¹Ã Â¤Å“Ã Â¤Â¨ Ã Â¤Â¦Ã Â¤Â°Ã Â¥ÂÃ Â¤Å“ Ã Â¤â€¢Ã Â¤Â°Ã Â¥â€¡Ã Â¤â€š');
      expect(hi.fastingActive, 'Ã Â¤â€°Ã Â¤ÂªÃ Â¤ÂµÃ Â¤Â¾Ã Â¤Â¸ Ã Â¤Â¸Ã Â¤â€¢Ã Â¥ÂÃ Â¤Â°Ã Â¤Â¿Ã Â¤Â¯');
      expect(hi.calories, 'Ã Â¤â€¢Ã Â¥Ë†Ã Â¤Â²Ã Â¥â€¹Ã Â¤Â°Ã Â¥â‚¬');
      expect(hi.macros, 'Ã Â¤Â®Ã Â¥Ë†Ã Â¤â€¢Ã Â¥ÂÃ Â¤Â°Ã Â¥â€¹Ã Â¤Å“Ã Â¤Â¼');
      expect(hi.protein, 'Ã Â¤ÂªÃ Â¥ÂÃ Â¤Â°Ã Â¥â€¹Ã Â¤Å¸Ã Â¥â‚¬Ã Â¤Â¨');
      expect(hi.carbs, 'Ã Â¤â€¢Ã Â¤Â¾Ã Â¤Â°Ã Â¥ÂÃ Â¤Â¬Ã Â¥ÂÃ Â¤Â¸');
      expect(hi.fats, 'Ã Â¤ÂµÃ Â¤Â¸Ã Â¤Â¾');
      expect(hi.waterIntake, 'Ã Â¤ÂªÃ Â¤Â¾Ã Â¤Â¨Ã Â¥â‚¬ Ã Â¤â€¢Ã Â¤Â¾ Ã Â¤Â¸Ã Â¥â€¡Ã Â¤ÂµÃ Â¤Â¨');
      expect(hi.caloriesValue(2000), '2000 Ã Â¤â€¢Ã Â¤Â¿Ã Â¤Â²Ã Â¥â€¹Ã Â¤â€¢Ã Â¥Ë†Ã Â¤Â²Ã Â¥â€¹Ã Â¤Â°Ã Â¥â‚¬');
      expect(hi.waterGlasses(5), '5 Ã Â¤â€”Ã Â¤Â¿Ã Â¤Â²Ã Â¤Â¾Ã Â¤Â¸');

      // Vitals
      expect(hi.steps, 'Ã Â¤â€¢Ã Â¤Â¦Ã Â¤Â®');
      expect(hi.heartRate, 'Ã Â¤Â¹Ã Â¥Æ’Ã Â¤Â¦Ã Â¤Â¯ Ã Â¤â€”Ã Â¤Â¤Ã Â¤Â¿');
      expect(hi.sleep, 'Ã Â¤Â¨Ã Â¥â‚¬Ã Â¤â€šÃ Â¤Â¦');
      expect(hi.bloodGlucose, 'Ã Â¤Â°Ã Â¤â€¢Ã Â¥ÂÃ Â¤Â¤ Ã Â¤Â¶Ã Â¤Â°Ã Â¥ÂÃ Â¤â€¢Ã Â¤Â°Ã Â¤Â¾');
      expect(hi.bloodPressure, 'Ã Â¤Â°Ã Â¤â€¢Ã Â¥ÂÃ Â¤Â¤Ã Â¤Å¡Ã Â¤Â¾Ã Â¤Âª');
      expect(hi.hba1c, 'Ã Â¤ÂÃ Â¤Å¡Ã Â¤Â¬Ã Â¥â‚¬Ã Â¤Â1Ã Â¤Â¸Ã Â¥â‚¬');
      expect(hi.weight, 'Ã Â¤ÂµÃ Â¤Å“Ã Â¤Â¨');
      expect(hi.stepsValue(8000), '8000 Ã Â¤â€¢Ã Â¤Â¦Ã Â¤Â®');

      // UI States
      expect(hi.loading, 'Ã Â¤Â²Ã Â¥â€¹Ã Â¤Â¡ Ã Â¤Â¹Ã Â¥â€¹ Ã Â¤Â°Ã Â¤Â¹Ã Â¤Â¾ Ã Â¤Â¹Ã Â¥Ë†...');
      expect(hi.errorTitle, 'Ã Â¤â€¢Ã Â¥ÂÃ Â¤â€º Ã Â¤â€”Ã Â¤Â¡Ã Â¤Â¼Ã Â¤Â¬Ã Â¤Â¡Ã Â¤Â¼ Ã Â¤Â¹Ã Â¥ÂÃ Â¤Ë†');
      expect(hi.emptyTitle, 'Ã Â¤â€¢Ã Â¥â€¹Ã Â¤Ë† Ã Â¤Å“Ã Â¤Â¾Ã Â¤Â¨Ã Â¤â€¢Ã Â¤Â¾Ã Â¤Â°Ã Â¥â‚¬ Ã Â¤Â¨Ã Â¤Â¹Ã Â¥â‚¬Ã Â¤â€š Ã Â¤Â®Ã Â¤Â¿Ã Â¤Â²Ã Â¥â‚¬');
      expect(hi.offlineMode, 'Ã Â¤â€˜Ã Â¤Â«Ã Â¤Â¼Ã Â¤Â²Ã Â¤Â¾Ã Â¤â€¡Ã Â¤Â¨ Ã Â¤Â®Ã Â¥â€¹Ã Â¤Â¡');
      expect(hi.syncPending, 'Ã Â¤Â¸Ã Â¤Â¿Ã Â¤â€šÃ Â¤â€¢ Ã Â¤Â¹Ã Â¥â€¹Ã Â¤Â¨Ã Â¤Â¾ Ã Â¤Â¬Ã Â¤Â¾Ã Â¤â€¢Ã Â¥â‚¬ Ã Â¤Â¹Ã Â¥Ë†');
      expect(hi.syncSuccess, 'Ã Â¤Â¸Ã Â¤Â«Ã Â¤Â²Ã Â¤Â¤Ã Â¤Â¾Ã Â¤ÂªÃ Â¥â€šÃ Â¤Â°Ã Â¥ÂÃ Â¤ÂµÃ Â¤â€¢ Ã Â¤Â¸Ã Â¤Â¿Ã Â¤â€šÃ Â¤â€¢ Ã Â¤Â¹Ã Â¥ÂÃ Â¤â€ ');
      expect(hi.noInternet, 'Ã Â¤â€¡Ã Â¤â€šÃ Â¤Å¸Ã Â¤Â°Ã Â¤Â¨Ã Â¥â€¡Ã Â¤Å¸ Ã Â¤â€¢Ã Â¤Â¨Ã Â¥â€¡Ã Â¤â€¢Ã Â¥ÂÃ Â¤Â¶Ã Â¤Â¨ Ã Â¤Â¨Ã Â¤Â¹Ã Â¥â‚¬Ã Â¤â€š Ã Â¤Â¹Ã Â¥Ë†');

      // Auth
      expect(hi.login, 'Ã Â¤Â²Ã Â¥â€°Ã Â¤â€” Ã Â¤â€¡Ã Â¤Â¨ Ã Â¤â€¢Ã Â¤Â°Ã Â¥â€¡Ã Â¤â€š');
      expect(hi.logout, 'Ã Â¤Â²Ã Â¥â€°Ã Â¤â€” Ã Â¤â€ Ã Â¤â€°Ã Â¤Å¸ Ã Â¤â€¢Ã Â¤Â°Ã Â¥â€¡Ã Â¤â€š');
      expect(hi.phoneNumber, 'Ã Â¤Â«Ã Â¤Â¼Ã Â¥â€¹Ã Â¤Â¨ Ã Â¤Â¨Ã Â¤â€šÃ Â¤Â¬Ã Â¤Â°');
      expect(hi.verifyOtp, 'Ã Â¤â€œÃ Â¤Å¸Ã Â¥â‚¬Ã Â¤ÂªÃ Â¥â‚¬ Ã Â¤Â¸Ã Â¤Â¤Ã Â¥ÂÃ Â¤Â¯Ã Â¤Â¾Ã Â¤ÂªÃ Â¤Â¿Ã Â¤Â¤ Ã Â¤â€¢Ã Â¤Â°Ã Â¥â€¡Ã Â¤â€š');
      expect(hi.welcomeTitle, 'Ã Â¤Â«Ã Â¤Â¿Ã Â¤Å¸Ã Â¤â€¢Ã Â¤Â°Ã Â¥ÂÃ Â¤Â®Ã Â¤Â¾ Ã Â¤Â®Ã Â¥â€¡Ã Â¤â€š Ã Â¤â€ Ã Â¤ÂªÃ Â¤â€¢Ã Â¤Â¾ Ã Â¤Â¸Ã Â¥ÂÃ Â¤ÂµÃ Â¤Â¾Ã Â¤â€”Ã Â¤Â¤ Ã Â¤Â¹Ã Â¥Ë†');

      // AI Coach
      expect(hi.aiCoach, 'Ã Â¤Â«Ã Â¤Â¿Ã Â¤Å¸Ã Â¤â€¢Ã Â¤Â°Ã Â¥ÂÃ Â¤Â®Ã Â¤Â¾ Ã Â¤ÂÃ Â¤â€ Ã Â¤Ë† Ã Â¤â€¢Ã Â¥â€¹Ã Â¤Å¡');
    });

    test('Missing translation keys fall back deterministically to English', () {
      const partial = _TestPartialRegionalStrings();

      // Custom overridden key returns regional translation
      expect(partial.dashboard, 'Ã Â¤Â°Ã Â¥â‚¬Ã Â¤Å“Ã Â¤Â¨Ã Â¤Â² Ã Â¤Â¡Ã Â¥Ë†Ã Â¤Â¶Ã Â¤Â¬Ã Â¥â€¹Ã Â¤Â°Ã Â¥ÂÃ Â¤Â¡');

      // Unimplemented keys fall back to EnglishStrings cleanly
      expect(partial.save, 'Save');
      expect(partial.cancel, 'Cancel');
      expect(partial.nutrition, 'Nutrition');
      expect(partial.dailyScore, 'Daily Score');
      expect(partial.loading, 'Loading...');
      expect(partial.errorTitle, 'Something went wrong');
    });

    test(
      'AppStrings.forLanguage returns Hindi for hindi, English for all else',
      () {
        expect(
          AppStrings.forLanguage(AppLanguage.english),
          isA<EnglishStrings>(),
        );
        expect(AppStrings.forLanguage(AppLanguage.hindi), isA<HindiStrings>());

        // Expansion languages fall back to English
        expect(
          AppStrings.forLanguage(AppLanguage.tamil),
          isA<EnglishStrings>(),
        );
        expect(
          AppStrings.forLanguage(AppLanguage.telugu),
          isA<EnglishStrings>(),
        );
        expect(
          AppStrings.forLanguage(AppLanguage.gujarati),
          isA<EnglishStrings>(),
        );
        expect(
          AppStrings.forLanguage(AppLanguage.bengali),
          isA<EnglishStrings>(),
        );
        expect(
          AppStrings.forLanguage(AppLanguage.marathi),
          isA<EnglishStrings>(),
        );
        expect(
          AppStrings.forLanguage(AppLanguage.punjabi),
          isA<EnglishStrings>(),
        );
      },
    );

    test('AppStrings.forLocale resolves appropriately with fallback', () {
      expect(AppStrings.forLocale(const Locale('en')), isA<EnglishStrings>());
      expect(AppStrings.forLocale(const Locale('hi')), isA<HindiStrings>());
      expect(AppStrings.forLocale(const Locale('ta')), isA<EnglishStrings>());
      expect(AppStrings.forLocale(const Locale('fr')), isA<EnglishStrings>());
    });

    test(
      'AppLocalizationsDelegate loads catalogs and reports support',
      () async {
        const delegate = AppStrings.delegate;

        expect(delegate.isSupported(const Locale('en')), isTrue);
        expect(delegate.isSupported(const Locale('hi')), isTrue);
        expect(delegate.isSupported(const Locale('unknown')), isTrue);

        final hiStrings = await delegate.load(const Locale('hi'));
        expect(hiStrings, isA<HindiStrings>());

        final enStrings = await delegate.load(const Locale('en'));
        expect(enStrings, isA<EnglishStrings>());

        final frStrings = await delegate.load(const Locale('fr'));
        expect(frStrings, isA<EnglishStrings>());

        expect(delegate.shouldReload(delegate), isFalse);
      },
    );
  });
}

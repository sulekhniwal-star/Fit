library;

import 'package:fitkarma/core/localization/app_language.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

/// Delegate for Flutter localization infrastructure integration.
class AppLocalizationsDelegate extends LocalizationsDelegate<AppStrings> {
  const AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => true;

  @override
  Future<AppStrings> load(Locale locale) {
    return SynchronousFuture<AppStrings>(AppStrings.forLocale(locale));
  }

  @override
  bool shouldReload(AppLocalizationsDelegate old) => false;
}

/// Base contract and canonical English implementation of typed UI strings.
///
/// All strings are statically typed to guarantee zero untyped string-key lookup failures.
/// Any un-translated keys in regional language catalogs fall back cleanly to English.
abstract class AppStrings {
  const AppStrings();

  /// Localization delegate instance for MaterialApp registration.
  static const LocalizationsDelegate<AppStrings> delegate =
      AppLocalizationsDelegate();

  /// Resolves the nearest [AppStrings] in the widget tree.
  ///
  /// Falls back deterministically to [EnglishStrings] if no ancestor localization is found.
  static AppStrings of(BuildContext context) {
    return Localizations.of<AppStrings>(context, AppStrings) ??
        const EnglishStrings();
  }

  // --- Buttons & Actions ---
  String get save;
  String get cancel;
  String get continueText;
  String get retry;
  String get tryAgain;
  String get delete;
  String get done;
  String get edit;
  String get back;
  String get next;
  String get close;
  String get confirm;
  String get dismiss;
  String get apply;
  String get search;
  String get refresh;

  // --- Navigation & Core Modules ---
  String get appTitle;
  String get dashboard;
  String get nutrition;
  String get healthTracking;
  String get family;
  String get dataVault;
  String get profile;
  String get settings;

  // --- Greetings & Dashboard ---
  String get greetingMorning;
  String get greetingAfternoon;
  String get greetingEvening;
  String get dailyScore;
  String get streakCount;
  String get healthStatus;
  String get recentActivity;
  String streakDays(int count);

  // --- Nutrition & Diet ---
  String get logMeal;
  String get fastingActive;
  String get calories;
  String get macros;
  String get protein;
  String get carbs;
  String get fats;
  String get waterIntake;
  String get breakfast;
  String get lunch;
  String get dinner;
  String get snacks;
  String caloriesValue(int amount);
  String waterGlasses(int count);
  String waterMilliliters(int amount);
  String waterLiters(double amount);

  // --- Vitals & Biomarkers ---
  String get steps;
  String get heartRate;
  String get sleep;
  String get bloodGlucose;
  String get bloodPressure;
  String get hba1c;
  String get weight;
  String stepsValue(int count);

  // --- UI States & Errors ---
  String get loading;
  String get errorTitle;
  String get errorMessage;
  String get emptyTitle;
  String get emptyMessage;
  String get offlineMode;
  String get syncPending;
  String get syncSuccess;
  String get noInternet;
  String get syncStatusPending;
  String get syncStatusSynced;
  String get syncStatusConflict;
  String get conflictTitle;
  String get conflictExplanation;
  String get conflictLocalLabel;
  String get conflictServerLabel;
  String get conflictKeepMine;
  String get conflictKeepServer;
  String get conflictMerge;

  // --- Auth & Account ---
  String get login;
  String get logout;
  String get phoneNumber;
  String get verifyOtp;
  String get enterOtp;
  String get resendOtp;
  String get continueWithGoogle;
  String get signInCancelled;
  String get welcomeTitle;
  String get welcomeSubtitle;

  // --- AI Coaching ---
  String get aiCoach;
  String get aiCoachHint;
  String get aiDisclaimer;

  /// Resolves the appropriate [AppStrings] catalog for given [AppLanguage].
  ///
  /// Falls back deterministically to [EnglishStrings] for unreleased or unsupported languages.
  static AppStrings forLanguage(AppLanguage language) {
    switch (language) {
      case AppLanguage.hindi:
        return const HindiStrings();
      case AppLanguage.english:
      case AppLanguage.tamil:
      case AppLanguage.telugu:
      case AppLanguage.gujarati:
      case AppLanguage.bengali:
      case AppLanguage.marathi:
      case AppLanguage.punjabi:
        return const EnglishStrings();
    }
  }

  /// Resolves the appropriate [AppStrings] catalog for given Flutter [Locale].
  static AppStrings forLocale(Locale locale) {
    return forLanguage(AppLanguage.fromLocale(locale));
  }
}

/// Canonical, complete English UI strings catalog for FitKarma.
class EnglishStrings extends AppStrings {
  const EnglishStrings();

  @override
  String get save => 'Save';

  @override
  String get cancel => 'Cancel';

  @override
  String get continueText => 'Continue';

  @override
  String get retry => 'Retry';

  @override
  String get tryAgain => 'Try Again';

  @override
  String get delete => 'Delete';

  @override
  String get done => 'Done';

  @override
  String get edit => 'Edit';

  @override
  String get back => 'Back';

  @override
  String get next => 'Next';

  @override
  String get close => 'Close';

  @override
  String get confirm => 'Confirm';

  @override
  String get dismiss => 'Dismiss';

  @override
  String get apply => 'Apply';

  @override
  String get search => 'Search';

  @override
  String get refresh => 'Refresh';

  @override
  String get appTitle => 'FitKarma';

  @override
  String get dashboard => 'Dashboard';

  @override
  String get nutrition => 'Nutrition';

  @override
  String get healthTracking => 'Health Tracking';

  @override
  String get family => 'Family';

  @override
  String get dataVault => 'Data Vault';

  @override
  String get profile => 'Profile';

  @override
  String get settings => 'Settings';

  @override
  String get greetingMorning => 'Good morning';

  @override
  String get greetingAfternoon => 'Good afternoon';

  @override
  String get greetingEvening => 'Good evening';

  @override
  String get dailyScore => 'Daily Score';

  @override
  String get streakCount => 'Day Streak';

  @override
  String get healthStatus => 'Health Status';

  @override
  String get recentActivity => 'Recent Activity';

  @override
  String streakDays(int count) => '$count day${count == 1 ? '' : 's'} streak';

  @override
  String get logMeal => 'Log Meal';

  @override
  String get fastingActive => 'Fasting Active';

  @override
  String get calories => 'Calories';

  @override
  String get macros => 'Macros';

  @override
  String get protein => 'Protein';

  @override
  String get carbs => 'Carbs';

  @override
  String get fats => 'Fats';

  @override
  String get waterIntake => 'Water Intake';

  @override
  String get breakfast => 'Breakfast';

  @override
  String get lunch => 'Lunch';

  @override
  String get dinner => 'Dinner';

  @override
  String get snacks => 'Snacks';

  @override
  String caloriesValue(int amount) => '$amount kcal';

  @override
  String waterGlasses(int count) => '$count glass${count == 1 ? '' : 'es'}';

  @override
  String waterMilliliters(int amount) => '$amount mL';

  @override
  String waterLiters(double amount) => '${amount.toStringAsFixed(2)} L';

  @override
  String get steps => 'Steps';

  @override
  String get heartRate => 'Heart Rate';

  @override
  String get sleep => 'Sleep';

  @override
  String get bloodGlucose => 'Blood Glucose';

  @override
  String get bloodPressure => 'Blood Pressure';

  @override
  String get hba1c => 'HbA1c';

  @override
  String get weight => 'Weight';

  @override
  String stepsValue(int count) => '$count steps';

  @override
  String get loading => 'Loading...';

  @override
  String get errorTitle => 'Something went wrong';

  @override
  String get errorMessage => 'An unexpected error occurred. Please try again.';

  @override
  String get emptyTitle => 'No items found';

  @override
  String get emptyMessage => 'Nothing to display right now.';

  @override
  String get offlineMode => 'Offline Mode';

  @override
  String get syncPending => 'Changes pending sync';

  @override
  String get syncSuccess => 'Synced successfully';

  @override
  String get noInternet => 'No internet connection';

  @override
  String get syncStatusPending => 'Pending sync';

  @override
  String get syncStatusSynced => 'Synced';

  @override
  String get syncStatusConflict => 'Conflict';

  @override
  String get conflictTitle => 'Review Sync Conflict';

  @override
  String get conflictExplanation =>
      'We noticed updates from another device and kept your local changes safe. Choose which version you would like to keep.';

  @override
  String get conflictLocalLabel => 'This Device (Local)';

  @override
  String get conflictServerLabel => 'Cloud (Other Device)';

  @override
  String get conflictKeepMine => 'Keep My Version';

  @override
  String get conflictKeepServer => 'Keep Cloud Version';

  @override
  String get conflictMerge => 'Merge Changes';

  @override
  String get login => 'Log In';

  @override
  String get logout => 'Log Out';

  @override
  String get phoneNumber => 'Phone Number';

  @override
  String get verifyOtp => 'Verify OTP';

  @override
  String get enterOtp => 'Enter OTP';

  @override
  String get resendOtp => 'Resend OTP';

  @override
  String get continueWithGoogle => 'Continue with Google';

  @override
  String get signInCancelled => 'Sign-in was cancelled.';

  @override
  String get welcomeTitle => 'Welcome to FitKarma';

  @override
  String get welcomeSubtitle =>
      'Your holistic, India-first intelligent health operating system.';

  @override
  String get aiCoach => 'FitKarma AI Coach';

  @override
  String get aiCoachHint => 'Ask about meals, workouts, or health stats...';

  @override
  String get aiDisclaimer =>
      'FitKarma provides lifestyle and wellness guidance, not medical diagnosis.';
}

/// Hindi (Ã Â¤Â¹Ã Â¤Â¿Ã Â¤Â¨Ã Â¥ÂÃ Â¤Â¦Ã Â¥â‚¬) UI strings catalog for FitKarma.
///
/// Extends [EnglishStrings] directly so that any un-translated key automatically
/// and deterministically falls back to English without missing string errors.
class HindiStrings extends EnglishStrings {
  const HindiStrings();

  @override
  String get syncStatusPending => 'सिंक लंबित';

  @override
  String get syncStatusSynced => 'सिंक हो गया';

  @override
  String get syncStatusConflict => 'टकराव';

  @override
  String get conflictTitle => 'सिंक टकराव की समीक्षा करें';

  @override
  String get conflictExplanation =>
      'हमें किसी अन्य डिवाइस से अपडेट मिला है और हमने आपके स्थानीय बदलाव सुरक्षित रखे हैं। चुनें कि आप कौन सा संस्करण रखना चाहते हैं।';

  @override
  String get conflictLocalLabel => 'यह डिवाइस (स्थानीय)';

  @override
  String get conflictServerLabel => 'क्लाउड (अन्य डिवाइस)';

  @override
  String get conflictKeepMine => 'मेरा संस्करण रखें';

  @override
  String get conflictKeepServer => 'क्लाउड संस्करण रखें';

  @override
  String get conflictMerge => 'बदलाव मिलाएं';

  @override
  String get continueWithGoogle => 'Google से जारी रखें';

  @override
  String get signInCancelled => 'साइन-इन रद्द कर दिया गया।';

  @override
  String get save => 'Ã Â¤Â¸Ã Â¤Â¹Ã Â¥â€¡Ã Â¤Å“Ã Â¥â€¡Ã Â¤â€š';

  @override
  String get cancel => 'Ã Â¤Â°Ã Â¤Â¦Ã Â¥ÂÃ Â¤Â¦ Ã Â¤â€¢Ã Â¤Â°Ã Â¥â€¡Ã Â¤â€š';

  @override
  String get continueText => 'Ã Â¤â€ Ã Â¤â€”Ã Â¥â€¡ Ã Â¤Â¬Ã Â¤Â¢Ã Â¤Â¼Ã Â¥â€¡Ã Â¤â€š';

  @override
  String get retry => 'Ã Â¤ÂªÃ Â¥ÂÃ Â¤Â¨Ã Â¤Æ’ Ã Â¤ÂªÃ Â¥ÂÃ Â¤Â°Ã Â¤Â¯Ã Â¤Â¾Ã Â¤Â¸ Ã Â¤â€¢Ã Â¤Â°Ã Â¥â€¡Ã Â¤â€š';

  @override
  String get tryAgain => 'Ã Â¤ÂªÃ Â¥ÂÃ Â¤Â¨Ã Â¤Æ’ Ã Â¤ÂªÃ Â¥ÂÃ Â¤Â°Ã Â¤Â¯Ã Â¤Â¾Ã Â¤Â¸ Ã Â¤â€¢Ã Â¤Â°Ã Â¥â€¡Ã Â¤â€š';

  @override
  String get delete => 'Ã Â¤Â¹Ã Â¤Å¸Ã Â¤Â¾Ã Â¤ÂÃ Â¤â€š';

  @override
  String get done => 'Ã Â¤ÂªÃ Â¥â€šÃ Â¤Â°Ã Â¥ÂÃ Â¤Â£';

  @override
  String get edit => 'Ã Â¤Â¸Ã Â¤â€šÃ Â¤ÂªÃ Â¤Â¾Ã Â¤Â¦Ã Â¤Â¿Ã Â¤Â¤ Ã Â¤â€¢Ã Â¤Â°Ã Â¥â€¡Ã Â¤â€š';

  @override
  String get back => 'Ã Â¤ÂªÃ Â¥â‚¬Ã Â¤â€ºÃ Â¥â€¡';

  @override
  String get next => 'Ã Â¤â€ Ã Â¤â€”Ã Â¥â€¡';

  @override
  String get close => 'Ã Â¤Â¬Ã Â¤â€šÃ Â¤Â¦ Ã Â¤â€¢Ã Â¤Â°Ã Â¥â€¡Ã Â¤â€š';

  @override
  String get confirm => 'Ã Â¤ÂªÃ Â¥ÂÃ Â¤Â·Ã Â¥ÂÃ Â¤Å¸Ã Â¤Â¿ Ã Â¤â€¢Ã Â¤Â°Ã Â¥â€¡Ã Â¤â€š';

  @override
  String get dismiss => 'Ã Â¤â€“Ã Â¤Â¾Ã Â¤Â°Ã Â¤Â¿Ã Â¤Å“ Ã Â¤â€¢Ã Â¤Â°Ã Â¥â€¡Ã Â¤â€š';

  @override
  String get apply => 'Ã Â¤Â²Ã Â¤Â¾Ã Â¤â€”Ã Â¥â€š Ã Â¤â€¢Ã Â¤Â°Ã Â¥â€¡Ã Â¤â€š';

  @override
  String get search => 'Ã Â¤â€“Ã Â¥â€¹Ã Â¤Å“Ã Â¥â€¡Ã Â¤â€š';

  @override
  String get refresh => 'Ã Â¤Â¤Ã Â¤Â¾Ã Â¤Å“Ã Â¤Â¼Ã Â¤Â¾ Ã Â¤â€¢Ã Â¤Â°Ã Â¥â€¡Ã Â¤â€š';

  @override
  String get appTitle => 'Ã Â¤Â«Ã Â¤Â¿Ã Â¤Å¸Ã Â¤â€¢Ã Â¤Â°Ã Â¥ÂÃ Â¤Â®Ã Â¤Â¾';

  @override
  String get dashboard => 'Ã Â¤Â¡Ã Â¥Ë†Ã Â¤Â¶Ã Â¤Â¬Ã Â¥â€¹Ã Â¤Â°Ã Â¥ÂÃ Â¤Â¡';

  @override
  String get nutrition => 'Ã Â¤ÂªÃ Â¥â€¹Ã Â¤Â·Ã Â¤Â£';

  @override
  String get healthTracking => 'Ã Â¤Â¸Ã Â¥ÂÃ Â¤ÂµÃ Â¤Â¾Ã Â¤Â¸Ã Â¥ÂÃ Â¤Â¥Ã Â¥ÂÃ Â¤Â¯ Ã Â¤Å¸Ã Â¥ÂÃ Â¤Â°Ã Â¥Ë†Ã Â¤â€¢Ã Â¤Â¿Ã Â¤â€šÃ Â¤â€”';

  @override
  String get family => 'Ã Â¤ÂªÃ Â¤Â°Ã Â¤Â¿Ã Â¤ÂµÃ Â¤Â¾Ã Â¤Â°';

  @override
  String get dataVault => 'Ã Â¤Â¡Ã Â¥â€¡Ã Â¤Å¸Ã Â¤Â¾ Ã Â¤ÂµÃ Â¥â€°Ã Â¤Â²Ã Â¥ÂÃ Â¤Å¸';

  @override
  String get profile => 'Ã Â¤ÂªÃ Â¥ÂÃ Â¤Â°Ã Â¥â€¹Ã Â¤Â«Ã Â¤Â¼Ã Â¤Â¾Ã Â¤â€¡Ã Â¤Â²';

  @override
  String get settings => 'Ã Â¤Â¸Ã Â¥â€¡Ã Â¤Å¸Ã Â¤Â¿Ã Â¤â€šÃ Â¤â€”Ã Â¥ÂÃ Â¤Â¸';

  @override
  String get greetingMorning => 'Ã Â¤Â¶Ã Â¥ÂÃ Â¤Â­ Ã Â¤ÂªÃ Â¥ÂÃ Â¤Â°Ã Â¤Â­Ã Â¤Â¾Ã Â¤Â¤';

  @override
  String get greetingAfternoon => 'Ã Â¤Â¶Ã Â¥ÂÃ Â¤Â­ Ã Â¤Â¦Ã Â¥â€¹Ã Â¤ÂªÃ Â¤Â¹Ã Â¤Â°';

  @override
  String get greetingEvening => 'Ã Â¤Â¶Ã Â¥ÂÃ Â¤Â­ Ã Â¤Â¸Ã Â¤â€šÃ Â¤Â§Ã Â¥ÂÃ Â¤Â¯Ã Â¤Â¾';

  @override
  String get dailyScore => 'Ã Â¤Â¦Ã Â¥Ë†Ã Â¤Â¨Ã Â¤Â¿Ã Â¤â€¢ Ã Â¤Â¸Ã Â¥ÂÃ Â¤â€¢Ã Â¥â€¹Ã Â¤Â°';

  @override
  String get streakCount => 'Ã Â¤Â¦Ã Â¤Â¿Ã Â¤Â¨Ã Â¥â€¹Ã Â¤â€š Ã Â¤â€¢Ã Â¤Â¾ Ã Â¤Â¸Ã Â¤Â¿Ã Â¤Â²Ã Â¤Â¸Ã Â¤Â¿Ã Â¤Â²Ã Â¤Â¾';

  @override
  String get healthStatus => 'Ã Â¤Â¸Ã Â¥ÂÃ Â¤ÂµÃ Â¤Â¾Ã Â¤Â¸Ã Â¥ÂÃ Â¤Â¥Ã Â¥ÂÃ Â¤Â¯ Ã Â¤Â¸Ã Â¥ÂÃ Â¤Â¥Ã Â¤Â¿Ã Â¤Â¤Ã Â¤Â¿';

  @override
  String get recentActivity => 'Ã Â¤Â¹Ã Â¤Â¾Ã Â¤Â² Ã Â¤â€¢Ã Â¥â‚¬ Ã Â¤â€”Ã Â¤Â¤Ã Â¤Â¿Ã Â¤ÂµÃ Â¤Â¿Ã Â¤Â§Ã Â¤Â¿';

  @override
  String streakDays(int count) => '$count Ã Â¤Â¦Ã Â¤Â¿Ã Â¤Â¨Ã Â¥â€¹Ã Â¤â€š Ã Â¤â€¢Ã Â¤Â¾ Ã Â¤Â¸Ã Â¤Â¿Ã Â¤Â²Ã Â¤Â¸Ã Â¤Â¿Ã Â¤Â²Ã Â¤Â¾';

  @override
  String get logMeal => 'Ã Â¤Â­Ã Â¥â€¹Ã Â¤Å“Ã Â¤Â¨ Ã Â¤Â¦Ã Â¤Â°Ã Â¥ÂÃ Â¤Å“ Ã Â¤â€¢Ã Â¤Â°Ã Â¥â€¡Ã Â¤â€š';

  @override
  String get fastingActive => 'Ã Â¤â€°Ã Â¤ÂªÃ Â¤ÂµÃ Â¤Â¾Ã Â¤Â¸ Ã Â¤Â¸Ã Â¤â€¢Ã Â¥ÂÃ Â¤Â°Ã Â¤Â¿Ã Â¤Â¯';

  @override
  String get calories => 'Ã Â¤â€¢Ã Â¥Ë†Ã Â¤Â²Ã Â¥â€¹Ã Â¤Â°Ã Â¥â‚¬';

  @override
  String get macros => 'Ã Â¤Â®Ã Â¥Ë†Ã Â¤â€¢Ã Â¥ÂÃ Â¤Â°Ã Â¥â€¹Ã Â¤Å“Ã Â¤Â¼';

  @override
  String get protein => 'Ã Â¤ÂªÃ Â¥ÂÃ Â¤Â°Ã Â¥â€¹Ã Â¤Å¸Ã Â¥â‚¬Ã Â¤Â¨';

  @override
  String get carbs => 'Ã Â¤â€¢Ã Â¤Â¾Ã Â¤Â°Ã Â¥ÂÃ Â¤Â¬Ã Â¥ÂÃ Â¤Â¸';

  @override
  String get fats => 'Ã Â¤ÂµÃ Â¤Â¸Ã Â¤Â¾';

  @override
  String get waterIntake => 'Ã Â¤ÂªÃ Â¤Â¾Ã Â¤Â¨Ã Â¥â‚¬ Ã Â¤â€¢Ã Â¤Â¾ Ã Â¤Â¸Ã Â¥â€¡Ã Â¤ÂµÃ Â¤Â¨';

  @override
  String get breakfast => 'Ã Â¤Â¨Ã Â¤Â¾Ã Â¤Â¶Ã Â¥ÂÃ Â¤Â¤Ã Â¤Â¾';

  @override
  String get lunch => 'Ã Â¤Â¦Ã Â¥â€¹Ã Â¤ÂªÃ Â¤Â¹Ã Â¤Â° Ã Â¤â€¢Ã Â¤Â¾ Ã Â¤Â­Ã Â¥â€¹Ã Â¤Å“Ã Â¤Â¨';

  @override
  String get dinner => 'Ã Â¤Â°Ã Â¤Â¾Ã Â¤Â¤ Ã Â¤â€¢Ã Â¤Â¾ Ã Â¤Â­Ã Â¥â€¹Ã Â¤Å“Ã Â¤Â¨';

  @override
  String get snacks => 'Ã Â¤Â¹Ã Â¤Â²Ã Â¥ÂÃ Â¤â€¢Ã Â¤Â¾ Ã Â¤Â¨Ã Â¤Â¾Ã Â¤Â¶Ã Â¥ÂÃ Â¤Â¤Ã Â¤Â¾';

  @override
  String caloriesValue(int amount) => '$amount Ã Â¤â€¢Ã Â¤Â¿Ã Â¤Â²Ã Â¥â€¹Ã Â¤â€¢Ã Â¥Ë†Ã Â¤Â²Ã Â¥â€¹Ã Â¤Â°Ã Â¥â‚¬';

  @override
  String waterGlasses(int count) => '$count Ã Â¤â€”Ã Â¤Â¿Ã Â¤Â²Ã Â¤Â¾Ã Â¤Â¸';

  @override
  String waterMilliliters(int amount) => '$amount \u092e\u093f.\u0932\u0940.';

  @override
  String waterLiters(double amount) => '${amount.toStringAsFixed(2)} \u0932\u0940.';

  @override
  String get steps => 'Ã Â¤â€¢Ã Â¤Â¦Ã Â¤Â®';

  @override
  String get heartRate => 'Ã Â¤Â¹Ã Â¥Æ’Ã Â¤Â¦Ã Â¤Â¯ Ã Â¤â€”Ã Â¤Â¤Ã Â¤Â¿';

  @override
  String get sleep => 'Ã Â¤Â¨Ã Â¥â‚¬Ã Â¤â€šÃ Â¤Â¦';

  @override
  String get bloodGlucose => 'Ã Â¤Â°Ã Â¤â€¢Ã Â¥ÂÃ Â¤Â¤ Ã Â¤Â¶Ã Â¤Â°Ã Â¥ÂÃ Â¤â€¢Ã Â¤Â°Ã Â¤Â¾';

  @override
  String get bloodPressure => 'Ã Â¤Â°Ã Â¤â€¢Ã Â¥ÂÃ Â¤Â¤Ã Â¤Å¡Ã Â¤Â¾Ã Â¤Âª';

  @override
  String get hba1c => 'Ã Â¤ÂÃ Â¤Å¡Ã Â¤Â¬Ã Â¥â‚¬Ã Â¤Â1Ã Â¤Â¸Ã Â¥â‚¬';

  @override
  String get weight => 'Ã Â¤ÂµÃ Â¤Å“Ã Â¤Â¨';

  @override
  String stepsValue(int count) => '$count Ã Â¤â€¢Ã Â¤Â¦Ã Â¤Â®';

  @override
  String get loading => 'Ã Â¤Â²Ã Â¥â€¹Ã Â¤Â¡ Ã Â¤Â¹Ã Â¥â€¹ Ã Â¤Â°Ã Â¤Â¹Ã Â¤Â¾ Ã Â¤Â¹Ã Â¥Ë†...';

  @override
  String get errorTitle => 'Ã Â¤â€¢Ã Â¥ÂÃ Â¤â€º Ã Â¤â€”Ã Â¤Â¡Ã Â¤Â¼Ã Â¤Â¬Ã Â¤Â¡Ã Â¤Â¼ Ã Â¤Â¹Ã Â¥ÂÃ Â¤Ë†';

  @override
  String get errorMessage => 'Ã Â¤ÂÃ Â¤â€¢ Ã Â¤â€¦Ã Â¤Â¨Ã Â¤ÂªÃ Â¥â€¡Ã Â¤â€¢Ã Â¥ÂÃ Â¤Â·Ã Â¤Â¿Ã Â¤Â¤ Ã Â¤Â¤Ã Â¥ÂÃ Â¤Â°Ã Â¥ÂÃ Â¤Å¸Ã Â¤Â¿ Ã Â¤Â¹Ã Â¥ÂÃ Â¤Ë†Ã Â¥Â¤ Ã Â¤â€¢Ã Â¥Æ’Ã Â¤ÂªÃ Â¤Â¯Ã Â¤Â¾ Ã Â¤ÂªÃ Â¥ÂÃ Â¤Â¨Ã Â¤Æ’ Ã Â¤ÂªÃ Â¥ÂÃ Â¤Â°Ã Â¤Â¯Ã Â¤Â¾Ã Â¤Â¸ Ã Â¤â€¢Ã Â¤Â°Ã Â¥â€¡Ã Â¤â€šÃ Â¥Â¤';

  @override
  String get emptyTitle => 'Ã Â¤â€¢Ã Â¥â€¹Ã Â¤Ë† Ã Â¤Å“Ã Â¤Â¾Ã Â¤Â¨Ã Â¤â€¢Ã Â¤Â¾Ã Â¤Â°Ã Â¥â‚¬ Ã Â¤Â¨Ã Â¤Â¹Ã Â¥â‚¬Ã Â¤â€š Ã Â¤Â®Ã Â¤Â¿Ã Â¤Â²Ã Â¥â‚¬';

  @override
  String get emptyMessage => 'Ã Â¤â€¦Ã Â¤Â­Ã Â¥â‚¬ Ã Â¤ÂªÃ Â¥ÂÃ Â¤Â°Ã Â¤Â¦Ã Â¤Â°Ã Â¥ÂÃ Â¤Â¶Ã Â¤Â¿Ã Â¤Â¤ Ã Â¤â€¢Ã Â¤Â°Ã Â¤Â¨Ã Â¥â€¡ Ã Â¤â€¢Ã Â¥â€¡ Ã Â¤Â²Ã Â¤Â¿Ã Â¤Â Ã Â¤â€¢Ã Â¥ÂÃ Â¤â€º Ã Â¤Â¨Ã Â¤Â¹Ã Â¥â‚¬Ã Â¤â€š Ã Â¤Â¹Ã Â¥Ë†Ã Â¥Â¤';

  @override
  String get offlineMode => 'Ã Â¤â€˜Ã Â¤Â«Ã Â¤Â¼Ã Â¤Â²Ã Â¤Â¾Ã Â¤â€¡Ã Â¤Â¨ Ã Â¤Â®Ã Â¥â€¹Ã Â¤Â¡';

  @override
  String get syncPending => 'Ã Â¤Â¸Ã Â¤Â¿Ã Â¤â€šÃ Â¤â€¢ Ã Â¤Â¹Ã Â¥â€¹Ã Â¤Â¨Ã Â¤Â¾ Ã Â¤Â¬Ã Â¤Â¾Ã Â¤â€¢Ã Â¥â‚¬ Ã Â¤Â¹Ã Â¥Ë†';

  @override
  String get syncSuccess => 'Ã Â¤Â¸Ã Â¤Â«Ã Â¤Â²Ã Â¤Â¤Ã Â¤Â¾Ã Â¤ÂªÃ Â¥â€šÃ Â¤Â°Ã Â¥ÂÃ Â¤ÂµÃ Â¤â€¢ Ã Â¤Â¸Ã Â¤Â¿Ã Â¤â€šÃ Â¤â€¢ Ã Â¤Â¹Ã Â¥ÂÃ Â¤â€ ';

  @override
  String get noInternet => 'Ã Â¤â€¡Ã Â¤â€šÃ Â¤Å¸Ã Â¤Â°Ã Â¤Â¨Ã Â¥â€¡Ã Â¤Å¸ Ã Â¤â€¢Ã Â¤Â¨Ã Â¥â€¡Ã Â¤â€¢Ã Â¥ÂÃ Â¤Â¶Ã Â¤Â¨ Ã Â¤Â¨Ã Â¤Â¹Ã Â¥â‚¬Ã Â¤â€š Ã Â¤Â¹Ã Â¥Ë†';

  @override
  String get login => 'Ã Â¤Â²Ã Â¥â€°Ã Â¤â€” Ã Â¤â€¡Ã Â¤Â¨ Ã Â¤â€¢Ã Â¤Â°Ã Â¥â€¡Ã Â¤â€š';

  @override
  String get logout => 'Ã Â¤Â²Ã Â¥â€°Ã Â¤â€” Ã Â¤â€ Ã Â¤â€°Ã Â¤Å¸ Ã Â¤â€¢Ã Â¤Â°Ã Â¥â€¡Ã Â¤â€š';

  @override
  String get phoneNumber => 'Ã Â¤Â«Ã Â¤Â¼Ã Â¥â€¹Ã Â¤Â¨ Ã Â¤Â¨Ã Â¤â€šÃ Â¤Â¬Ã Â¤Â°';

  @override
  String get verifyOtp => 'Ã Â¤â€œÃ Â¤Å¸Ã Â¥â‚¬Ã Â¤ÂªÃ Â¥â‚¬ Ã Â¤Â¸Ã Â¤Â¤Ã Â¥ÂÃ Â¤Â¯Ã Â¤Â¾Ã Â¤ÂªÃ Â¤Â¿Ã Â¤Â¤ Ã Â¤â€¢Ã Â¤Â°Ã Â¥â€¡Ã Â¤â€š';

  @override
  String get enterOtp => 'Ã Â¤â€œÃ Â¤Å¸Ã Â¥â‚¬Ã Â¤ÂªÃ Â¥â‚¬ Ã Â¤Â¦Ã Â¤Â°Ã Â¥ÂÃ Â¤Å“ Ã Â¤â€¢Ã Â¤Â°Ã Â¥â€¡Ã Â¤â€š';

  @override
  String get resendOtp => 'Ã Â¤â€œÃ Â¤Å¸Ã Â¥â‚¬Ã Â¤ÂªÃ Â¥â‚¬ Ã Â¤ÂªÃ Â¥ÂÃ Â¤Â¨Ã Â¤Æ’ Ã Â¤Â­Ã Â¥â€¡Ã Â¤Å“Ã Â¥â€¡Ã Â¤â€š';

  @override
  String get welcomeTitle => 'Ã Â¤Â«Ã Â¤Â¿Ã Â¤Å¸Ã Â¤â€¢Ã Â¤Â°Ã Â¥ÂÃ Â¤Â®Ã Â¤Â¾ Ã Â¤Â®Ã Â¥â€¡Ã Â¤â€š Ã Â¤â€ Ã Â¤ÂªÃ Â¤â€¢Ã Â¤Â¾ Ã Â¤Â¸Ã Â¥ÂÃ Â¤ÂµÃ Â¤Â¾Ã Â¤â€”Ã Â¤Â¤ Ã Â¤Â¹Ã Â¥Ë†';

  @override
  String get welcomeSubtitle =>
      'Ã Â¤â€ Ã Â¤ÂªÃ Â¤â€¢Ã Â¤Â¾ Ã Â¤Â¸Ã Â¤Â®Ã Â¤â€”Ã Â¥ÂÃ Â¤Â°, Ã Â¤Â­Ã Â¤Â¾Ã Â¤Â°Ã Â¤Â¤-Ã Â¤ÂªÃ Â¥ÂÃ Â¤Â°Ã Â¤Â¥Ã Â¤Â® Ã Â¤Â¬Ã Â¥ÂÃ Â¤Â¦Ã Â¥ÂÃ Â¤Â§Ã Â¤Â¿Ã Â¤Â®Ã Â¤Â¾Ã Â¤Â¨ Ã Â¤Â¸Ã Â¥ÂÃ Â¤ÂµÃ Â¤Â¾Ã Â¤Â¸Ã Â¥ÂÃ Â¤Â¥Ã Â¥ÂÃ Â¤Â¯ Ã Â¤â€˜Ã Â¤ÂªÃ Â¤Â°Ã Â¥â€¡Ã Â¤Å¸Ã Â¤Â¿Ã Â¤â€šÃ Â¤â€” Ã Â¤Â¸Ã Â¤Â¿Ã Â¤Â¸Ã Â¥ÂÃ Â¤Å¸Ã Â¤Â®Ã Â¥Â¤';

  @override
  String get aiCoach => 'Ã Â¤Â«Ã Â¤Â¿Ã Â¤Å¸Ã Â¤â€¢Ã Â¤Â°Ã Â¥ÂÃ Â¤Â®Ã Â¤Â¾ Ã Â¤ÂÃ Â¤â€ Ã Â¤Ë† Ã Â¤â€¢Ã Â¥â€¹Ã Â¤Å¡';

  @override
  String get aiCoachHint =>
      'Ã Â¤Â­Ã Â¥â€¹Ã Â¤Å“Ã Â¤Â¨, Ã Â¤ÂµÃ Â¥ÂÃ Â¤Â¯Ã Â¤Â¾Ã Â¤Â¯Ã Â¤Â¾Ã Â¤Â® Ã Â¤Â¯Ã Â¤Â¾ Ã Â¤Â¸Ã Â¥ÂÃ Â¤ÂµÃ Â¤Â¾Ã Â¤Â¸Ã Â¥ÂÃ Â¤Â¥Ã Â¥ÂÃ Â¤Â¯ Ã Â¤â€ Ã Â¤â€šÃ Â¤â€¢Ã Â¤Â¡Ã Â¤Â¼Ã Â¥â€¹Ã Â¤â€š Ã Â¤â€¢Ã Â¥â€¡ Ã Â¤Â¬Ã Â¤Â¾Ã Â¤Â°Ã Â¥â€¡ Ã Â¤Â®Ã Â¥â€¡Ã Â¤â€š Ã Â¤ÂªÃ Â¥â€šÃ Â¤â€ºÃ Â¥â€¡Ã Â¤â€š...';

  @override
  String get aiDisclaimer =>
      'Ã Â¤Â«Ã Â¤Â¿Ã Â¤Å¸Ã Â¤â€¢Ã Â¤Â°Ã Â¥ÂÃ Â¤Â®Ã Â¤Â¾ Ã Â¤Å“Ã Â¥â‚¬Ã Â¤ÂµÃ Â¤Â¨Ã Â¤Â¶Ã Â¥Ë†Ã Â¤Â²Ã Â¥â‚¬ Ã Â¤â€Ã Â¤Â° Ã Â¤â€¢Ã Â¤Â²Ã Â¥ÂÃ Â¤Â¯Ã Â¤Â¾Ã Â¤Â£ Ã Â¤Â®Ã Â¤Â¾Ã Â¤Â°Ã Â¥ÂÃ Â¤â€”Ã Â¤Â¦Ã Â¤Â°Ã Â¥ÂÃ Â¤Â¶Ã Â¤Â¨ Ã Â¤ÂªÃ Â¥ÂÃ Â¤Â°Ã Â¤Â¦Ã Â¤Â¾Ã Â¤Â¨ Ã Â¤â€¢Ã Â¤Â°Ã Â¤Â¤Ã Â¤Â¾ Ã Â¤Â¹Ã Â¥Ë†, Ã Â¤Å¡Ã Â¤Â¿Ã Â¤â€¢Ã Â¤Â¿Ã Â¤Â¤Ã Â¥ÂÃ Â¤Â¸Ã Â¥â‚¬Ã Â¤Â¯ Ã Â¤Â¨Ã Â¤Â¿Ã Â¤Â¦Ã Â¤Â¾Ã Â¤Â¨ Ã Â¤Â¨Ã Â¤Â¹Ã Â¥â‚¬Ã Â¤â€šÃ Â¥Â¤';
}

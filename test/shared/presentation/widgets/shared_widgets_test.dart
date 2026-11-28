import 'package:fitkarma/core/localization/app_language.dart';
import 'package:fitkarma/core/localization/app_strings.dart';
import 'package:fitkarma/shared/presentation/theme/app_spacing.dart';
import 'package:fitkarma/shared/presentation/theme/app_theme.dart';
import 'package:fitkarma/shared/presentation/widgets/widgets.dart';
import 'package:material_ui/material_ui.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';

Widget _wrapTestWidget(Widget child, {Locale locale = const Locale('en')}) {
  return MaterialApp(
    theme: AppTheme.darkTheme,
    locale: locale,
    supportedLocales: AppLanguage.supportedLocales,
    localizationsDelegates: const [
      AppStrings.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    home: child,
  );
}

void main() {
  group('AppTopBar Tests', () {
    testWidgets('renders title, subtitle, actions, and back button', (
      WidgetTester tester,
    ) async {
      var backTapped = false;
      var actionTapped = false;

      await tester.pumpWidget(
        _wrapTestWidget(
          Scaffold(
            appBar: AppTopBar(
              title: 'Nutrition Tracker',
              subtitle: 'Today Ã¢â‚¬Â¢ 16:8 Fasting Active',
              showBackButton: true,
              onBack: () => backTapped = true,
              actions: [
                IconButton(
                  icon: const Icon(Icons.settings),
                  onPressed: () => actionTapped = true,
                ),
              ],
            ),
            body: const SizedBox(),
          ),
        ),
      );

      expect(find.text('Nutrition Tracker'), findsOneWidget);
      expect(find.text('Today Ã¢â‚¬Â¢ 16:8 Fasting Active'), findsOneWidget);
      expect(find.byIcon(Icons.arrow_back_ios_new_rounded), findsOneWidget);
      expect(find.byIcon(Icons.settings), findsOneWidget);

      await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
      expect(backTapped, isTrue);

      await tester.tap(find.byIcon(Icons.settings));
      expect(actionTapped, isTrue);
    });
  });

  group('AppBottomNavShell Tests', () {
    testWidgets(
      'renders all 5 primary navigation tabs and invokes onTap with index',
      (WidgetTester tester) async {
        int? tappedIndex;

        await tester.pumpWidget(
          _wrapTestWidget(
            Scaffold(
              bottomNavigationBar: AppBottomNavShell(
                currentIndex: 0,
                onTap: (index) => tappedIndex = index,
              ),
              body: const SizedBox(),
            ),
          ),
        );

        // Verify default tabs localized in English
        expect(find.text('Dashboard'), findsOneWidget);
        expect(find.text('Nutrition'), findsOneWidget);
        expect(find.text('Health Tracking'), findsOneWidget);
        expect(find.text('Family'), findsOneWidget);
        expect(find.text('Profile'), findsOneWidget);

        // Tap on Nutrition (index 1)
        await tester.tap(find.text('Nutrition'));
        expect(tappedIndex, 1);

        // Tap on Family (index 3)
        await tester.tap(find.text('Family'));
        expect(tappedIndex, 3);
      },
    );
  });

  group('AppScaffold Tests', () {
    testWidgets(
      'renders body and displays offline banner when isOffline is true',
      (WidgetTester tester) async {
        var retryTapped = false;

        await tester.pumpWidget(
          _wrapTestWidget(
            AppScaffold(
              isOffline: true,
              pendingSyncCount: 3,
              onOfflineRetry: () => retryTapped = true,
              appBar: const AppTopBar(title: 'Offline Dashboard'),
              body: const Center(child: Text('Main Content Area')),
            ),
          ),
        );

        expect(find.text('Offline Dashboard'), findsOneWidget);
        expect(find.text('Main Content Area'), findsOneWidget);
        expect(find.byType(AppOfflineBanner), findsOneWidget);
        expect(
          find.text('Offline Mode Ã¢â‚¬Â¢ Changes pending sync (3)'),
          findsOneWidget,
        );

        // Tap retry on the offline banner
        await tester.tap(find.text('Retry'));
        expect(retryTapped, isTrue);
      },
    );
  });

  group('AppSectionHeader Tests', () {
    testWidgets('renders header, leading icon, and triggers action callback', (
      WidgetTester tester,
    ) async {
      var actionFired = false;

      await tester.pumpWidget(
        _wrapTestWidget(
          Scaffold(
            body: AppSectionHeader(
              title: 'Daily Biomarkers',
              subtitle: 'Continuous glucose & resting heart rate',
              leadingIcon: Icons.monitor_heart_outlined,
              actionLabel: 'See Trends',
              onAction: () => actionFired = true,
            ),
          ),
        ),
      );

      expect(find.text('Daily Biomarkers'), findsOneWidget);
      expect(
        find.text('Continuous glucose & resting heart rate'),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.monitor_heart_outlined), findsOneWidget);
      expect(find.text('See Trends'), findsOneWidget);

      await tester.tap(find.text('See Trends'));
      expect(actionFired, isTrue);
    });
  });

  group('AppMetricCard Tests', () {
    testWidgets('renders metric card with progress, delta, and status', (
      WidgetTester tester,
    ) async {
      var cardTapped = false;

      await tester.pumpWidget(
        _wrapTestWidget(
          Scaffold(
            body: AppMetricCard(
              title: 'Active Calories',
              value: '1,850',
              unit: 'kcal',
              target: 'Goal: 2,200',
              progress: 0.84,
              icon: Icons.local_fire_department,
              deltaText: '+240 kcal vs yesterday',
              isDeltaPositive: true,
              onTap: () => cardTapped = true,
              statusBadge: Container(
                key: const Key('status_badge'),
                child: const Text('Optimal'),
              ),
            ),
          ),
        ),
      );

      expect(find.text('Active Calories'), findsOneWidget);
      expect(find.text('1,850'), findsOneWidget);
      expect(find.text('kcal'), findsOneWidget);
      expect(find.text('Goal: 2,200'), findsOneWidget);
      expect(find.text('+240 kcal vs yesterday'), findsOneWidget);
      expect(find.byKey(const Key('status_badge')), findsOneWidget);

      await tester.tap(find.byType(AppMetricCard));
      expect(cardTapped, isTrue);
    });
  });

  group('Action Buttons Tests', () {
    testWidgets(
      'SecondaryButton renders with min 48dp height and handles tap',
      (WidgetTester tester) async {
        var tapped = false;

        await tester.pumpWidget(
          _wrapTestWidget(
            Scaffold(
              body: SecondaryButton(
                label: 'View History',
                icon: const Icon(Icons.history),
                onPressed: () => tapped = true,
              ),
            ),
          ),
        );

        final buttonFinder = find.byType(SecondaryButton);
        final renderBox = tester.renderObject<RenderBox>(buttonFinder);
        expect(
          renderBox.size.height,
          greaterThanOrEqualTo(AppSpacing.minTouchTarget),
        );

        await tester.tap(buttonFinder);
        expect(tapped, isTrue);
      },
    );

    testWidgets('OutlineButton renders with border and handles tap', (
      WidgetTester tester,
    ) async {
      var tapped = false;

      await tester.pumpWidget(
        _wrapTestWidget(
          Scaffold(
            body: OutlineButton(
              label: 'Discard Changes',
              onPressed: () => tapped = true,
            ),
          ),
        ),
      );

      await tester.tap(find.text('Discard Changes'));
      expect(tapped, isTrue);
    });

    testWidgets('AppIconButton enforces 48dp touch target bounds', (
      WidgetTester tester,
    ) async {
      var tapped = false;

      await tester.pumpWidget(
        _wrapTestWidget(
          Scaffold(
            body: Center(
              child: AppIconButton(
                icon: Icons.share,
                tooltip: 'Share Card',
                onPressed: () => tapped = true,
              ),
            ),
          ),
        ),
      );

      final iconButtonFinder = find.byType(AppIconButton);
      final renderBox = tester.renderObject<RenderBox>(iconButtonFinder);
      expect(
        renderBox.size.width,
        greaterThanOrEqualTo(AppSpacing.minTouchTarget),
      );
      expect(
        renderBox.size.height,
        greaterThanOrEqualTo(AppSpacing.minTouchTarget),
      );

      await tester.tap(iconButtonFinder);
      expect(tapped, isTrue);
    });
  });

  group('AppSnackbar & Toast Tests', () {
    testWidgets(
      'AppSnackbar displays floating snackbars with respective icons',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          _wrapTestWidget(
            Scaffold(
              body: Builder(
                builder: (context) {
                  return ElevatedButton(
                    onPressed: () {
                      AppSnackbar.showSuccess(
                        context,
                        'Meal logged successfully!',
                      );
                    },
                    child: const Text('Show Success'),
                  );
                },
              ),
            ),
          ),
        );

        await tester.tap(find.text('Show Success'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        expect(find.text('Meal logged successfully!'), findsOneWidget);
        expect(find.byIcon(Icons.check_circle_outline_rounded), findsOneWidget);
      },
    );
  });

  group('AppSkeleton Tests', () {
    testWidgets(
      'AppSkeleton, AppSkeletonCard, and AppSkeletonText mount cleanly',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          _wrapTestWidget(
            const Scaffold(
              body: Column(
                children: [
                  AppSkeleton(width: 80, height: 20),
                  AppSkeletonCard(),
                  AppSkeletonText(lines: 3),
                ],
              ),
            ),
          ),
        );

        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        expect(tester.takeException(), isNull);
        expect(find.byType(AppSkeletonCard), findsOneWidget);
        expect(find.byType(AppSkeletonText), findsOneWidget);
      },
    );
  });

  group('Dialog Tests', () {
    testWidgets('AppConfirmationDialog returns user confirmation result', (
      WidgetTester tester,
    ) async {
      bool? dialogResult;

      await tester.pumpWidget(
        _wrapTestWidget(
          Scaffold(
            body: Builder(
              builder: (context) {
                return ElevatedButton(
                  onPressed: () async {
                    dialogResult = await AppConfirmationDialog.show(
                      context,
                      title: 'Delete Meal Log?',
                      message: 'This action cannot be undone.',
                      confirmLabel: 'Delete',
                      isDestructive: true,
                    );
                  },
                  child: const Text('Open Dialog'),
                );
              },
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Dialog'));
      await tester.pumpAndSettle();

      expect(find.text('Delete Meal Log?'), findsOneWidget);
      expect(find.text('This action cannot be undone.'), findsOneWidget);

      // Tap Confirm
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();

      expect(dialogResult, isTrue);
    });

    testWidgets(
      'AppConsentDialog renders data points and returns true on consent',
      (WidgetTester tester) async {
        bool? consentResult;

        await tester.pumpWidget(
          _wrapTestWidget(
            Scaffold(
              body: Builder(
                builder: (context) {
                  return ElevatedButton(
                    onPressed: () async {
                      consentResult = await AppConsentDialog.show(
                        context,
                        title: 'Health Data Access',
                        purposeDescription: 'FitKarma uses your biometric data to personalize coaching.',
                        dataPoints: [
                          'Continuous glucose monitor readings',
                          'Resting heart rate & HRV',
                          'WhatsApp voice note transcripts',
                        ],
                      );
                    },
                    child: const Text('Open Consent'),
                  );
                },
              ),
            ),
          ),
        );

        await tester.tap(find.text('Open Consent'));
        await tester.pumpAndSettle();

        expect(find.text('Health Data Access'), findsOneWidget);
        expect(
          find.text('Continuous glucose monitor readings'),
          findsOneWidget,
        );

        // Tap Consent
        await tester.tap(find.text('I Consent'));
        await tester.pumpAndSettle();

        expect(consentResult, isTrue);
      },
    );
  });

  group('AppErrorPanel Tests', () {
    testWidgets('renders inline error with taxonomy code and retry callback', (
      WidgetTester tester,
    ) async {
      var retryCalled = false;

      await tester.pumpWidget(
        _wrapTestWidget(
          Scaffold(
            body: AppErrorPanel(
              title: 'Sync Conflict',
              message: 'Local changes diverge from remote version.',
              errorCode: 'FK-5001',
              onRetry: () => retryCalled = true,
              retryLabel: 'Resolve Conflict',
            ),
          ),
        ),
      );

      expect(find.text('Sync Conflict'), findsOneWidget);
      expect(
        find.text('Local changes diverge from remote version.'),
        findsOneWidget,
      );
      expect(find.text('FK-5001'), findsOneWidget);
      expect(find.text('Resolve Conflict'), findsOneWidget);

      await tester.tap(find.text('Resolve Conflict'));
      expect(retryCalled, isTrue);
    });
  });
}

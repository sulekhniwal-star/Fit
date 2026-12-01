import 'package:fitkarma/shared/presentation/theme/app_colors.dart';
import 'package:fitkarma/shared/presentation/widgets/app_offline_indicator.dart';
import 'package:fitkarma/shared/presentation/widgets/offline_indicator_banner.dart';
import 'package:material_ui/material_ui.dart';

/// Central theme-aware and offline-aware Scaffold wrapper for FitKarma screens.
class AppScaffold extends StatelessWidget {
  const AppScaffold({
    super.key,
    required this.body,
    this.appBar,
    this.bottomNavigationBar,
    this.floatingActionButton,
    this.floatingActionButtonLocation,
    this.backgroundColor,
    this.isOffline = false,
    this.pendingSyncCount,
    this.onOfflineRetry,
    this.autoSyncBanner = false,
    this.safeArea = true,
  });

  final Widget body;
  final PreferredSizeWidget? appBar;
  final Widget? bottomNavigationBar;
  final Widget? floatingActionButton;
  final FloatingActionButtonLocation? floatingActionButtonLocation;
  final Color? backgroundColor;
  final bool isOffline;
  final int? pendingSyncCount;
  final VoidCallback? onOfflineRetry;
  final bool autoSyncBanner;
  final bool safeArea;

  @override
  Widget build(BuildContext context) {
    Widget content = body;
    if (safeArea) {
      content = SafeArea(child: content);
    }

    final columnChildren = <Widget>[
      if (autoSyncBanner)
        OfflineIndicatorBanner.connected()
      else if (isOffline ||
          (pendingSyncCount != null && pendingSyncCount! > 0)) ...[
        AppOfflineBanner(
          isOffline: isOffline,
          pendingSyncCount: pendingSyncCount,
          onRetry: onOfflineRetry,
        ),
      ],
      Expanded(child: content),
    ];

    return Scaffold(
      backgroundColor: backgroundColor ?? AppColors.background,
      appBar: appBar,
      body: Column(children: columnChildren),
      bottomNavigationBar: bottomNavigationBar,
      floatingActionButton: floatingActionButton,
      floatingActionButtonLocation: floatingActionButtonLocation,
    );
  }
}

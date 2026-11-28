/// Abstraction for requesting OS notification and health-aggregator permissions
/// during onboarding without coupling UI to native plugins.
abstract interface class OnboardingPermissionsGateway {
  Future<bool> requestNotificationPermission();
  Future<bool> requestHealthPermission();
}

/// Default mock/safe implementation for tests and pre-integration environments.
class MockOnboardingPermissionsGateway
    implements OnboardingPermissionsGateway {
  bool notificationResult;
  bool healthResult;

  MockOnboardingPermissionsGateway({
    this.notificationResult = true,
    this.healthResult = true,
  });

  @override
  Future<bool> requestNotificationPermission() async => notificationResult;

  @override
  Future<bool> requestHealthPermission() async => healthResult;
}

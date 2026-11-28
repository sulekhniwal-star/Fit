import 'dart:async';

import 'package:fitkarma/core/providers/app_providers.dart';
import 'package:fitkarma/core/supabase/supabase_auth_gateway.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/legacy.dart';

enum AuthNavStatus { unauthenticated, authenticated }

class AuthNavNotifier extends ChangeNotifier {
  AuthNavStatus _status;
  StreamSubscription<AuthSessionSnapshot>? _sessionSub;

  AuthNavNotifier({SupabaseAuthGateway? gateway})
    : _status = (gateway?.isAuthenticated ?? false)
          ? AuthNavStatus.authenticated
          : AuthNavStatus.unauthenticated {
    if (gateway != null) {
      _sessionSub = gateway.onSessionChange.listen((session) {
        if (session.isAuthenticated) {
          setAuthenticated();
        } else {
          setUnauthenticated();
        }
      });
    }
  }

  AuthNavStatus get status => _status;
  bool get isAuthenticated => _status == AuthNavStatus.authenticated;

  void setAuthenticated() {
    if (_status != AuthNavStatus.authenticated) {
      _status = AuthNavStatus.authenticated;
      notifyListeners();
    }
  }

  void setUnauthenticated() {
    if (_status != AuthNavStatus.unauthenticated) {
      _status = AuthNavStatus.unauthenticated;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _sessionSub?.cancel();
    super.dispose();
  }
}

/// Provider managing application authentication navigation status,
/// synchronized with persisted [SupabaseAuthGateway] sessions.
final authNavNotifierProvider = ChangeNotifierProvider<AuthNavNotifier>((ref) {
  final gateway = ref.watch(supabaseAuthGatewayProvider);
  return AuthNavNotifier(gateway: gateway);
});

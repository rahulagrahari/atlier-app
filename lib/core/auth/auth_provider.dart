import 'package:flutter/foundation.dart';
import 'clerk_service.dart';

class AuthProvider extends ChangeNotifier {
  final ClerkService _clerk;

  String? _token;
  bool _isInitialized = false;
  bool _isLoading = false;
  String? _error;

  AuthProvider(this._clerk);

  bool get isSignedIn => _token != null;
  bool get isInitialized => _isInitialized;
  bool get isLoading => _isLoading;
  String? get error => _error;
  String? get token => _token;

  Future<void> initialize() async {
    _token = await _clerk.getStoredToken();
    _isInitialized = true;
    notifyListeners();
  }

  Future<bool> signInWithOAuth(String strategy) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      String? token = await _clerk.startOAuthFlow(strategy);

      // Fallback: last_active_token was absent at session creation time — fetch it directly
      if (token == null) {
        final sessionId = await _clerk.getStoredSessionId();
        if (sessionId != null) {
          token = await _clerk.fetchSessionToken(sessionId);
        }
      }

      if (token == null) throw Exception('No session returned from Clerk.');
      _token = token;
      return true;
    } catch (e) {
      _error = e.toString();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> signOut() async {
    await _clerk.signOut();
    _token = null;
    notifyListeners();
  }
}

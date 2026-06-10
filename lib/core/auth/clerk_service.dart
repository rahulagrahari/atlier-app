import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_web_auth_2/flutter_web_auth_2.dart';

import '../constants.dart';

class ClerkService {
  static const _tokenKey = 'clerk_jwt';
  static const _rotatingTokenKey = 'clerk_rotating_token';
  static const _sessionIdKey = 'clerk_session_id';

  final _storage = const FlutterSecureStorage();
  final _dio = Dio(BaseOptions(
    baseUrl: AppConstants.clerkFrontendApiUrl,
    contentType: 'application/x-www-form-urlencoded',
    connectTimeout: const Duration(seconds: 15),
    receiveTimeout: const Duration(seconds: 15),
  ));

  Future<String?> getStoredSessionId() => _storage.read(key: _sessionIdKey);

  // Returns stored token if valid, refreshes if expired, null if not signed in
  Future<String?> getStoredToken() async {
    final token = await _storage.read(key: _tokenKey);
    if (token == null) return null;
    if (!_isTokenExpired(token)) return token;
    return _refreshToken();
  }

  bool _isTokenExpired(String jwt) {
    try {
      final parts = jwt.split('.');
      if (parts.length != 3) return true;
      String payload = parts[1];
      final padded = payload.padRight((payload.length + 3) & ~3, '=');
      final decoded = utf8.decode(base64Url.decode(padded));
      final map = json.decode(decoded) as Map<String, dynamic>;
      final exp = map['exp'] as int?;
      if (exp == null) return false;
      return DateTime.now().millisecondsSinceEpoch ~/ 1000 > exp - 30;
    } catch (_) {
      return true;
    }
  }

  Future<String?> _refreshToken() async {
    try {
      final rotatingToken = await _storage.read(key: _rotatingTokenKey);
      if (rotatingToken == null) return null;
      final response = await _dio.patch(
        '/v1/client',
        data: 'rotating_token=${Uri.encodeComponent(rotatingToken)}',
      );
      return _extractAndStoreSession(response.data as Map<String, dynamic>);
    } catch (e) {
      debugPrint('Token refresh failed: $e');
      await clearSession();
      return null;
    }
  }

  // Initiates OAuth flow with the given Clerk strategy (e.g. 'oauth_google')
  Future<String?> startOAuthFlow(String strategy) async {
    // 1. Create sign-in attempt via Clerk FAPI.
    // Clerk returns a client JWT in the Authorization response header — this JWT
    // identifies OUR client. We must carry it through all subsequent calls so
    // the OAuth session (which Clerk ties to this client) is retrievable.
    final signInRes = await _dio.post(
      '/v1/client/sign_ins',
      data: 'strategy=${Uri.encodeComponent(strategy)}'
          '&redirect_url=${Uri.encodeComponent(AppConstants.oauthCallbackUrl)}',
    );

    debugPrint('[Clerk] Sign-in response headers: ${signInRes.headers.map}');
    final clientCookie = _cookieHeader(signInRes.headers['set-cookie']);
    final clientAuthJwt = signInRes.headers['authorization']?.first;
    debugPrint('[Clerk] Sign-in Authorization header present: ${clientAuthJwt != null}');

    final signInData = signInRes.data as Map<String, dynamic>;
    final signInResponse = signInData['response'] as Map<String, dynamic>;
    final verification = signInResponse['first_factor_verification'] as Map<String, dynamic>;
    final authUrl = verification['external_verification_redirect_url'] as String;

    debugPrint('[Clerk] Opening OAuth URL for $strategy');

    // 2. Open provider URL in secure system browser, wait for callback
    final callbackUrl = await FlutterWebAuth2.authenticate(
      url: authUrl,
      callbackUrlScheme: AppConstants.oauthCallbackScheme,
      options: const FlutterWebAuth2Options(preferEphemeral: false),
    );

    debugPrint('[Clerk] OAuth callback: $callbackUrl');

    final params = Uri.parse(callbackUrl).queryParameters;
    debugPrint('[Clerk] Callback params: $params');

    final rotatingToken = params['rotating_token'];
    final rotatingTokenNonce = params['rotating_token_nonce'];
    final createdSessionId = params['created_session_id'];

    if (rotatingToken == null && rotatingTokenNonce == null) {
      throw Exception('OAuth callback missing token. Params: $params');
    }

    // 3. Determine the best JWT to use for authenticated calls.
    //    Prefer the sign-in JWT (clientAuthJwt) — it was issued when we created
    //    the sign-in, so the OAuth session belongs to that same client.
    //    Fall back to a fresh one obtained via the nonce exchange.
    String? bestJwt = clientAuthJwt;

    if (rotatingTokenNonce != null) {
      try {
        final nonceRes = await _dio.get(
          '/v1/client',
          queryParameters: {'rotating_token_nonce': rotatingTokenNonce},
          options: clientAuthJwt != null
              ? Options(headers: {'Authorization': clientAuthJwt}, validateStatus: (s) => s != null && s < 500)
              : Options(validateStatus: (s) => s != null && s < 500),
        );
        debugPrint('[Clerk] Nonce exchange status=${nonceRes.statusCode}: ${nonceRes.data}');

        // Session may already be populated in the nonce response
        final directToken = _extractAndStoreSession(nonceRes.data as Map<String, dynamic>);
        if (directToken != null) return directToken;

        // Use any fresh JWT from nonce response, or keep the sign-in one
        bestJwt = nonceRes.headers['authorization']?.first ?? bestJwt;
      } catch (e) {
        debugPrint('[Clerk] Nonce exchange error: $e');
      }
    }

    // 4. Use bestJwt to retrieve the session.
    if (bestJwt != null) {
      // 4a. Extract rotating_token and PATCH /v1/client — returns full client state
      final rotToken = _extractRotatingTokenFromJwt(bestJwt);
      debugPrint('[Clerk] Rotating token extracted: ${rotToken != null}');
      if (rotToken != null) {
        try {
          final patchRes = await _dio.patch(
            '/v1/client',
            data: 'rotating_token=${Uri.encodeComponent(rotToken)}',
            options: Options(validateStatus: (s) => s != null && s < 500),
          );
          debugPrint('[Clerk] PATCH status=${patchRes.statusCode}: ${patchRes.data}');
          final token = _extractAndStoreSession(patchRes.data as Map<String, dynamic>);
          if (token != null) return token;
        } catch (e) {
          debugPrint('[Clerk] PATCH error: $e');
        }
      }

      // 4b. GET /v1/client with Authorization Bearer
      try {
        final getRes = await _dio.get(
          '/v1/client',
          options: Options(
            headers: {'Authorization': bestJwt},
            validateStatus: (s) => s != null && s < 500,
          ),
        );
        debugPrint('[Clerk] GET /v1/client (Bearer) status=${getRes.statusCode}: ${getRes.data}');
        final token = _extractAndStoreSession(getRes.data as Map<String, dynamic>);
        if (token != null) return token;
      } catch (e) {
        debugPrint('[Clerk] GET Bearer error: $e');
      }

      // 4c. POST sessions/{id}/tokens — direct JWT fetch for the known session
      if (createdSessionId != null) {
        try {
          final tokRes = await _dio.post(
            '/v1/client/sessions/$createdSessionId/tokens',
            options: Options(
              headers: {'Authorization': bestJwt},
              validateStatus: (s) => s != null && s < 500,
            ),
          );
          debugPrint('[Clerk] sessions/tokens status=${tokRes.statusCode}: ${tokRes.data}');
          final data = tokRes.data as Map<String, dynamic>;
          final jwt = (data['jwt'] ?? (data['response'] as Map?)?['jwt']) as String?;
          if (jwt != null) {
            await _storage.write(key: _tokenKey, value: jwt);
            await _storage.write(key: _sessionIdKey, value: createdSessionId);
            return jwt;
          }
        } catch (e) {
          debugPrint('[Clerk] sessions/tokens error: $e');
        }
      }
    }

    // 5. Legacy rotating_token path (older Clerk versions)
    if (rotatingToken != null) {
      final patchRes = await _dio.patch(
        '/v1/client',
        data: 'rotating_token=${Uri.encodeComponent(rotatingToken)}',
      );
      debugPrint('[Clerk] PATCH /v1/client: ${patchRes.data}');
      return _extractAndStoreSession(patchRes.data as Map<String, dynamic>);
    }

    if (createdSessionId != null) {
      await _storage.write(key: _sessionIdKey, value: createdSessionId);
    }
    return null;
  }

  // Decodes the Clerk client JWT (Authorization header) and returns rotating_token
  String? _extractRotatingTokenFromJwt(String jwt) {
    try {
      final parts = jwt.split('.');
      if (parts.length != 3) return null;
      final payload = parts[1];
      final padded = payload.padRight((payload.length + 3) & ~3, '=');
      final decoded = utf8.decode(base64Url.decode(padded));
      final map = json.decode(decoded) as Map<String, dynamic>;
      return map['rotating_token'] as String?;
    } catch (e) {
      debugPrint('[Clerk] JWT decode failed: $e');
      return null;
    }
  }

  String? _cookieHeader(List<String>? setCookieValues) {
    if (setCookieValues == null || setCookieValues.isEmpty) return null;
    return setCookieValues.map((v) => v.split(';').first.trim()).join('; ');
  }

  String? _extractAndStoreSession(Map<String, dynamic> data) {
    debugPrint('[Clerk] Raw response keys: ${data.keys.toList()}');

    // Clerk FAPI wraps everything under "response"
    final clientData = (data['response'] ?? data) as Map<String, dynamic>;
    debugPrint('[Clerk] Client data keys: ${clientData.keys.toList()}');

    final sessions = clientData['sessions'] as List?;
    if (sessions == null || sessions.isEmpty) {
      debugPrint('[Clerk] No sessions in response');
      return null;
    }

    debugPrint('[Clerk] Found ${sessions.length} session(s)');
    final session = sessions.first as Map<String, dynamic>;
    debugPrint('[Clerk] Session status: ${session['status']}');

    if (session['status'] != 'active') {
      debugPrint('[Clerk] Session not active: ${session['status']}');
      return null;
    }

    final lastToken = session['last_active_token'] as Map<String, dynamic>?;
    final jwt = lastToken?['jwt'] as String?;

    if (jwt == null) {
      // last_active_token can be null right after creation — fetch it explicitly
      debugPrint('[Clerk] last_active_token missing, will fetch token from sessions endpoint');
      final sessionId = session['id'] as String?;
      if (sessionId != null) {
        _storage.write(key: _sessionIdKey, value: sessionId);
        final rotKey = clientData['rotation_key'] as String?;
        if (rotKey != null) _storage.write(key: _rotatingTokenKey, value: rotKey);
      }
      return null;
    }

    final sessionId = session['id'] as String?;
    final newRotatingToken = clientData['rotation_key'] as String?;

    _storage.write(key: _tokenKey, value: jwt);
    if (sessionId != null) _storage.write(key: _sessionIdKey, value: sessionId);
    if (newRotatingToken != null) _storage.write(key: _rotatingTokenKey, value: newRotatingToken);

    return jwt;
  }

  // Fetch a fresh JWT for an already-created session (used when last_active_token is absent)
  Future<String?> fetchSessionToken(String sessionId) async {
    try {
      final res = await _dio.post(
        '/v1/client/sessions/$sessionId/tokens',
      );
      final data = res.data as Map<String, dynamic>;
      final jwt = (data['jwt'] ?? (data['response'] as Map?)?['jwt']) as String?;
      if (jwt != null) await _storage.write(key: _tokenKey, value: jwt);
      return jwt;
    } catch (e) {
      debugPrint('[Clerk] fetchSessionToken failed: $e');
      return null;
    }
  }

  Future<void> signOut() async {
    try {
      final sessionId = await _storage.read(key: _sessionIdKey);
      if (sessionId != null) {
        await _dio.delete('/v1/client/sessions/$sessionId/revoke');
      }
    } catch (_) {}
    await clearSession();
  }

  Future<void> clearSession() async {
    await Future.wait([
      _storage.delete(key: _tokenKey),
      _storage.delete(key: _rotatingTokenKey),
      _storage.delete(key: _sessionIdKey),
    ]);
  }
}

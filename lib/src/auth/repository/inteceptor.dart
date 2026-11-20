import 'dart:async';
import 'dart:convert';

import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:smacredit/src/services/analytics_service.dart';
import 'package:flutter/foundation.dart';
import 'package:global_configuration/global_configuration.dart';
import 'package:http/http.dart' as http;
import 'package:smacredit/src/auth/controller/shared_preferences_helper.dart';
import 'package:smacredit/src/models/UserModel.dart';
import 'package:smacredit/src/repositories/user_repository.dart';

class RetryClient extends http.BaseClient {
  final http.Client _inner;
  final String renewUrl =
      '${GlobalConfiguration().getValue('api_base_url')}/auth/renew-token';

  /// Shared across all RetryClient instances so concurrent 401s from different
  /// clients all wait on the same in-flight renewal rather than each firing one.
  static Completer<String?>? _renewalCompleter;

  /// The token value whose renewal already failed. Any subsequent 401 carrying
  /// this same token skips renewal entirely — the token is unrecoverable.
  /// Cleared when a fresh token is successfully issued.
  static String? _lastFailedToken;

  RetryClient(this._inner);

  // Helper method to safely renew and update the token
  Future<UserModel?> _renewToken(String token) async {
    final response = await _inner.post(
      Uri.parse(renewUrl),
      headers: {
        // Send the old token for verification/renewal
        'Authorization': 'Bearer ${token}',
        'Content-Type': 'application/json',
      },
    );

    if (response.statusCode == 200) {
      final jsonResponse = jsonDecode(response.body);
      final UserModel? user = UserModel.fromJson(jsonResponse);

      if (user != null) {
        TokenService.setToken(user.token ?? '');

        currentuser.value = user; // Update the stored token
        return user;
      }
    }

    // Handle renewal failure (e.g., redirect to login)
    // TokenStorage.token = null;
    if (kDebugMode) {
      print('Failed to renew token. User must re-login.');
    }
    return null;
  }

  // Helper method to clone a request (handles both Request and MultipartRequest)
  http.BaseRequest _cloneRequest(http.BaseRequest original, String newToken) {
    // 1. Update the Authorization header in the new request's headers
    final Map<String, String> newHeaders = Map.from(original.headers);
    newHeaders['Authorization'] = 'Bearer $newToken';

    // 2. Handle cloning based on type
    if (original is http.MultipartRequest) {
      // For MultipartRequest, we must create a brand new instance
      final http.MultipartRequest newRequest = http.MultipartRequest(
        original.method,
        original.url,
      );

      // Copy fields and files
      newRequest.fields.addAll(original.fields);
      newRequest.files.addAll(
        original.files,
      ); // Files are StreamedBody objects, safe to reuse
      newRequest.headers.addAll(newHeaders);

      return newRequest;
    } else if (original is http.Request) {
      // For standard Request, we use the original logic
      final http.Request newRequest = http.Request(
        original.method,
        original.url,
      );
      newRequest.bodyBytes = original.bodyBytes;
      newRequest.headers.addAll(newHeaders);
      return newRequest;
    }

    // Fallback for other request types (unlikely but safe)
    final http.Request newRequest = http.Request(original.method, original.url);
    newRequest.headers.addAll(newHeaders);
    return newRequest;
  }

  void _attachCrashlyticsUser() {
    final user = currentuser.value.user;
    if (user != null) {
      FirebaseCrashlytics.instance.setUserIdentifier('${user.id}');
      FirebaseCrashlytics.instance.setCustomKey('email', user.email ?? '');
      FirebaseCrashlytics.instance.setCustomKey('name', '${user.name ?? ''} ${user.lastname ?? ''}'.trim());
      FirebaseCrashlytics.instance.setCustomKey('user_type', user.userType ?? '');
      AnalyticsService.instance.setUser(id: user.id ?? 0, userType: user.userType ?? '');
    } else {
      FirebaseCrashlytics.instance.setUserIdentifier('');
      AnalyticsService.instance.clearUser();
    }
  }

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    _attachCrashlyticsUser();
    // 1. Send the original request.
    var response = await _inner.send(request);

    // 2. Only intercept 401 / 403 when a user is logged in and the token has
    //    not already been proven unrenewable.
    if ((response.statusCode == 401 || response.statusCode == 403) &&
        currentuser.value.token != null &&
        currentuser.value.token != _lastFailedToken) {
      // Consume the body so the socket is freed.
      await response.stream.bytesToString();

      String? newToken;

      if (_renewalCompleter != null) {
        // Another concurrent request already started a renewal — wait for it.
        if (kDebugMode) print('[RetryClient] Renewal in progress, waiting...');
        newToken = await _renewalCompleter!.future;
      } else {
        // We are the first — own the renewal.
        _renewalCompleter = Completer<String?>();
        final tokenBeforeRenewal = currentuser.value.token ?? '';
        if (kDebugMode) print('[RetryClient] Token expired. Renewing...');
        try {
          final UserModel? user = await _renewToken(tokenBeforeRenewal);
          newToken = user?.token;
          if (newToken != null) {
            _lastFailedToken = null; // fresh token — clear the failed marker
            if (kDebugMode) print('[RetryClient] Renewal successful.');
          } else {
            _lastFailedToken = tokenBeforeRenewal; // mark as unrenewable
            if (kDebugMode) print('[RetryClient] Renewal failed — token marked unrenewable.');
          }
          _renewalCompleter!.complete(newToken);
        } catch (e) {
          if (kDebugMode) print('[RetryClient] Renewal error: $e');
          _lastFailedToken = currentuser.value.token;
          _renewalCompleter!.complete(null);
        } finally {
          _renewalCompleter = null;
        }
      }

      if (newToken != null) {
        final http.BaseRequest retried = _cloneRequest(request, newToken);
        return _inner.send(retried);
      }
    }

    return http.StreamedResponse(
      response.contentLength == null ? Stream.empty() : response.stream,
      response.statusCode,
      headers: response.headers,
      request: response.request,
      isRedirect: response.isRedirect,
      persistentConnection: response.persistentConnection,
      reasonPhrase: response.reasonPhrase,
    );
  }
}

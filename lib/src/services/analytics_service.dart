import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/foundation.dart';

class AnalyticsService {
  AnalyticsService._();
  static final AnalyticsService instance = AnalyticsService._();

  final FirebaseAnalytics _analytics = FirebaseAnalytics.instance;

  FirebaseAnalyticsObserver get observer =>
      FirebaseAnalyticsObserver(analytics: _analytics);

  // ── User ─────────────────────────────────────────────────────────────────

  Future<void> setUser({required int id, required String userType}) async {
    await _analytics.setUserId(id: '$id');
    await _analytics.setUserProperty(name: 'user_type', value: userType);
  }

  Future<void> clearUser() async {
    await _analytics.setUserId(id: null);
  }

  // ── Screen ───────────────────────────────────────────────────────────────

  Future<void> logScreen(String screenName) async {
    await _analytics.logScreenView(screenName: screenName);
  }

  // ── Content ──────────────────────────────────────────────────────────────

  Future<void> logVideoView({required int videoId, required String title}) async {
    await _analytics.logEvent(
      name: 'video_view',
      parameters: {'video_id': videoId, 'title': title},
    );
  }

  Future<void> logShortView({required int videoId, required String title}) async {
    await _analytics.logEvent(
      name: 'short_view',
      parameters: {'video_id': videoId, 'title': title},
    );
  }

  Future<void> logAudioView({required int videoId, required String title}) async {
    await _analytics.logEvent(
      name: 'audio_view',
      parameters: {'video_id': videoId, 'title': title},
    );
  }

  Future<void> logSearch(String query) async {
    await _analytics.logSearch(searchTerm: query);
  }

  // ── Engagement ───────────────────────────────────────────────────────────

  Future<void> logVideoLike({required int videoId, required String title}) async {
    await _analytics.logEvent(
      name: 'video_like',
      parameters: {'video_id': videoId, 'title': title},
    );
  }

  Future<void> logFollow({required int creatorId, required String creatorName}) async {
    await _analytics.logEvent(
      name: 'follow_creator',
      parameters: {'creator_id': creatorId, 'creator_name': creatorName},
    );
  }

  Future<void> logChannelFollow({required int channelId, required String channelName}) async {
    await _analytics.logEvent(
      name: 'follow_channel',
      parameters: {'channel_id': channelId, 'channel_name': channelName},
    );
  }

  // ── Payments ─────────────────────────────────────────────────────────────

  Future<void> logPurchaseInitiated({
    required String itemType,
    required String itemName,
    required double amount,
    required String currency,
    required String method,
  }) async {
    await _analytics.logBeginCheckout(
      value: amount,
      currency: currency,
      items: [
        AnalyticsEventItem(itemName: itemName, itemCategory: itemType),
      ],
    );
    await _analytics.setUserProperty(name: 'last_payment_method', value: method);
  }

  Future<void> logSubscriptionPurchased({
    required String planName,
    required double amount,
    required String currency,
  }) async {
    await _analytics.logPurchase(
      currency: currency,
      value: amount,
      items: [
        AnalyticsEventItem(itemName: planName, itemCategory: 'subscription'),
      ],
    );
  }

  // ── Auth ─────────────────────────────────────────────────────────────────

  Future<void> logLogin(String method) async {
    await _analytics.logLogin(loginMethod: method);
  }

  Future<void> logSignUp(String method) async {
    await _analytics.logSignUp(signUpMethod: method);
  }

  // ── Generic ──────────────────────────────────────────────────────────────

  Future<void> logEvent(String name, {Map<String, Object>? parameters}) async {
    if (kDebugMode) debugPrint('[Analytics] $name $parameters');
    await _analytics.logEvent(name: name, parameters: parameters);
  }
}

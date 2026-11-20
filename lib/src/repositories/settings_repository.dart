import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:global_configuration/global_configuration.dart';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smacredit/src/auth/models/WaitingPeriod.dart';

import '../models/Setting.dart';

ValueNotifier<Setting> setting = ValueNotifier(Setting());
final RouteObserver<ModalRoute<void>> routeObserver =
    RouteObserver<ModalRoute<void>>();
ValueNotifier<String?> currentRouteName = ValueNotifier(null);
ValueNotifier<ThemeMode> themeNotifier = ValueNotifier(ThemeMode.dark);
ValueNotifier<WaitingPeriodModel?> waiting_period = ValueNotifier(null);
ValueNotifier<Map<String, double>> uploadProgressMap = ValueNotifier({});

/// Anonymous viewer identifier — set by the API on the first unauthenticated
/// media fetch and echoed back on all subsequent requests so the server
/// doesn't issue a new one.
ValueNotifier<int?> viewerIdNotifier = ValueNotifier(null);

/// Slug stored when the app is cold-started via a deep link.
/// Processed by SplashScreen after it navigates to the Dashboard.
ValueNotifier<String?> pendingVideoSlug = ValueNotifier(null);

/// Creator slug stored when the app is opened via a /creators/ deep link.
ValueNotifier<String?> pendingCreatorSlug = ValueNotifier(null);

/// Channel ID stored when the app is opened via a /channels/ deep link.
ValueNotifier<int?> pendingChannelId = ValueNotifier(null);

/// TV sign-in code stored when the app is opened via a /tv/approve deep link
/// (QR code scanned on a TV). Consumed once the user is authenticated —
/// see TvApproveScreen and the listener in main.dart's _TeseAppState.
ValueNotifier<String?> pendingTvApproveCode = ValueNotifier(null);

/// TV purchase-intent code stored when the app is opened via a /pay/{code}
/// deep link (QR code scanned on a TV to pay for a video/channel/playlist).
/// Consumed once the user is authenticated — see TvPurchaseScreen and the
/// listener in main.dart's _TeseAppState.
ValueNotifier<String?> pendingPurchaseCode = ValueNotifier(null);

Future<void> loadViewerId() async {
  final prefs = await SharedPreferences.getInstance();
  final id = prefs.getInt('viewer_id');
  if (id != null) viewerIdNotifier.value = id;
}

Future<void> saveViewerId(int id) async {
  viewerIdNotifier.value = id;
  final prefs = await SharedPreferences.getInstance();
  await prefs.setInt('viewer_id', id);
}
final navigatorKey = GlobalKey<NavigatorState>();

Future<Setting> initSettings() async {
  Setting _setting;
  try {
    Future.delayed(Duration(seconds: 1)).then((value) {
      _setting = Setting();
      _setting.appName = 'FullTank';
      setting.value = _setting;
    });
  } catch (e) {
    return Setting.fromJSON({});
  }
  return setting.value;
}

void setBrightness(Brightness brightness) async {
  SharedPreferences prefs = await SharedPreferences.getInstance();
  if (brightness == Brightness.dark) {
    prefs.setBool("isDark", true);
    brightness = Brightness.dark;
  } else {
    prefs.setBool("isDark", false);
    brightness = Brightness.light;
  }
}

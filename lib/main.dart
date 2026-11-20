import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:app_links/app_links.dart';
import 'package:audio_service/audio_service.dart';
import 'package:background_downloader/background_downloader.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:smacredit/src/services/analytics_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_downloader/flutter_downloader.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
// import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:form_builder_validators/localization/l10n.dart';
import 'package:global_configuration/global_configuration.dart';
import 'package:smacredit/client/downloads/service.dart';
import 'package:smacredit/client/players/audio_handler.dart';
import 'package:smacredit/client/players/global_audio_player.dart';
import 'package:smacredit/src/Route_generator.dart';
import 'package:smacredit/src/content-creator/controller/upload_manager.dart';
import 'package:smacredit/src/models/Setting.dart';

import 'package:smacredit/src/repositories/settings_repository.dart'
    as settingRepo;
import 'package:smacredit/src/helpers/app_config.dart' as config;

import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smacredit/src/repositories/settings_repository.dart';
import 'package:smacredit/src/repositories/user_repository.dart';
import 'package:smacredit/src/theme/app_theme.dart';
import 'package:smacredit/src/theme/theme_service.dart';
import 'package:screen_protector/screen_protector.dart';
import 'package:smacredit/src/connectivity/connectivity_service.dart';
import 'package:smacredit/src/connectivity/offline_banner.dart';
import 'package:smacredit/src/brand/app_brand.dart';

late MyAudioHandler teseAudioHandler;

/// Default entry point — used by `flutter run`/Xcode with no explicit target
/// (e.g. the plain "Runner" scheme). Defaults to the Tese brand; the flavor
/// builds (Android product flavors, iOS "tese"/"strima" schemes once set up)
/// use lib/main_tese.dart / lib/main_strima.dart instead, which set
/// [AppBrand.current] before calling [bootstrap].
void main() async {
  AppBrand.current = Brand.tese;
  await bootstrap();
}

Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  await ScreenProtector.preventScreenshotOn();
  await ScreenProtector.protectDataLeakageOn();

  await FlutterDownloader.initialize(
    debug: true,
    ignoreSsl: true,
  );
  teseAudioHandler = await AudioService.init(
    builder: () => MyAudioHandler(),
    config: AudioServiceConfig(
      androidNotificationChannelId: 'com.tese.africa.audio',
      androidNotificationChannelName: '${AppBrand.appName} Audio Playback',
    ),
  );
  DownloadService.init();
  ThemeMode savedMode = await ThemeService().loadThemeMode();
  themeNotifier.value = savedMode;
  await GlobalConfiguration().loadFromAsset(AppBrand.settingsAssetName);
  await Firebase.initializeApp(options: getOptions());

  // ── Crashlytics ──────────────────────────────────────────────────────────
  FlutterError.onError = FirebaseCrashlytics.instance.recordFlutterFatalError;
  PlatformDispatcher.instance.onError = (error, stack) {
    FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
    return true;
  };
  await FirebaseCrashlytics.instance
      .setCrashlyticsCollectionEnabled(!kDebugMode);

  // ─────────────────────────────────────────────────────────────────────────

  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
  settingRepo.initSettings();
  settingRepo.loadViewerId();
  LoadUser();
  init();

  await FileDownloader().trackTasks();
  await FileDownloader().resumeFromBackground();
  uploadListener();
  await TeseUploadManager.instance.loadHistory();
  await ConnectivityService.instance.init();
  initializeDateFormatting().then((_) => runApp(TeseApp()));
}

uploadListener() {
  FileDownloader().updates.listen((update) async {
    TeseUploadManager.instance.handleUpdate(update);
    if (update is TaskStatusUpdate) {
      if (update.status == TaskStatus.complete) {
        if (kDebugMode) {
          print("Upload finished completely!");
        }

        String path = await update.task.filePath();
        final file = File(path);
        if (await file.exists()) {
          await file.delete();
          if (kDebugMode) {
            print("Local file deleted successfully.");
          }
        }
        // Now you can update your database
      } else if (update.status == TaskStatus.failed) {
        if (kDebugMode) {
          print("Upload failed: ${update.exception}");
        }
      }

      if (update.exception is TaskHttpException) {
        final httpEx = update.exception as TaskHttpException;
        if (kDebugMode) {
          print("Status Code: ${httpEx.httpResponseCode}");
        }
        if (kDebugMode) {
          print("Response Body: ${httpEx.description}");
        } // THIS IS THE GOLD MINE
      }
      if (kDebugMode) {
        print(
          "Status Update: ${update.status} for ${update.task.filename} ${update.task.metaData}",
        );
      }
    } else if (update is TaskProgressUpdate) {
      // TeseUploadManager.instance.updateProgress(
      //   update.task.taskId,
      //   update.progress,
      // );
      if (kDebugMode) {
        print("Progress: ${(update.progress * 100).toStringAsFixed(1)}%");
      }
    }
  });
}

getOptions() {
  // Strima has its own, fully separate Firebase project (strima-1d404) — deliberately
  // NOT sharing tese-eba00, since Firebase Auth's uid namespace is project-scoped (not
  // per-app), and both backends independently mint custom tokens from their own MySQL
  // autoincrement user ids, which would otherwise collide across apps.
  if (AppBrand.isStrima) {
    if (Platform.isAndroid) {
      return FirebaseOptions(
        apiKey: 'AIzaSyAtZ0QjF6a1XPhGbw5LKyEmA1ALvilpKTc',
        appId: '1:30534407998:android:e3b6e449e22e5a41613e6f',
        messagingSenderId: '30534407998',
        projectId: 'strima-1d404',
      );
    }
    // TODO(strima-brand): PLACEHOLDER — no iOS app has been registered under the
    // strima-1d404 Firebase project yet, so this falls back to Tese's real iOS
    // credentials (same stand-in pattern used before the Android values existed).
    // Register com.smatechgroup.strima as an iOS app in that project's console,
    // then swap these four values for the real ones it generates.
    return FirebaseOptions(
      apiKey: 'AIzaSyBROAsynXBIQd71vbnKnIa5aMxP1i-dfis',
      appId: '1:663952460068:ios:6d56a137a520e9311a4bb1',
      messagingSenderId: '663952460068',
      projectId: 'tese-eba00',
      iosBundleId: 'com.smatechgoup.tese',
    );
  }
  if (1 == 1) {
    return Platform.isAndroid
        ? FirebaseOptions(
            apiKey: 'AIzaSyBGBo-zhqIU_1vdaClT8cKgZ9FySBUeT7U',
            appId: '1:663952460068:android:7a145a8e1c4307151a4bb1',
            messagingSenderId: '663952460068',
            projectId: 'tese-eba00',
          )
        : FirebaseOptions(
            apiKey: 'AIzaSyBROAsynXBIQd71vbnKnIa5aMxP1i-dfis',
            appId: '1:663952460068:ios:6d56a137a520e9311a4bb1',
            messagingSenderId: '663952460068',
            projectId: 'tese-eba00',
            iosBundleId: 'com.smatechgoup.tese',
          );
  } else {
    return Platform.isAndroid
        ? FirebaseOptions(
            apiKey: 'AIzaSyDF9waYRPPIoXPClg4ixNfOUag8aylBWLY',
            appId: '1:969071079065:android:1b3c17a3bf7f1503bb1208',
            messagingSenderId: '969071079065',
            projectId: 'notemaker-280bd',
          )
        : FirebaseOptions(
            apiKey: 'AIzaSyAFyzJO2yc6-Ynli_VepswYit80-nq8KE0',
            appId: '1:969071079065:ios:1037f1f0f253668abb1208',
            messagingSenderId: '969071079065',
            projectId: 'notemaker-280bd',
            iosBundleId: 'com.smatechgoup.creatorpay.test',
          );
  }
}

void LoadUser() async {
  SharedPreferences prefs = await SharedPreferences.getInstance();
  String? user = prefs.getString('user_details');

  if (user != null) {
    // UserModel userModel=UserModel.fromJson(jsonDecode(user)['data']);
    // RefreshUser({"id":userModel.user?.id});
  }
}

init() {
  FlutterLocalNotificationsPlugin flp = FlutterLocalNotificationsPlugin();
  var android = const AndroidInitializationSettings('@mipmap/ic_launcher');
  // final DarwinInitializationSettings initializationSettingsDarwin =
  // DarwinInitializationSettings(
  //     onDidReceiveLocalNotification: onDidReceiveLocalNotification);
  var initSetttings = InitializationSettings(android: android);
  flp.initialize(initSetttings);
}

void onDidReceiveLocalNotification(
  int? id,
  String? title,
  String? body,
  String? payload,
) async {
  showNotification(body!, title!, payload);
  // display a dialog with the notification details, tap ok to go to another page
}

Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // If you're going to use other Firebase services in the background, such as Firestore,
  // make sure you call `initializeApp` before using other Firebase services.

  if (kDebugMode) {
    print("Handling a background message: ${message.messageId}");
  }
}

final TeseRouteObserver teseObserver = TeseRouteObserver();

class TeseApp extends StatefulWidget {
  const TeseApp({super.key});

  @override
  State<TeseApp> createState() => _TeseAppState();
}

class _TeseAppState extends State<TeseApp> {
  StreamSubscription<Uri>? _linkSub;
  String? _lastHandledSlug;
  DateTime? _lastHandledAt;
  // Latches true the first time the app lands on Dashboard, and never resets.
  // Used to gate the TV-approve/TV-purchase pushes: only the *first*
  // Splash/Login -> Dashboard transition races with pushReplacementNamed
  // (see _maybeConsumePending); once Dashboard has been reached at all, the
  // app is in steady state and it's always safe to push on top of whatever
  // screen is currently showing.
  bool _reachedDashboard = false;

  @override
  void initState() {
    super.initState();
    _initDeepLinks();
    // Covers the case where the deep link arrived while logged out, or while
    // Splash/Login is still mid-navigation: resume once currentuser has a
    // token AND the app has actually settled on Dashboard (see the
    // currentRouteName guard in _maybeConsumePending — pushing any earlier
    // risks getting clobbered by Splash/Login's own pushReplacementNamed).
    currentuser.addListener(_maybeConsumePending);
    currentRouteName.addListener(_maybeConsumePending);
  }

  @override
  void dispose() {
    _linkSub?.cancel();
    currentuser.removeListener(_maybeConsumePending);
    currentRouteName.removeListener(_maybeConsumePending);
    super.dispose();
  }

  Future<void> _initDeepLinks() async {
    final appLinks = AppLinks();
    _linkSub = appLinks.uriLinkStream.listen(_handleLink);
    final initial = await appLinks.getInitialLink();
    if (initial != null) {
      _handleLink(initial);
    }
  }

  void _handleLink(Uri uri) {
    final segments = uri.pathSegments;
    if (segments.length < 2) return;
    final type = segments[0];
    final slug = segments[1];
    // On iOS, app_links delivers the initial link on both getInitialLink()
    // and uriLinkStream. Ignore the duplicate if the same key arrives
    // within 10 seconds.
    final key = (type == 'tv' && slug == 'approve')
        ? uri.queryParameters['code']
        : slug;
    final now = DateTime.now();
    if (key == _lastHandledSlug &&
        _lastHandledAt != null &&
        now.difference(_lastHandledAt!) < const Duration(seconds: 10)) {
      return;
    }
    _lastHandledSlug = key;
    _lastHandledAt = now;
    if (type == 'video') {
      pendingVideoSlug.value = slug;
    } else if (type == 'creators') {
      pendingCreatorSlug.value = slug;
    } else if (type == 'channels') {
      final id = int.tryParse(slug);
      if (id != null) pendingChannelId.value = id;
    } else if (type == 'tv' && slug == 'approve') {
      final code = uri.queryParameters['code'];
      if (code != null && code.isNotEmpty) {
        pendingTvApproveCode.value = code;
        _maybeConsumePending();
      }
    } else if (type == 'pay') {
      // /pay/{code} — code is the path segment itself (not a query param).
      if (slug.isNotEmpty) {
        pendingPurchaseCode.value = slug;
        _maybeConsumePending();
      }
    }
  }

  /// Both TV sign-in (/tv/approve) and TV purchase (/pay/{code}) require an
  /// authenticated user. If the app was opened via the deep link while
  /// logged out, or while Splash/Login is still mid-navigation, the code
  /// stays pending until both the user is signed in and the app has landed
  /// on Dashboard at least once. Pushing any earlier would get silently
  /// clobbered — Splash/Login finish with pushReplacementNamed, which
  /// replaces whatever is currently on top of the stack, not specifically
  /// the Splash/Login route. Once Dashboard has been reached, it's safe to
  /// push regardless of which screen is currently showing (e.g. app already
  /// open on a video/profile screen).
  void _maybeConsumePending() {
    if (currentRouteName.value == '/Dashboard') _reachedDashboard = true;
    final token = currentuser.value.token;
    if (token == null || token.isEmpty) return;
    if (!_reachedDashboard) return;

    final tvApproveCode = pendingTvApproveCode.value;
    if (tvApproveCode != null && tvApproveCode.isNotEmpty) {
      pendingTvApproveCode.value = null;
      _pushAfterFrame('/TvApprove', tvApproveCode);
    }

    final purchaseCode = pendingPurchaseCode.value;
    if (purchaseCode != null && purchaseCode.isNotEmpty) {
      pendingPurchaseCode.value = null;
      _pushAfterFrame('/TvPurchase', purchaseCode);
    }
  }

  /// addPostFrameCallback only fires once a frame actually runs. On a
  /// static screen (e.g. idle on Dashboard with nothing animating), no new
  /// frame gets scheduled on its own, so the callback can sit unfired
  /// indefinitely — the deep link would silently appear to do nothing.
  /// scheduleFrame() forces one so the push always happens promptly.
  void _pushAfterFrame(String routeName, String argument) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      navigatorKey.currentState?.pushNamed(routeName, arguments: argument);
    });
    WidgetsBinding.instance.scheduleFrame();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeNotifier,
      builder: (_, mode, __) {
        return MaterialApp(
          theme: lightTheme,
          darkTheme: darkTheme,
          themeMode: mode,
          navigatorKey: settingRepo.navigatorKey,
          title: AppBrand.appName,
          initialRoute: '/Splash',
          onGenerateInitialRoutes: (_) => [
            RouteGenerator.generateRoute(const RouteSettings(name: '/Splash')),
          ],
          navigatorObservers: [teseObserver, AnalyticsService.instance.observer],
          onGenerateRoute: RouteGenerator.generateRoute,
          debugShowCheckedModeBanner: false,
          localizationsDelegates: const [FormBuilderLocalizations.delegate],

          // --- ADD THIS BUILDER SECTION ---
          builder: (context, child) {
            return Stack(
              children: [
                // 1. The main app content (Navigator)
                child!,
                // 2. Offline banner (slides up from bottom when offline)
                ValueListenableBuilder<String?>(
                  valueListenable: currentRouteName,
                  builder: (context, routeName, _) {
                    if (routeName == '/Splash' ||
                        routeName == '/First' ||
                        routeName == '/Downloads' ||
                        routeName == '/OfflineShortsPlayer' ||
                        routeName == '/OfflineAudioPlayer' ||
                        routeName == '/OfflinePlayer' ||
                        routeName == '/Player' ||
                        routeName == '/VideoTrailer' ||
                        routeName == '/ShortsScreen' ||
                        routeName == '/CreatorShortsScreen' ||
                        routeName == '/LiveEventPlayer') {
                      return const SizedBox.shrink();
                    }
                    return const Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: OfflineBanner(),
                    );
                  },
                ),
                ValueListenableBuilder<String?>(
                  valueListenable: currentRouteName,
                  builder: (context, routeName, _) {
                    // If we are on a full player screen, hide the mini player
                    if (routeName == '/TeseAudoPlayer' ||
                        routeName == '/OfflineAudioPlayer' ||
                        routeName == '/Player') {
                      return const SizedBox.shrink();
                    }

                    return StreamBuilder<MediaItem?>(
                      stream: audioHandler.mediaItem,
                      builder: (context, snapshot) {
                        if (snapshot.data == null) {
                          return const SizedBox.shrink();
                        }

                        return Positioned(
                          bottom: MediaQuery.of(context).padding.bottom + 50,
                          left: 10,
                          right: 10,
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 300),
                            transitionBuilder: (child, animation) {
                              return SlideTransition(
                                position: Tween<Offset>(
                                  begin: const Offset(0, 1),
                                  end: Offset.zero,
                                ).animate(animation),
                                child: child,
                              );
                            },

                            child: GlobalAudioProgressBar(),
                          ),
                        );
                      },
                    );
                  },
                ),
                // 2. The Global Mini Player
                // Positioned(
                //   left: 0,
                //   right: 0,
                //   // Positions it just above the bottom of the screen
                //   // Accounting for system navigation bars (Safe Area)
                //   bottom: MediaQuery.of(context).padding.bottom + 10,
                //   child: Material(
                //     type: MaterialType.transparency,
                //     child: GlobalAudioProgressBar(),
                //   ),
                // ),
              ],
            );
          },
        );
      },
    );
  }
}

class TeseRouteObserver extends NavigatorObserver {
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPush(route, previousRoute);
    // Update the name when we go TO a new screen
    currentRouteName.value = route.settings.name;
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPop(route, previousRoute);
    // Update the name back to the PREVIOUS screen when we go back
    currentRouteName.value = previousRoute?.settings.name;
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    //Set the fit size (Find your UI design, look at the dimensions of the device screen and fill it in,unit in dp)
    return ScreenUtilInit(
      designSize: const Size(360, 690),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (context, child) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'First Method',
          // You can use the library anywhere in the app even in theme
          theme: ThemeData(
            primarySwatch: Colors.blue,
            textTheme: Typography.englishLike2018.apply(fontSizeFactor: 1.sp),
          ),
          home: child,
        );
      },
      child: ValueListenableBuilder(
        valueListenable: settingRepo.setting,
        builder: (context, Setting _setting, _) {
          return MaterialApp(
            navigatorKey: settingRepo.navigatorKey,
            title: _setting.appName,
            initialRoute: '/Splash',
            //       initialRoute: '/Intro',
            onGenerateRoute: RouteGenerator.generateRoute,
            debugShowCheckedModeBanner: false,
            locale: _setting.mobileLanguage.value,

            localizationsDelegates: const [FormBuilderLocalizations.delegate],
            theme: _setting.brightness.value == Brightness.light
                ? ThemeData(
                    fontFamily: 'Figtree',
                    useMaterial3: false,
                    primaryColor: config.Colors().mainColor(1),
                    floatingActionButtonTheme: FloatingActionButtonThemeData(
                      elevation: 0,
                      foregroundColor: Colors.white,
                    ),
                    brightness: Brightness.light,
                    primaryColorLight: config.Colors().accentColor(1),
                    dividerColor: config.Colors().accentColor(0.1),
                    focusColor: config.Colors().accentColor(1),
                    hintColor: config.Colors().secondColor(1),

                    // appBarTheme: AppBarTheme(centerTitle: true,   color:config.Colors().mainColor(1),elevation: 0.0, toolbarTextStyle: TextTheme(headline5: TextStyle(fontSize: 18.0, color:Colors.white,fontWeight: FontWeight.bold, height: 1.3)).bodyText2, titleTextStyle: TextTheme(headline5: TextStyle(fontSize: 18.0, color:Colors.white,fontWeight: FontWeight.bold, height: 1.3)).headline6  ),
                    buttonTheme: ButtonThemeData(
                      buttonColor: config.Colors().accentColor(
                        1,
                      ), //  <-- dark color
                      //  <-- this auto selects the right color
                    ),
                    inputDecorationTheme: InputDecorationTheme(
                      // 1. Sets the color of the label when the field is UNfocused (inactive)
                      labelStyle: const TextStyle(
                        color: Colors.green, // Your default unfocused color
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8.0),
                        borderSide: BorderSide(
                          color: Colors.grey.shade400,
                          width: 1.0,
                        ),
                      ),

                      // 2. FOCUSED BORDER (The target property)
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8.0),
                        borderSide: const BorderSide(
                          color: Colors
                              .green, // <-- Set the focused border color to GREEN
                          width: 2.0, // Make it thicker to highlight focus
                        ),
                      ),

                      // 3. ERROR BORDER (Optional)
                      errorBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8.0),
                        borderSide: const BorderSide(
                          color: Colors.red,
                          width: 1.0,
                        ),
                      ),
                      // 2. Sets the color of the label when the field IS focused (floating)
                      floatingLabelStyle: const TextStyle(
                        color: Colors.green, // Your primary focused color
                        fontWeight: FontWeight.bold,
                      ),

                      // Optional: Sets the color of the label when the field is in an error state
                      errorStyle: const TextStyle(color: Colors.redAccent),
                    ),
                    textTheme: TextTheme(
                      // headline5: TextStyle(fontSize: 22.0, color: config.Colors().accentColor(1), height: 1.3),
                      // headline4: TextStyle(fontSize: 20.0, fontWeight: FontWeight.w700, color: config.Colors().accentColor(1), height: 1.3),
                      // headline3: TextStyle(fontSize: 22.0, fontWeight: FontWeight.w700, color: config.Colors().secondColor(1), height: 1.3),
                      // headline2: TextStyle(fontSize: 24.0, fontWeight: FontWeight.w700, color: config.Colors().mainColor(1), height: 1.4),
                      // headline1: TextStyle(fontSize: 26.0, fontWeight: FontWeight.w300, color: config.Colors().secondColor(1), height: 1.4),
                      // subtitle1: TextStyle(fontSize: 18.0, fontWeight: FontWeight.w500, color: config.Colors().secondColor(1), height: 1.3),
                      // headline6: TextStyle(fontSize: 17.0, fontWeight: FontWeight.w700, color: config.Colors().mainColor(1), height: 1.3),
                      // bodyText2: TextStyle(fontSize: 14.0, fontWeight: FontWeight.w400, color: config.Colors().secondColor(1), height: 1.2),
                      // bodyText1: TextStyle(fontSize: 15.0, fontWeight: FontWeight.w400, color: config.Colors().secondColor(1), height: 1.3),
                      // caption: TextStyle(fontSize: 14.0, fontWeight: FontWeight.w300, color: config.Colors().accentColor(1), height: 1.2),
                    ),
                  )
                : ThemeData(
                    fontFamily: 'sans',
                    primaryColor: Color(0xFF252525),
                    brightness: Brightness.dark,
                    scaffoldBackgroundColor: Color(0xFF2C2C2C),
                    dividerColor: config.Colors().accentColor(0.1),
                    hintColor: config.Colors().secondDarkColor(1),
                    focusColor: config.Colors().accentDarkColor(1),
                    textTheme: TextTheme(
                      // headline5: TextStyle(fontSize: 22.0, color: config.Colors().secondDarkColor(1), height: 1.3),
                      // headline4: TextStyle(fontSize: 20.0, fontWeight: FontWeight.w700, color: config.Colors().secondDarkColor(1), height: 1.3),
                      // headline3: TextStyle(fontSize: 22.0, fontWeight: FontWeight.w700, color: config.Colors().secondDarkColor(1), height: 1.3),
                      // headline2: TextStyle(fontSize: 24.0, fontWeight: FontWeight.w700, color: config.Colors().mainDarkColor(1), height: 1.4),
                      // headline1: TextStyle(fontSize: 26.0, fontWeight: FontWeight.w300, color: config.Colors().secondDarkColor(1), height: 1.4),
                      // subtitle1: TextStyle(fontSize: 18.0, fontWeight: FontWeight.w500, color: config.Colors().secondDarkColor(1), height: 1.3),
                      // headline6: TextStyle(fontSize: 17.0, fontWeight: FontWeight.w700, color: config.Colors().mainDarkColor(1), height: 1.3),
                      // bodyText2: TextStyle(fontSize: 14.0, fontWeight: FontWeight.w400, color: config.Colors().secondDarkColor(1), height: 1.2),
                      // bodyText1: TextStyle(fontSize: 15.0, fontWeight: FontWeight.w400, color: config.Colors().secondDarkColor(1), height: 1.3),
                      // caption: TextStyle(fontSize: 14.0, fontWeight: FontWeight.w300, color: config.Colors().secondDarkColor(0.6), height: 1.2),
                    ),
                  ),
          );
        },
      ),
    );
  }
}

import 'dart:convert';
import 'dart:io';

import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart' as s;
import 'package:loading_animation_widget/loading_animation_widget.dart';

import 'package:mvc_pattern/mvc_pattern.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smacredit/src/auth/widgets/models/FirstWidget.dart';
import 'package:smacredit/src/splash/splashscreen_controller.dart';

import '../models/UserModel.dart';
import '../models/constants.dart';
import '../repositories/user_repository.dart';
import 'package:smacredit/src/brand/app_brand.dart';

class SplashScreen extends StatefulWidget {
  @override
  _SplashScreenState createState() => _SplashScreenState();
}

class _SplashScreenState extends StateMVC<SplashScreen> {
  late SplashSceenController _con;

  _SplashScreenState() : super(SplashSceenController()) {
    _con = controller as SplashSceenController;
  }

  Future<String?> _checkForUpdate() async {
    try {
      final remoteConfig = FirebaseRemoteConfig.instance;
      await remoteConfig.setConfigSettings(RemoteConfigSettings(
        fetchTimeout: const Duration(seconds: 10),
        minimumFetchInterval: Duration.zero,
      ));
      await remoteConfig.setDefaults({
        'latest_build': kCurrentBuild,
        'play_store_url':
            'https://play.google.com/store/apps/details?id=com.smatechgroup.tese&hl=en',
        'app_store_url':
            'https://apps.apple.com/za/app/tese-africa/id6758337326',
      });
      await remoteConfig.fetchAndActivate();

      final latestBuild = remoteConfig.getInt('latest_build');
      print('latest_build_from_config ${latestBuild}');
      if (latestBuild > kCurrentBuild) {
        return Platform.isAndroid
            ? remoteConfig.getString('play_store_url')
            : remoteConfig.getString('app_store_url');
      }
    } catch (_) {
      // Never block launch due to remote config errors.
    }
    return null;
  }

Future<void> loadData() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    if (kDebugMode) print("installed is ${prefs.getBool('installed')}");

    // Run update check and user fetch in parallel.
    final results = await Future.wait([
      _checkForUpdate(),
      _con.getUser().catchError((_) => null),
      Future.delayed(const Duration(seconds: 3)),
    ]);

    if (!mounted) return;

    final storeUrl = results[0] as String?;
    if (storeUrl != null) {
      Navigator.of(context)
          .pushReplacementNamed('/ForceUpdate', arguments: storeUrl);
      return;
    }

    final user = results[1] as UserModel?;
    if (user != null) {
      Navigator.of(context).pushReplacementNamed('/Dashboard');
    } else {
      Navigator.of(context).pushReplacementNamed('/First');
    }
  }

  @override
  void initState() {
    super.initState();
    s.SchedulerBinding.instance.addPostFrameCallback((_) {
      loadData();
    });
  }

  Widget _title() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8.0),
      child: Container(
        height: 200,
        width: MediaQuery.of(context).size.width * 0.7,
        decoration: const BoxDecoration(
          color: Colors.white,
          image: DecorationImage(
            image: AssetImage("assets/logo/logoo.png"),
            fit: BoxFit.contain,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        return false;
      },

      child: Scaffold(
        backgroundColor: Constants.primaryColor,
        key: _con.scaffoldKey,
        body: Container(
          color: Colors.white,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                height: 200,
                width: MediaQuery.of(context).size.width * 0.7,
                decoration: BoxDecoration(
                  color: Colors.white,
                  image: DecorationImage(
                    image: AssetImage(AppBrand.logoAsset),
                    fit: BoxFit.contain,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Center(
                child: LoadingAnimationWidget.staggeredDotsWave(
                  color: Constants.primaryColor,
                  size: 100,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

import 'dart:io';

class TesePermissions {
  // Downloads are saved to getExternalStorageDirectory(), which is the app's
  // own scoped directory (/sdcard/Android/data/<package>/files/). Android has
  // not required any permission to access that path since API 19 (Android 4.4),
  // so no runtime permission request is needed on any version we support.
  static Future<bool> checkStoragePermission() async => true;
}

import 'package:flutter/material.dart';

/// Which white-label build this is. Set once at startup by the flavor entry
/// point (lib/main_tese.dart / lib/main_strima.dart) before runApp — see
/// AppBrand.current below. Everything else in the app should read branding
/// (name, colors, logo, config file) through [AppBrand], not hardcode it.
enum Brand { tese, strima }

class AppBrand {
  AppBrand._();

  /// Defaults to [Brand.tese] so anything that still boots via the plain
  /// lib/main.dart (iOS, until it gets its own flavor setup) keeps working
  /// unchanged.
  static Brand current = Brand.tese;

  static bool get isStrima => current == Brand.strima;

  static String get appName => isStrima ? 'Strima' : 'Tese';

  // Strima's palette was extracted from its real logo (assets/images/strima/logo.png)
  // via pixel-frequency sampling: green from the "STRIMA" wordmark, yellow from the
  // triangular mark. Everything downstream (app_theme.dart's brandGreen/brandRed,
  // which ~228 call sites already import) reads through here, so these two lines
  // re-brand all of them at once.
  static Color get primary =>
      isStrima ? const Color(0xFF19AC4C) : const Color(0xFF00D285);
  static Color get accent =>
      isStrima ? const Color(0xFFF4DC09) : const Color(0xFFFF4B2B);

  /// Per-brand image folder — assets/images/tese/ and assets/images/strima/
  /// each hold their own icon.png, logo.png, and logo-light.png (same
  /// filenames, different folder, so call sites only need this prefix).
  /// Strima's are placeholders (purple "S" mark) until real brand assets
  /// are provided.
  static String get _imageFolder => isStrima ? 'strima' : 'tese';

  /// App icon glyph (square-ish mark), standalone — used on a couple of
  /// auth screens. Not the Android launcher icon (that's under
  /// android/app/src/{flavor}/res/mipmap-*/, set up separately).
  static String get iconAsset => 'assets/images/$_imageFolder/logo.png';

  /// Mark + wordmark on a light/white background (dashboard title, splash).
  static String get logoAsset => 'assets/images/$_imageFolder/logo.png';

  /// Mark only, no wordmark — used across the (dark-background) auth screens.
  static String get logoLightAsset =>
      'assets/images/$_imageFolder/logo-light.png';

  /// Name (without extension) of the GlobalConfiguration asset to load —
  /// see lib/main.dart's `GlobalConfiguration().loadFromAsset(...)` call and
  /// assets/cfg/app_settings.json / assets/cfg/app_settings_strima.json.
  static String get settingsAssetName =>
      isStrima ? 'app_settings_strima' : 'app_settings';

  // Web (client_type 3) OAuth client from each brand's own Firebase project —
  // passed as google_sign_in's serverClientId. Strima's (strima-1d404) has
  // both debug and release SHA-1 fingerprints registered against it.
  static String get googleWebClientId => isStrima
      ? '30534407998-ch2jrjekb4bm5nuqi7m0u0rg0h13fctl.apps.googleusercontent.com'
      : '663952460068-voa766k7d7ma3h5dl12nf40i5fi71il7.apps.googleusercontent.com';
}

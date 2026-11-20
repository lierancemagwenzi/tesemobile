import 'package:smacredit/src/brand/app_brand.dart';
import 'main.dart' as app;

/// Entry point for `flutter run --flavor strima -t lib/main_strima.dart`.
void main() async {
  AppBrand.current = Brand.strima;
  await app.bootstrap();
}

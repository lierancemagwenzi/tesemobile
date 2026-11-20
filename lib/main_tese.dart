import 'package:smacredit/src/brand/app_brand.dart';
import 'main.dart' as app;

/// Entry point for `flutter run --flavor tese -t lib/main_tese.dart`.
void main() async {
  AppBrand.current = Brand.tese;
  await app.bootstrap();
}

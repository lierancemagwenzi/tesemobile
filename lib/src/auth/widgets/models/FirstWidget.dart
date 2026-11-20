import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smacredit/src/auth/widgets/models/terms_widget2.dart';
import 'package:smacredit/src/widgets/CustomButtons.dart';
import 'package:smacredit/src/brand/app_brand.dart';

/// Current app build number — bump this on every release.
/// The splash screen compares it against `latest_build` in Firebase Remote Config.
const int kCurrentBuild = 31;

class FirstWidget extends StatefulWidget {
  const FirstWidget({Key? key}) : super(key: key);

  @override
  _FirstWidgetState createState() => _FirstWidgetState();
}

class _FirstWidgetState extends State<FirstWidget> {
  bool? installed;

  @override
  void initState() {
    super.initState();
    _getInstalled();
  }

  Future<void> _getInstalled() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() => installed = prefs.getBool('installed') == true);
  }

  void _navigateToTerms() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => TeseTermsScreen(
          shouldAccept: false,
          onAcceptanceChanged: (_) {},
        ),
      ),
    );
  }

  void _navigateToPrivacy() {
    Navigator.pushNamed(context, '/Policy');
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: installed == null
          ? const SizedBox.shrink()
          : Scaffold(
              backgroundColor: Colors.white,
              bottomNavigationBar: _buttons(),
              body: Container(
                color: Colors.white,
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        height: 200,
                        width: MediaQuery.of(context).size.width,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          image: DecorationImage(
                            image: AssetImage(AppBrand.logoAsset),
                            fit: BoxFit.contain,
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ),
            ),
    );
  }

  Widget _buttons() {
    if (installed == true) {
      return Padding(
        padding: const EdgeInsets.all(8.0),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildLegalFooter(),
              CustomButtons.filledButton(
                text: 'Sign In',
                callback: () => Navigator.pushNamed(context, '/ClientLogin'),
              ),
              const SizedBox(height: 16),
              CustomButtons.outlineButton(
                text: 'Register',
                callback: () => Navigator.pushNamed(context, '/CheckEmail'),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CustomButtons.filledButton(
              text: 'Get Started',
              callback: () => Navigator.pushNamed(context, '/OnBoarding'),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildLegalFooter() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16.0),
      child: RichText(
        textAlign: TextAlign.center,
        text: TextSpan(
          style: const TextStyle(color: Colors.black54, fontSize: 13),
          children: [
            const TextSpan(text: 'By continuing, you agree to our '),
            WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: GestureDetector(
                onTap: _navigateToTerms,
                child: const Text(
                  'Terms',
                  style: TextStyle(
                      color: Color(0xFF00D285), fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const TextSpan(text: ' and '),
            WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: GestureDetector(
                onTap: _navigateToPrivacy,
                child: const Text(
                  'Privacy Policy',
                  style: TextStyle(
                      color: Color(0xFF00D285), fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

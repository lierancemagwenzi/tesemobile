import 'dart:io';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:mvc_pattern/mvc_pattern.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'package:smacredit/src/auth/controller/LoginController.dart';
import 'package:smacredit/src/auth/repository/login_repository.dart';
import 'package:smacredit/src/auth/widgets/models/registration_otp_dialog.dart';
import 'package:smacredit/src/helpers/Message.dart';
import 'package:smacredit/src/helpers/Validator.dart';
import 'package:smacredit/src/widgets/CustomOverlay.dart';
import 'package:smacredit/src/widgets/PhoneInputField.dart';
import 'package:smacredit/src/brand/app_brand.dart';

/// Single-screen supporter (client) registration: no country selection, and
/// the user picks EITHER email OR phone (never both) as their one
/// identifier. Submitting checks the identifier isn't already registered,
/// sends + verifies an OTP (modal dialog on top of this same screen), then
/// creates the account. Google/Apple sign-up are offered as an alternative,
/// same as the existing SignUpMethodScreen (creator flow) — just without a
/// pre-selected country, since supporters no longer collect one.
class SupporterRegistrationScreen extends StatefulWidget {
  const SupporterRegistrationScreen({super.key});

  @override
  StateMVC<SupporterRegistrationScreen> createState() => _SupporterRegistrationScreenState();
}

class _SupporterRegistrationScreenState extends StateMVC<SupporterRegistrationScreen> {
  static Color get brandGreen => AppBrand.primary;

  final _formKey = GlobalKey<FormState>();
  late LoginController _con;

  bool _useEmail = true;
  bool _phoneSignupEnabled = true;
  String email = '';
  String phone = '';
  String name = '';
  String lastname = '';
  String password = '';
  bool _hidePassword = true;

  _SupporterRegistrationScreenState() : super(LoginController()) {
    _con = controller as LoginController;
  }

  @override
  void initState() {
    super.initState();
    get_phone_signup_enabled().then((enabled) {
      if (!mounted) return;
      setState(() {
        _phoneSignupEnabled = enabled;
        if (!enabled) _useEmail = true;
      });
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    _formKey.currentState!.save();

    final identifier = _useEmail ? email : phone;

    setState(() => _con.loading = true);
    final checkResult = await check_identifier(identifier);
    if (!mounted) return;
    if (checkResult.valid != true) {
      setState(() => _con.loading = false);
      CustomMessageHandler().showErrorSnakeBar(
        context,
        checkResult.message ?? 'Something went wrong. Try again.',
      );
      return;
    }
    setState(() => _con.loading = false);

    final verified = await showRegistrationOtpDialog(context, identifier);
    if (!mounted || !verified) return;

    setState(() => _con.loading = true);
    final map = {
      "name": name,
      "lastname": lastname,
      "password": password,
      "accept_terms": true,
      if (_useEmail) "email": email else "phone": phone,
    };
    final result = await registerClient(map);
    if (!mounted) return;
    setState(() => _con.loading = false);

    if (result != null) {
      Navigator.of(context).pushReplacementNamed(
        '/ClientLogin',
        arguments: "Registered successfully. Please login with your credentials",
      );
    } else {
      CustomMessageHandler().showErrorSnakeBar(context, "Something went wrong. Try again.");
    }
  }

  @override
  Widget build(BuildContext context) {
    return CustomOverlay(
      loading: _con.loading,
      child: Scaffold(
        key: _con.scaffoldKey,
        body: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => FocusScope.of(context).unfocus(),
          child: Container(
            width: double.infinity,
            height: double.infinity,
            color: Colors.black,
            child: Stack(
              children: [
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: AppBar(
                    backgroundColor: Colors.transparent,
                    elevation: 0,
                    leading: IconButton(
                      icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 20),
                      onPressed: _con.loading ? null : () => Navigator.pop(context),
                    ),
                  ),
                ),
                Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24.0),
                    child: _buildGlassCard(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGlassCard() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(30),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.05),
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: Colors.white.withOpacity(0.2)),
          ),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildHeader(),
                const SizedBox(height: 32),
                if (_phoneSignupEnabled) ...[
                  _buildIdentifierToggle(),
                  const SizedBox(height: 16),
                ],
                _buildIdentifierField(),
                const SizedBox(height: 18),
                _buildInputField(
                  icon: Icons.person_outline_rounded,
                  hint: "First Name",
                  onSaved: (v) => name = v!,
                ),
                const SizedBox(height: 18),
                _buildInputField(
                  icon: Icons.person_outline_rounded,
                  hint: "Last Name",
                  onSaved: (v) => lastname = v!,
                ),
                const SizedBox(height: 18),
                _buildPasswordField(),
                const SizedBox(height: 30),
                _buildSubmitButton(),
                const SizedBox(height: 24),
                _buildSocialSignUpSection(),
                const SizedBox(height: 20),
                _buildLoginLink(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      children: [
        Image.asset(
          AppBrand.logoLightAsset,
          height: 70,
          errorBuilder: (c, e, s) =>
              Icon(Icons.favorite_border_rounded, color: brandGreen, size: 60),
        ),
        const SizedBox(height: 15),
        const Text(
          "JOIN AS A SUPPORTER",
          style: TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          _useEmail
              ? "Enter your email, name and a password to get started"
              : "Enter your phone number, name and a password to get started",
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white70, fontSize: 13),
        ),
      ],
    );
  }

  Widget _buildIdentifierToggle() {
    Widget segment(String label, bool selected, VoidCallback onTap) {
      return Expanded(
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              color: selected ? brandGreen : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
            ),
            alignment: Alignment.center,
            child: Text(
              label,
              style: TextStyle(
                color: selected ? Colors.white : Colors.white54,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      child: Row(
        children: [
          segment("Email", _useEmail, () => setState(() => _useEmail = true)),
          segment("Phone", !_useEmail, () => setState(() => _useEmail = false)),
        ],
      ),
    );
  }

  Widget _buildIdentifierField() {
    if (_useEmail) {
      return TextFormField(
        key: const ValueKey('email'),
        keyboardType: TextInputType.emailAddress,
        onSaved: (v) => email = v!.trim(),
        validator: (v) => Validator.validateEmail(v),
        style: const TextStyle(color: Colors.white),
        cursorColor: brandGreen,
        decoration: _inputDecoration(Icons.email_outlined, "Email Address"),
      );
    }
    return PhoneInputField(
      key: const ValueKey('phone'),
      accentColor: brandGreen,
      onSaved: (v) => phone = v,
    );
  }

  Widget _buildInputField({
    required IconData icon,
    required String hint,
    required Function(String?) onSaved,
  }) {
    return TextFormField(
      onSaved: onSaved,
      validator: (v) => Validator.validateRequired(v),
      style: const TextStyle(color: Colors.white),
      cursorColor: brandGreen,
      decoration: _inputDecoration(icon, hint),
    );
  }

  Widget _buildPasswordField() {
    return TextFormField(
      obscureText: _hidePassword,
      style: const TextStyle(color: Colors.white),
      cursorColor: brandGreen,
      onSaved: (v) => password = v!,
      validator: (v) => Validator.validatePassword(v),
      decoration: _inputDecoration(Icons.lock_outline_rounded, "Password").copyWith(
        suffixIcon: IconButton(
          icon: Icon(
            _hidePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
            color: Colors.white30,
          ),
          onPressed: () => setState(() => _hidePassword = !_hidePassword),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(IconData icon, String hint) {
    return InputDecoration(
      prefixIcon: Icon(icon, color: Colors.white30, size: 22),
      hintText: hint,
      hintStyle: const TextStyle(color: Colors.white30, fontSize: 14),
      filled: true,
      fillColor: Colors.white.withOpacity(0.05),
      contentPadding: const EdgeInsets.symmetric(vertical: 18),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: Colors.white.withOpacity(0.1)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: brandGreen, width: 1.5),
      ),
    );
  }

  Widget _buildSubmitButton() {
    return Container(
      width: double.infinity,
      height: 55,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(15),
        gradient: LinearGradient(colors: [brandGreen, Colors.yellow.shade700]),
      ),
      child: TextButton(
        onPressed: _con.loading ? null : _submit,
        child: const Text(
          "CREATE ACCOUNT",
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.2,
          ),
        ),
      ),
    );
  }

  Widget _buildSocialSignUpSection() {
    return Column(
      children: [
        const Row(
          children: [
            Expanded(child: Divider(color: Colors.white10)),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                "OR",
                style: TextStyle(color: Colors.white24, fontSize: 12),
              ),
            ),
            Expanded(child: Divider(color: Colors.white10)),
          ],
        ),
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          height: 56,
          child: OutlinedButton.icon(
            onPressed: _con.loading
                ? null
                : () => _con.handleGoogleSignIn(isSignUp: true, countryId: null),
            icon: Image.asset("assets/images/google.png", height: 20, width: 20),
            label: const Text(
              'Sign up with Google',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 15),
            ),
            style: OutlinedButton.styleFrom(
              side: BorderSide(color: Colors.white.withOpacity(0.15)),
              backgroundColor: Colors.white.withOpacity(0.04),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
        ),
        if (Platform.isIOS) ...[
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: SignInWithAppleButton(
              onPressed: _con.loading
                  ? () {}
                  : () => _con.handleAppleSignIn(isSignUp: true, countryId: null),
              text: 'Apple',
              style: SignInWithAppleButtonStyle.white,
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildLoginLink() {
    return TextButton(
      onPressed: _con.loading ? null : () => Navigator.pushNamed(context, '/ClientLogin'),
      child: RichText(
        text: TextSpan(
          style: const TextStyle(color: Colors.white70, fontSize: 14),
          children: [
            const TextSpan(text: "Already have an account? "),
            TextSpan(
              text: "Login",
              style: TextStyle(color: brandGreen, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }
}

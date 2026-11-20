import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:otp_text_field/otp_field.dart';
import 'package:otp_text_field/otp_field_style.dart';
import 'package:otp_text_field/style.dart';

import '../../repository/login_repository.dart';
import 'package:smacredit/src/brand/app_brand.dart';

/// Shared by both client and creator registration: sends an OTP to [identifier]
/// (email or phone, auto-detected) and blocks until the user verifies it.
/// If sending to a phone fails because the SMS gateway can't reach it and
/// [fallbackEmail] is provided, the dialog offers to switch to email instead.
/// Returns true once verified, false if the user cancels.
Future<bool> showRegistrationOtpDialog(
  BuildContext context,
  String identifier, {
  String? fallbackEmail,
}) async {
  final result = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) => RegistrationOtpDialog(
      identifier: identifier,
      fallbackEmail: fallbackEmail,
    ),
  );
  return result == true;
}

class RegistrationOtpDialog extends StatefulWidget {
  final String identifier;
  final String? fallbackEmail;

  const RegistrationOtpDialog({
    super.key,
    required this.identifier,
    this.fallbackEmail,
  });

  @override
  State<RegistrationOtpDialog> createState() => _RegistrationOtpDialogState();
}

class _RegistrationOtpDialogState extends State<RegistrationOtpDialog> {
  final Color brandGreen = AppBrand.primary;
  final OtpFieldController otpController = OtpFieldController();

  late String _identifier = widget.identifier;
  String otp = '';
  bool sending = true;
  bool verifying = false;
  String? error;
  bool _offerEmailFallback = false;

  bool get _isPhone => !_identifier.contains('@');

  bool get _canOfferEmailFallback =>
      _isPhone &&
      widget.fallbackEmail != null &&
      widget.fallbackEmail!.isNotEmpty;

  @override
  void initState() {
    super.initState();
    _send();
  }

  Future<void> _send() async {
    setState(() {
      sending = true;
      error = null;
      otp = '';
      _offerEmailFallback = false;
    });
    // No otpController.clear() here: the OTPTextField is swapped out for a
    // loading spinner while sending == true (see build()), so it isn't
    // mounted yet on the first call from initState — clearing an unmounted
    // field throws a LateInitializationError. It remounts empty on its own
    // once `sending` flips back to false.
    final result = await sendRegistrationOtp(_identifier);
    if (!mounted) return;
    setState(() {
      sending = false;
      if (!result.success) {
        error = result.smsFailed
            ? (result.message ?? "We couldn't send an SMS to this number.")
            : "Couldn't send code. Please try again.";
        _offerEmailFallback = result.smsFailed && _canOfferEmailFallback;
      }
    });
  }

  void _switchToEmail() {
    setState(() => _identifier = widget.fallbackEmail!);
    _send();
  }

  Future<void> _verify() async {
    if (otp.length != 6) return;
    setState(() {
      verifying = true;
      error = null;
    });
    final ok = await verifyRegistrationOtp(_identifier, otp);
    if (!mounted) return;
    setState(() => verifying = false);
    if (ok) {
      Navigator.of(context).pop(true);
    } else {
      setState(() => error = "Invalid code, please try again.");
    }
  }

  @override
  Widget build(BuildContext context) {
    // The dialog's height grows when the error text appears (e.g. after a
    // rejected OTP) — with the on-screen keyboard still open right after
    // typing the 6th digit, that extra height can silently overflow past the
    // visible area instead of showing (no visible warning in release
    // builds). Cap the dialog to the space actually left above the keyboard
    // and make the content scrollable so the error is always reachable.
    final viewInsets = MediaQuery.of(context).viewInsets;
    final maxHeight = MediaQuery.of(context).size.height - viewInsets.bottom - 48;
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: EdgeInsets.fromLTRB(24, 24, 24, 24 + viewInsets.bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight > 0 ? maxHeight : 300),
        child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 30),
            decoration: BoxDecoration(
              color: const Color(0xFF141414).withOpacity(0.92),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: Colors.white.withOpacity(0.15)),
            ),
            child: SingleChildScrollView(
              child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  _isPhone
                      ? Icons.sms_outlined
                      : Icons.mark_email_read_outlined,
                  color: brandGreen,
                  size: 40,
                ),
                const SizedBox(height: 16),
                Text(
                  _isPhone ? "Verify Phone Number" : "Verify Email Address",
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 10),
                Text(
                  sending
                      ? "Sending code to $_identifier..."
                      : _offerEmailFallback
                          ? "We couldn't reach $_identifier by SMS"
                          : "Enter the 6-digit code sent to $_identifier",
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.6),
                    fontSize: 13,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                if (sending)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 20),
                    child: CircularProgressIndicator(),
                  )
                else if (_offerEmailFallback) ...[
                  if (error != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Text(
                        error!,
                        style: const TextStyle(
                          color: Colors.redAccent,
                          fontSize: 12,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: _switchToEmail,
                      style: ElevatedButton.styleFrom(backgroundColor: brandGreen),
                      child: Text(
                        "Use ${widget.fallbackEmail} instead",
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: _send,
                    child: Text(
                      "Try SMS again",
                      style: TextStyle(color: brandGreen),
                    ),
                  ),
                ] else ...[
                  OTPTextField(
                    controller: otpController,
                    length: 6,
                    width: MediaQuery.of(context).size.width,
                    textFieldAlignment: MainAxisAlignment.spaceAround,
                    fieldWidth: 38,
                    fieldStyle: FieldStyle.box,
                    outlineBorderRadius: 12,
                    style: const TextStyle(
                      fontSize: 18,
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                    otpFieldStyle: OtpFieldStyle(
                      backgroundColor: Colors.white.withOpacity(0.05),
                      borderColor: Colors.white24,
                      enabledBorderColor: Colors.white24,
                      focusBorderColor: brandGreen,
                    ),
                    onChanged: (pin) => setState(() => otp = pin),
                    onCompleted: (pin) => setState(() => otp = pin),
                  ),
                  if (error != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      error!,
                      style: const TextStyle(
                        color: Colors.redAccent,
                        fontSize: 12,
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: (otp.length == 6 && !verifying)
                          ? _verify
                          : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: brandGreen,
                      ),
                      child: verifying
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text(
                              "Verify",
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                    ),
                  ),
                  TextButton(
                    onPressed: sending ? null : _send,
                    child: Text(
                      "Resend code",
                      style: TextStyle(color: brandGreen),
                    ),
                  ),
                ],
                TextButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: const Text(
                    "Cancel",
                    style: TextStyle(color: Colors.white54),
                  ),
                ),
              ],
              ),
            ),
          ),
        ),
        ),
      ),
    );
  }
}

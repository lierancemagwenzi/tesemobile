import 'package:flutter/material.dart';
import 'package:smacredit/src/helpers/Validator.dart';
import 'package:smacredit/src/widgets/PhoneInputField.dart';
import 'package:smacredit/src/brand/app_brand.dart';

/// Prompts for a new email or phone number to add to the account (see the
/// caller in client_pofile.dart — this only collects the value; sending/
/// verifying the OTP and actually saving it happen afterward). Returns the
/// entered identifier, or null if cancelled.
///
/// A plain full screen rather than a modal dialog: Scaffold resizes around
/// the keyboard natively, whereas the dialog version kept getting its input
/// field pushed off-screen when the keyboard opened, even after constraining
/// its height and wrapping it in a scroll view.
Future<String?> showAddIdentifierDialog(
  BuildContext context, {
  required bool isEmail,
  bool isChange = false,
}) {
  return Navigator.of(context).push<String>(
    MaterialPageRoute(
      builder: (_) => AddIdentifierScreen(isEmail: isEmail, isChange: isChange),
    ),
  );
}

class AddIdentifierScreen extends StatefulWidget {
  final bool isEmail;
  final bool isChange;
  const AddIdentifierScreen({
    super.key,
    required this.isEmail,
    this.isChange = false,
  });

  @override
  State<AddIdentifierScreen> createState() => _AddIdentifierScreenState();
}

class _AddIdentifierScreenState extends State<AddIdentifierScreen> {
  static Color get brandGreen => AppBrand.primary;
  final _formKey = GlobalKey<FormState>();
  String _value = '';

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    _formKey.currentState!.save();
    Navigator.of(context).pop(_value);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: Text(
          widget.isChange
              ? (widget.isEmail ? "Change Email Address" : "Change Phone Number")
              : (widget.isEmail ? "Add Email Address" : "Add Phone Number"),
          style: const TextStyle(color: Colors.white, fontSize: 16),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  widget.isEmail ? Icons.email_outlined : Icons.phone_android_outlined,
                  color: brandGreen,
                  size: 40,
                ),
                const SizedBox(height: 16),
                Text(
                  "We'll send you a code to verify it before it's saved to your account.",
                  style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 13),
                ),
                const SizedBox(height: 24),
                widget.isEmail
                    ? TextFormField(
                        autofocus: true,
                        keyboardType: TextInputType.emailAddress,
                        style: const TextStyle(color: Colors.white),
                        cursorColor: brandGreen,
                        onSaved: (v) => _value = v!.trim(),
                        validator: (v) => Validator.validateEmail(v),
                        decoration: InputDecoration(
                          prefixIcon: const Icon(Icons.email_outlined, color: Colors.white30, size: 22),
                          hintText: "Email Address",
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
                        ),
                      )
                    : PhoneInputField(
                        accentColor: brandGreen,
                        onSaved: (v) => _value = v,
                      ),
                const SizedBox(height: 30),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _submit,
                    style: ElevatedButton.styleFrom(backgroundColor: brandGreen),
                    child: const Text(
                      "Continue",
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

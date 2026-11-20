import 'package:country_code_picker/country_code_picker.dart';
import 'package:flutter/material.dart';
import 'package:smacredit/src/brand/app_brand.dart';

/// Shared phone field for client & creator registration: a country-code picker
/// combined with a local-number field, always producing a full E.164 number
/// (e.g. "+263771234567") via [onSaved] — so the phone stored on the account
/// always includes the country code, regardless of what the user types.
class PhoneInputField extends StatefulWidget {
  final String? initialCountryCode;
  // Null means "use the current brand's color" (AppBrand.primary) — can't
  // default to that directly since default parameter values must be
  // compile-time constants, and the brand is only known at runtime.
  final Color? accentColor;
  final void Function(String) onSaved;
  final bool required;

  const PhoneInputField({
    super.key,
    this.initialCountryCode,
    this.accentColor,
    required this.onSaved,
    this.required = true,
  });

  @override
  State<PhoneInputField> createState() => _PhoneInputFieldState();
}

class _PhoneInputFieldState extends State<PhoneInputField> {
  String _dialCode = '+263';
  String _number = '';

  // Empty when nothing was typed — not just the bare dial code — so an
  // optional phone field left blank actually saves as "", not "+263".
  void _emit() => widget.onSaved(_number.isEmpty ? '' : '$_dialCode$_number');

  /// Strips formatting and a leading trunk "0" (e.g. "0771234567" -> "771234567")
  /// so it concatenates cleanly after a dial code like "+263".
  String _localDigits(String? v) =>
      (v ?? '').replaceAll(RegExp(r'\D'), '').replaceFirst(RegExp(r'^0+'), '');

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      child: Row(
        children: [
          CountryCodePicker(
            onChanged: (code) {
              _dialCode = code.dialCode ?? _dialCode;
              _emit();
            },
            // initialSelection only controls what the picker *displays* — it does
            // not update _dialCode on its own, so without this the number was
            // always built with the hardcoded '+263' default regardless of which
            // country was actually selected/shown.
            onInit: (code) {
              if (code?.dialCode != null) {
                _dialCode = code!.dialCode!;
                _emit();
              }
            },
            initialSelection: widget.initialCountryCode ?? 'ZW',
            favorite: const ['ZW', 'ZA'],
            showFlag: true,
            showDropDownButton: true,
            padding: EdgeInsets.zero,
            textStyle: const TextStyle(color: Colors.white, fontSize: 14),
          ),
          Container(width: 1, height: 24, color: Colors.white.withOpacity(0.1)),
          Expanded(
            child: TextFormField(
              style: const TextStyle(color: Colors.white),
              cursorColor: widget.accentColor ?? AppBrand.primary,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                hintText: "Phone Number",
                hintStyle: TextStyle(color: Colors.white30, fontSize: 14),
                border: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(
                  vertical: 18,
                  horizontal: 12,
                ),
              ),
              onChanged: (v) {
                _number = _localDigits(v);
                _emit();
              },
              onSaved: (v) {
                _number = _localDigits(v);
                _emit();
              },
              validator: (v) {
                final digits = (v ?? '').replaceAll(RegExp(r'\D'), '');
                if (digits.isEmpty) {
                  return widget.required ? "Phone is required" : null;
                }
                if (digits.length < 7) return "Enter a valid phone number";
                return null;
              },
            ),
          ),
        ],
      ),
    );
  }
}

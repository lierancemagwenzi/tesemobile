import 'package:flutter/material.dart';
import 'package:smacredit/src/brand/app_brand.dart';

/// Shared by client & creator registration: lets the user pick which
/// identifier (email or phone) they want to verify via OTP before
/// registering. Whichever one they verify becomes the one usable at login.
class VerifyChannelToggle extends StatelessWidget {
  final bool verifyViaPhone;
  // Null means "use the current brand's color" (AppBrand.primary) — can't
  // default to that directly since default parameter values must be
  // compile-time constants, and the brand is only known at runtime.
  final Color? accentColor;
  final ValueChanged<bool> onChanged;

  const VerifyChannelToggle({
    super.key,
    required this.verifyViaPhone,
    required this.onChanged,
    this.accentColor,
  });

  Widget _segment(String label, bool selected, VoidCallback onTap) {
    final resolvedAccent = accentColor ?? AppBrand.primary;
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? resolvedAccent : Colors.transparent,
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

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            "Verify my account via",
            style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 12),
          ),
        ),
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.05),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withOpacity(0.1)),
          ),
          child: Row(
            children: [
              _segment("Email", !verifyViaPhone, () => onChanged(false)),
              _segment("Phone", verifyViaPhone, () => onChanged(true)),
            ],
          ),
        ),
      ],
    );
  }
}

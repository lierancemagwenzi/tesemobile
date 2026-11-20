import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:smacredit/src/auth/models/sign_up_type.dart';
import 'package:smacredit/src/brand/app_brand.dart';

/// First screen shown when registration is started: choose Creator vs
/// Supporter before anything else. Creator continues into the existing
/// unchanged flow (country -> sign-up method -> details). Supporter skips
/// country entirely and goes straight to the single-screen supporter
/// registration flow.
class AccountTypeScreen extends StatelessWidget {
  const AccountTypeScreen({super.key});

  static Color get brandGreen => AppBrand.primary;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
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
                  icon: const Icon(
                    Icons.arrow_back_ios_new,
                    color: Colors.white,
                    size: 20,
                  ),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
            ),
            Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24.0),
                child: _buildGlassCard(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGlassCard(BuildContext context) {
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
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset(
                AppBrand.logoLightAsset,
                height: 70,
                errorBuilder: (c, e, s) =>
                    Icon(Icons.person_add_alt_1_rounded, color: brandGreen, size: 60),
              ),
              const SizedBox(height: 20),
              const Text(
                "JOIN TESE",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.5,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                "How would you like to join?",
                style: TextStyle(color: Colors.white70, fontSize: 14),
              ),
              const SizedBox(height: 36),
              _buildOptionButton(
                title: "I am a Creator",
                subtitle: "Publish content and earn revenue",
                icon: Icons.auto_awesome,
                color: brandGreen,
                onTap: () => Navigator.pushNamed(
                  context,
                  '/SelectCountry',
                  arguments: SignUpType.creator,
                ),
              ),
              const SizedBox(height: 16),
              _buildOptionButton(
                title: "I am a Supporter",
                subtitle: "Follow creators and access content",
                icon: Icons.favorite_border_rounded,
                color: Colors.white,
                onTap: () => Navigator.pushNamed(context, '/SupporterRegistration'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOptionButton({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.05),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white.withOpacity(0.1)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 28),
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(color: Colors.white60, fontSize: 13),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios, color: Colors.white24, size: 16),
          ],
        ),
      ),
    );
  }
}

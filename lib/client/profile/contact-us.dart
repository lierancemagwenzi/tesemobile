import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../src/auth/repository/login_repository.dart';
import 'package:smacredit/src/brand/app_brand.dart';

class ContactUsScreen extends StatefulWidget {
  const ContactUsScreen({super.key});

  @override
  State<ContactUsScreen> createState() => _ContactUsScreenState();
}

class _ContactUsScreenState extends State<ContactUsScreen> {
  final Color brandGreen = const Color(0xFF00D285);

  bool _loading = true;
  Map<String, String> _settings = const {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final result = await get_contact_us_settings();
    if (!mounted) return;
    setState(() {
      _settings = result ?? const {};
      _loading = false;
    });
  }

  String _get(String key) => _settings[key] ?? '';

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    final email = _get('email');
    final phoneNumber = _get('phone_number');
    final address = _get('address');
    final facebook = _get('facebook');
    final instagram = _get('instagram');
    final twitter = _get('twitter');

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text("Contact Us"),
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.transparent,
        iconTheme: IconThemeData(color: isDark ? Colors.white : Colors.black),
        titleTextStyle: TextStyle(
          color: isDark ? Colors.white : Colors.black,
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
      ),
      body: _loading
          ? Center(child: CircularProgressIndicator(color: brandGreen))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // 1. Hero Image or Icon
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: brandGreen.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.headset_mic_rounded,
                      size: 80,
                      color: brandGreen,
                    ),
                  ),
                  const SizedBox(height: 24),

                  Text(
                    "How can we help you?",
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : Colors.black,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    "Our team is available to assist you with any questions regarding ${AppBrand.appName}.",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: isDark ? Colors.grey[400] : Colors.grey[600],
                    ),
                  ),
                  const SizedBox(height: 40),

                  // 2. Contact Cards
                  if (email.isNotEmpty) ...[
                    _buildContactCard(
                      context,
                      icon: Icons.email_outlined,
                      title: "Email Support",
                      subtitle: email,
                      isDark: isDark,
                      onTap: () => _launchURL("mailto:$email"),
                    ),
                    const SizedBox(height: 16),
                  ],

                  if (phoneNumber.isNotEmpty) ...[
                    _buildContactCard(
                      context,
                      icon: Icons.chat_bubble_outline_rounded,
                      title: "WhatsApp",
                      subtitle: phoneNumber,
                      isDark: isDark,
                      onTap: () => _launchURL(
                        "https://wa.me/${phoneNumber.replaceAll(RegExp(r'\D'), '')}",
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],

                  if (address.isNotEmpty)
                    _buildContactCard(
                      context,
                      icon: Icons.location_on,
                      title: "Office Address",
                      subtitle: address,
                      isDark: isDark,
                      onTap: () => _launchURL(
                        "https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(address)}",
                      ),
                    ),

                  if (facebook.isNotEmpty ||
                      instagram.isNotEmpty ||
                      twitter.isNotEmpty) ...[
                    const SizedBox(height: 40),
                    // 3. Social Media Row
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (facebook.isNotEmpty)
                          _buildSocialIcon(
                            Icons.facebook,
                            "Facebook",
                            () => _launchURL(facebook),
                          ),
                        if (instagram.isNotEmpty)
                          _buildSocialIcon(
                            Icons.camera_alt_outlined,
                            "Instagram",
                            () => _launchURL(instagram),
                          ),
                        if (twitter.isNotEmpty)
                          _buildSocialIcon(
                            Icons.alternate_email,
                            "Twitter/X",
                            () => _launchURL(twitter),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
    );
  }

  Widget _buildContactCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: isDark
              ? Colors.white.withOpacity(0.05)
              : Colors.black.withOpacity(0.03),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: isDark ? Colors.white10 : Colors.black12),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: brandGreen.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: brandGreen),
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: const TextStyle(color: Colors.grey, fontSize: 14),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
          ],
        ),
      ),
    );
  }

  Widget _buildSocialIcon(IconData icon, String label, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 15),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Icon(icon, color: brandGreen, size: 28),
      ),
    );
  }

  // Helper to handle external links
  void _launchURL(String url) async {
    final Uri uri = Uri.parse(url);
    if (!await launchUrl(uri)) {
      throw 'Could not launch $url';
    }
  }
}

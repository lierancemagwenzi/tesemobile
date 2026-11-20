import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_datetime_picker_plus/flutter_datetime_picker_plus.dart';
import 'package:intl/intl.dart';
import 'package:mvc_pattern/mvc_pattern.dart';
import 'package:smacredit/src/auth/controller/LoginController.dart';
import 'package:smacredit/src/auth/models/RegistrationDocumentsModel.dart';
import 'package:smacredit/src/helpers/Message.dart';
import 'package:smacredit/src/helpers/Validator.dart';
import 'package:smacredit/src/repositories/user_repository.dart';
import 'package:smacredit/src/theme/app_theme.dart';
import 'package:smacredit/src/widgets/CustomOverlay.dart';

class BecomeCreatorScreen extends StatefulWidget {
  final RegistrationDocumentsModel documents;

  const BecomeCreatorScreen({super.key, required this.documents});

  @override
  // ignore: no_logic_in_create_state
  _BecomeCreatorScreenState createState() => _BecomeCreatorScreenState();
}

class _BecomeCreatorScreenState extends StateMVC<BecomeCreatorScreen> {
  final _formKey = GlobalKey<FormState>();

  late LoginController _con;

  _BecomeCreatorScreenState() : super(LoginController()) {
    _con = controller as LoginController;
  }

  // Required fields
  String tradingName = '';
  String businessDescription = '';
  String tradingAddress = '';
  String province = '';
  String dateOfBirth = '';

  // Optional fields
  String description = '';
  String instagramUrl = '';
  String twitterUrl = '';
  String facebookUrl = '';
  String youtubeUrl = '';
  String tiktokUrl = '';

  final dobController = TextEditingController();

  @override
  void dispose() {
    dobController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return CustomOverlay(
      loading: _con.loading,
      child: Scaffold(
        key: _con.scaffoldKey,
        backgroundColor: Colors.black,
        body: SafeArea(
          child: Column(
            children: [
              _buildAppBar(),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildHeader(),
                        const SizedBox(height: 16),
                        _buildDocumentsSummary(),
                        const SizedBox(height: 20),
                        _buildStepIndicator(),
                        const SizedBox(height: 20),
                        _buildSectionCard(
                          isDark: isDark,
                          title: "Creator Details",
                          children: [
                            _buildField(
                              hint: "Creator / Channel Name",
                              icon: Icons.badge_outlined,
                              onSaved: (v) => tradingName = v ?? '',
                              validator: (v) => Validator.validateRequired(v),
                            ),
                            const SizedBox(height: 14),
                            _buildField(
                              hint: "What type of content will you create?",
                              icon: Icons.description_outlined,
                              maxLines: 3,
                              onSaved: (v) => businessDescription = v ?? '',
                              validator: (v) => Validator.validateRequired(v),
                            ),
                            const SizedBox(height: 14),
                            _buildField(
                              hint: "Trading / Residential Address",
                              icon: Icons.home_outlined,
                              onSaved: (v) => tradingAddress = v ?? '',
                              validator: (v) => Validator.validateRequired(v),
                            ),
                            const SizedBox(height: 14),
                            _buildField(
                              hint: "Province / State",
                              icon: Icons.location_city_outlined,
                              onSaved: (v) => province = v ?? '',
                              validator: (v) => Validator.validateRequired(v),
                            ),
                            const SizedBox(height: 14),
                            _buildDateField(),
                          ],
                        ),
                        const SizedBox(height: 20),
                        _buildSectionCard(
                          isDark: isDark,
                          title: "Bio (Optional)",
                          children: [
                            _buildField(
                              hint: "Tell your audience about yourself…",
                              icon: Icons.info_outline_rounded,
                              maxLines: 4,
                              onSaved: (v) => description = v ?? '',
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        _buildSectionCard(
                          isDark: isDark,
                          title: "Social Media Links (Optional)",
                          children: [
                            _buildField(
                              hint: "Instagram URL",
                              icon: Icons.camera_alt_outlined,
                              onSaved: (v) => instagramUrl = v ?? '',
                            ),
                            const SizedBox(height: 12),
                            _buildField(
                              hint: "Twitter / X URL",
                              icon: Icons.alternate_email_rounded,
                              onSaved: (v) => twitterUrl = v ?? '',
                            ),
                            const SizedBox(height: 12),
                            _buildField(
                              hint: "Facebook URL",
                              icon: Icons.facebook_outlined,
                              onSaved: (v) => facebookUrl = v ?? '',
                            ),
                            const SizedBox(height: 12),
                            _buildField(
                              hint: "YouTube URL",
                              icon: Icons.play_circle_outline_rounded,
                              onSaved: (v) => youtubeUrl = v ?? '',
                            ),
                            const SizedBox(height: 12),
                            _buildField(
                              hint: "TikTok URL",
                              icon: Icons.music_note_outlined,
                              onSaved: (v) => tiktokUrl = v ?? '',
                            ),
                          ],
                        ),
                        const SizedBox(height: 32),
                        _buildSubmitButton(),
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAppBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 20),
            onPressed: () => Navigator.pop(context),
          ),
          const Spacer(),
          const Text(
            "Become a Creator",
            style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600),
          ),
          const Spacer(),
          const SizedBox(width: 48),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "Set Up Your Creator Profile",
          style: TextStyle(
            color: brandGreen,
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          "Fill in the details below to convert your account. Your account will be pending review after submission.",
          style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 13, height: 1.5),
        ),
      ],
    );
  }

  Widget _buildDocumentsSummary() {
    final docs = widget.documents;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: brandGreen.withOpacity(0.1),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: brandGreen.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Icon(Icons.verified_user_outlined, color: brandGreen, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Identity Verified",
                  style: TextStyle(color: brandGreen, fontWeight: FontWeight.bold, fontSize: 13),
                ),
                Text(
                  "Selfie + ${docs.type == 'idcard' ? 'National ID' : 'Passport'} uploaded successfully",
                  style: TextStyle(color: Colors.white54, fontSize: 11),
                ),
              ],
            ),
          ),
          Icon(Icons.check_circle, color: brandGreen, size: 18),
        ],
      ),
    );
  }

  Widget _buildStepIndicator() {
    return Row(
      children: [
        _stepDot(label: "Identity", done: true, active: false),
        Expanded(child: Container(height: 1, color: brandGreen.withOpacity(0.4))),
        _stepDot(label: "Details", done: false, active: true),
      ],
    );
  }

  Widget _stepDot({required String label, required bool done, required bool active}) {
    return Column(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: active ? brandGreen : brandGreen.withOpacity(0.4),
          ),
          child: Icon(
            done ? Icons.check : Icons.edit_note,
            color: Colors.white,
            size: 16,
          ),
        ),
        const SizedBox(height: 4),
        Text(label, style: TextStyle(color: active ? brandGreen : Colors.white38, fontSize: 10)),
      ],
    );
  }

  Widget _buildSectionCard({
    required bool isDark,
    required String title,
    required List<Widget> children,
  }) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.06),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withOpacity(0.12)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title.toUpperCase(),
                style: TextStyle(
                  color: Colors.white.withOpacity(0.45),
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 16),
              ...children,
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildField({
    required String hint,
    required IconData icon,
    int maxLines = 1,
    FormFieldSetter<String>? onSaved,
    FormFieldValidator<String>? validator,
  }) {
    return TextFormField(
      maxLines: maxLines,
      onSaved: onSaved,
      validator: validator,
      style: const TextStyle(color: Colors.white, fontSize: 14),
      cursorColor: brandGreen,
      decoration: InputDecoration(
        prefixIcon: Icon(icon, color: Colors.white30, size: 20),
        hintText: hint,
        hintStyle: const TextStyle(color: Colors.white30, fontSize: 13),
        filled: true,
        fillColor: Colors.white.withOpacity(0.05),
        contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.white.withOpacity(0.1)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: brandGreen, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Colors.redAccent, width: 1),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Colors.redAccent, width: 1.5),
        ),
        errorStyle: const TextStyle(color: Colors.redAccent),
      ),
    );
  }

  Widget _buildDateField() {
    return TextFormField(
      controller: dobController,
      readOnly: true,
      onTap: () {
        DatePicker.showDatePicker(
          context,
          showTitleActions: true,
          minTime: DateTime.now().subtract(const Duration(days: 36500)),
          maxTime: DateTime.now().subtract(const Duration(days: 6570)),
          onConfirm: (date) {
            dobController.text = DateFormat("yyyy-MM-dd").format(date);
            setState(() => dateOfBirth = dobController.text);
          },
          currentTime: DateTime.now().subtract(const Duration(days: 6935)),
          locale: LocaleType.en,
        );
      },
      validator: (v) => (v == null || v.isEmpty) ? 'Date of birth is required' : null,
      onSaved: (v) => dateOfBirth = v ?? '',
      style: const TextStyle(color: Colors.white, fontSize: 14),
      cursorColor: brandGreen,
      decoration: InputDecoration(
        prefixIcon: const Icon(Icons.cake_outlined, color: Colors.white30, size: 20),
        suffixIcon: const Icon(Icons.calendar_today_outlined, color: Colors.white30, size: 18),
        hintText: "Date of Birth",
        hintStyle: const TextStyle(color: Colors.white30, fontSize: 13),
        filled: true,
        fillColor: Colors.white.withOpacity(0.05),
        contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.white.withOpacity(0.1)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: brandGreen, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Colors.redAccent),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Colors.redAccent, width: 1.5),
        ),
        errorStyle: const TextStyle(color: Colors.redAccent),
      ),
    );
  }

  Widget _buildSubmitButton() {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: ElevatedButton(
        onPressed: _submit,
        style: ElevatedButton.styleFrom(
          backgroundColor: brandGreen,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          elevation: 0,
        ),
        child: const Text(
          "CONVERT TO CREATOR",
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, letterSpacing: 1.2),
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    _formKey.currentState!.save();

    final docs = widget.documents;
    final body = <String, dynamic>{
      'tradingName': tradingName,
      'businessDescription': businessDescription,
      'tradingAddress': tradingAddress,
      'province': province,
      'dateOfBirth': dateOfBirth,
      'selfie': docs.selfie.fileLink,
      if (docs.idFront?.fileLink != null) 'national_id_front': docs.idFront!.fileLink,
      if (docs.idBack?.fileLink != null) 'national_id_back': docs.idBack!.fileLink,
      if (docs.passport?.fileLink != null) 'passport': docs.passport!.fileLink,
      if (description.isNotEmpty) 'description': description,
      if (instagramUrl.isNotEmpty) 'instagram_url': instagramUrl,
      if (twitterUrl.isNotEmpty) 'twitter_url': twitterUrl,
      if (facebookUrl.isNotEmpty) 'facebook_url': facebookUrl,
      if (youtubeUrl.isNotEmpty) 'youtube_url': youtubeUrl,
      if (tiktokUrl.isNotEmpty) 'tiktok_url': tiktokUrl,
    };

    final success = await _con.convertToCreator(body);

    if (!mounted) return;

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Account converted successfully! Your account is pending review."),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context, true);
    } else {
      CustomMessageHandler().showErrorSnakeBar(
        _con.scaffoldKey.currentContext!,
        "Failed to convert account. Please check your details and try again.",
      );
    }
  }
}

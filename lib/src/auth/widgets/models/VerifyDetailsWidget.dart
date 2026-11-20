import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_datetime_picker_plus/flutter_datetime_picker_plus.dart';
import 'package:intl/intl.dart';
import 'package:mvc_pattern/mvc_pattern.dart';
import 'package:smacredit/src/auth/models/RegDetailsModel.dart';
import 'package:smacredit/src/auth/widgets/models/RegisterDetailsWidget.dart';
import 'package:smacredit/src/auth/widgets/models/id_details.dart';
import 'package:smacredit/src/repositories/user_repository.dart';
import 'package:smacredit/src/widgets/CustomOverlay.dart';

import '../../../helpers/Message.dart';
import '../../../helpers/Validator.dart';
import '../../../widgets/CustomButtons.dart';
import '../../controller/LoginController.dart';
import '../../models/RegistrationDocumentsModel.dart';
import 'package:smacredit/src/brand/app_brand.dart';

class VerifyDetailsWidget extends StatefulWidget {
  final RegistrationDocumentsModel registrationDocumentsModel;

  const VerifyDetailsWidget({
    Key? key,
    required this.registrationDocumentsModel,
  }) : super(key: key);

  @override
  _VerifyDetailsWidgetState createState() => _VerifyDetailsWidgetState();
}

class _VerifyDetailsWidgetState extends StateMVC<VerifyDetailsWidget> {
  late LoginController _con;

  _VerifyDetailsWidgetState() : super(LoginController()) {
    _con = controller as LoginController;
  }

  // Brand colours — matches client_login.dart
  final Color brandGreen = AppBrand.primary;

  final _formKey = GlobalKey<FormState>();

  DateTime? selectedDate;
  String firstName = '';
  String lastName = '';
  String nationality = '';
  String idNumber = '';
  String gender = 'Male';
  String dob = '';
  String title = 'Mr';
  String tradingAddress = '';

  final firstNameController = TextEditingController();
  final lastNameController = TextEditingController();
  final nationalityController = TextEditingController();
  final idNumberController = TextEditingController();
  final dobController = TextEditingController();
  final tradingAddressController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _extract();
  }

  @override
  void dispose() {
    firstNameController.dispose();
    lastNameController.dispose();
    nationalityController.dispose();
    idNumberController.dispose();
    dobController.dispose();
    tradingAddressController.dispose();
    super.dispose();
  }

  Future<void> _extract() async {
    final extractIdModel = id_details.value;
    if (extractIdModel == null) return;

    try {
      if (extractIdModel.dob != null) {
        final birthDate = DateFormat('dd/MM/yyyy').parse(extractIdModel.dob!);
        dobController.text = DateFormat('yyyy-MM-dd').format(birthDate);
      }
    } catch (e) {
      if (kDebugMode) print(e);
    }

    idNumberController.text = extractIdModel.idNumber ?? '';
    setState(() {});
  }

  void _onNext() {
    if (_con.loading) return;
    if (!_formKey.currentState!.validate()) return;
    _formKey.currentState!.save();

    if (widget.registrationDocumentsModel.country == null) {
      CustomMessageHandler().showErrorSnakeBar(
        _con.scaffoldKey.currentContext!,
        'Nationality is required',
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RegisterDetailsWidget(
          registrationDocumentsModel: widget.registrationDocumentsModel,
          regDetailsModel: RegDetailsModel(
            firstName: firstName,
            lastName: lastName,
            gender: gender,
            nationality: nationality,
            title: title,
            dob: dob,
            nationalIdentification: idNumber,
            country: widget.registrationDocumentsModel.country,
            province: 'Harare',
            tradingAddress: tradingAddress,
            tradingName: '$firstName$lastName',
            telephoneNumber: '',
            businessDescription: '$firstName$lastName',
          ),
        ),
      ),
    );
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
              // Back button
              Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  icon: const Icon(Icons.arrow_back_ios_new,
                      color: Colors.white, size: 20),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 24, vertical: 8),
                  child: _buildGlassCard(isDark),
                ),
              ),
              _buildNextButton(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGlassCard(bool isDark) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(30),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(isDark ? 0.05 : 0.08),
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: Colors.white.withOpacity(0.2)),
          ),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildBranding(),
                const SizedBox(height: 28),

                // Title dropdown
                _buildDropdown<String>(
                  hint: 'Title',
                  icon: Icons.person_outline,
                  value: title,
                  items: ['Mr', 'Mrs', 'Ms', 'Dr'],
                  itemLabel: (v) => v,
                  onChanged: (v) => setState(() => title = v!),
                ),
                const SizedBox(height: 14),

                // First name
                _buildField(
                  hint: 'First Name',
                  icon: Icons.badge_outlined,
                  controller: firstNameController,
                  onSaved: (v) => firstName = v ?? '',
                  validator: Validator.validateRequired,
                ),
                const SizedBox(height: 14),

                // Last name
                _buildField(
                  hint: 'Last Name',
                  icon: Icons.badge_outlined,
                  controller: lastNameController,
                  onSaved: (v) => lastName = v ?? '',
                  validator: Validator.validateRequired,
                ),
                const SizedBox(height: 14),

                // ID number
                _buildField(
                  hint: 'ID Number',
                  icon: Icons.credit_card_outlined,
                  controller: idNumberController,
                  onSaved: (v) => idNumber = v ?? '',
                  validator: Validator.validateRequired,
                ),
                const SizedBox(height: 14),

                // Gender dropdown
                _buildDropdown<String>(
                  hint: 'Gender',
                  icon: Icons.wc_outlined,
                  value: gender,
                  items: ['Male', 'Female'],
                  itemLabel: (v) => v,
                  onChanged: (v) => setState(() => gender = v!),
                ),
                const SizedBox(height: 14),

                // Residential address
                _buildField(
                  hint: 'Residential Address',
                  icon: Icons.home_outlined,
                  controller: tradingAddressController,
                  onSaved: (v) => tradingAddress = v ?? '',
                  validator: Validator.validateRequired,
                ),
                const SizedBox(height: 14),

                // Date of birth
                _buildDateField(),

                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBranding() {
    return Column(
      children: [
        Image.asset(
          AppBrand.logoLightAsset,
          height: 60,
          errorBuilder: (_, __, ___) =>
              Icon(Icons.verified_user_outlined, color: brandGreen, size: 50),
        ),
        const SizedBox(height: 14),
        const Text(
          'Verify Your Details',
          style: TextStyle(
            color: Colors.white,
            fontSize: 22,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.1,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Please confirm your information to complete registration.',
          textAlign: TextAlign.center,
          style: TextStyle(
              color: Colors.white.withOpacity(0.6), fontSize: 13, height: 1.4),
        ),
      ],
    );
  }

  Widget _buildField({
    required String hint,
    required IconData icon,
    TextEditingController? controller,
    FormFieldSetter<String>? onSaved,
    FormFieldValidator<String>? validator,
    bool readOnly = false,
    VoidCallback? onTap,
    Widget? suffixIcon,
  }) {
    return TextFormField(
      controller: controller,
      readOnly: readOnly,
      onTap: onTap,
      onSaved: onSaved,
      validator: validator,
      style: const TextStyle(color: Colors.white, fontSize: 14),
      cursorColor: brandGreen,
      decoration: _inputDecoration(icon, hint, suffixIcon: suffixIcon),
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
            dobController.text = DateFormat('yyyy-MM-dd').format(date);
            setState(() => selectedDate = date);
          },
          currentTime: DateTime.now().subtract(const Duration(days: 6935)),
          locale: LocaleType.en,
        );
      },
      onSaved: (v) => dob = v ?? '',
      validator: Validator.validateRequired,
      style: const TextStyle(color: Colors.white, fontSize: 14),
      cursorColor: brandGreen,
      decoration: _inputDecoration(
        Icons.cake_outlined,
        'Date of Birth',
        suffixIcon: const Icon(Icons.calendar_today_outlined,
            color: Colors.white30, size: 18),
      ),
    );
  }

  Widget _buildDropdown<T>({
    required String hint,
    required IconData icon,
    required T value,
    required List<T> items,
    required String Function(T) itemLabel,
    required ValueChanged<T?> onChanged,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          isExpanded: true,
          dropdownColor: const Color(0xFF1A1A1A),
          icon: const Icon(Icons.keyboard_arrow_down, color: Colors.white30),
          value: value,
          hint: Row(
            children: [
              Icon(icon, color: Colors.white30, size: 20),
              const SizedBox(width: 12),
              Text(hint,
                  style: const TextStyle(color: Colors.white30, fontSize: 14)),
            ],
          ),
          items: items.map((item) {
            return DropdownMenuItem<T>(
              value: item,
              child: Text(itemLabel(item),
                  style: const TextStyle(color: Colors.white, fontSize: 14)),
            );
          }).toList(),
          onChanged: onChanged,
          selectedItemBuilder: (_) => items.map((item) {
            return Row(
              children: [
                Icon(icon, color: Colors.white30, size: 20),
                const SizedBox(width: 12),
                Text(itemLabel(item),
                    style: const TextStyle(
                        color: Colors.white, fontSize: 14)),
              ],
            );
          }).toList(),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(IconData icon, String hint,
      {Widget? suffixIcon}) {
    return InputDecoration(
      prefixIcon: Icon(icon, color: Colors.white30, size: 20),
      suffixIcon: suffixIcon,
      hintText: hint,
      hintStyle: const TextStyle(color: Colors.white30, fontSize: 14),
      filled: true,
      fillColor: Colors.white.withOpacity(0.05),
      contentPadding:
          const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: Colors.white.withOpacity(0.1)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Colors.white54),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Colors.redAccent),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Colors.redAccent),
      ),
      errorStyle: const TextStyle(color: Colors.redAccent),
    );
  }

  Widget _buildNextButton() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 28),
      child: CustomButtons.filledButton(
        text: 'NEXT',
        callback: _onNext,
      ),
    );
  }
}

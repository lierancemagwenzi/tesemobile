import 'package:flutter/material.dart';
import 'package:smacredit/client/respository/client_repositoy.dart';
import 'package:smacredit/src/helpers/Message.dart';
import 'package:smacredit/src/models/UserModel.dart';
import 'package:smacredit/src/repositories/user_repository.dart';

class PersonalDetailsScreen extends StatefulWidget {
  final User user;
  const PersonalDetailsScreen({super.key, required this.user});

  @override
  State<PersonalDetailsScreen> createState() => _PersonalDetailsScreenState();
}

class _PersonalDetailsScreenState extends State<PersonalDetailsScreen> {
  static const Color teseGreen = Color(0xFF52B681);

  final _formKey = GlobalKey<FormState>();
  bool _editing = false;
  bool _saving = false;

  late final TextEditingController _nameCtrl;
  late final TextEditingController _lastnameCtrl;
  late final TextEditingController _phoneCtrl;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.user.name ?? '');
    _lastnameCtrl = TextEditingController(text: widget.user.lastname ?? '');
    _phoneCtrl = TextEditingController(text: widget.user.phone ?? '');
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _lastnameCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    final ok = await update_client_profile({
      'name': _nameCtrl.text.trim(),
      'lastname': _lastnameCtrl.text.trim(),
      'phone': _phoneCtrl.text.trim(),
    });

    if (!mounted) return;
    setState(() => _saving = false);

    if (ok) {
      // Patch the in-memory user so the rest of the app reflects the change
      final updated = currentuser.value.user?.copyWith(
        name: _nameCtrl.text.trim(),
        lastname: _lastnameCtrl.text.trim(),
        phone: _phoneCtrl.text.trim(),
      );
      if (updated != null) {
        currentuser.value = currentuser.value.copyWith(user: updated);
        // ignore: invalid_use_of_protected_member, invalid_use_of_visible_for_testing_member
        currentuser.notifyListeners();
      }
      setState(() => _editing = false);
      CustomMessageHandler()
          .showSuccessSnakeBar(context, 'Profile updated successfully');
    } else {
      CustomMessageHandler()
          .showErrorSnakeBar(context, 'Failed to update profile. Try again.');
    }
  }

  void _cancelEdit() {
    _nameCtrl.text = widget.user.name ?? '';
    _lastnameCtrl.text = widget.user.lastname ?? '';
    _phoneCtrl.text = widget.user.phone ?? '';
    setState(() => _editing = false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        leading: IconButton(
          icon: Icon(Icons.arrow_back,
              color: isDark ? Colors.white : Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Personal Details',
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.bold,
            color: isDark ? Colors.white : Colors.black,
          ),
        ),
        actions: [
          if (!_editing)
            IconButton(
              icon: const Icon(Icons.edit_outlined, color: teseGreen),
              tooltip: 'Edit',
              onPressed: () => setState(() => _editing = true),
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            children: [
              const SizedBox(height: 20),

              // Editable fields
              _buildField(
                context,
                isDark: isDark,
                icon: Icons.person_outline,
                label: 'First Name',
                controller: _nameCtrl,
                editing: _editing,
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Required' : null,
              ),
              _buildField(
                context,
                isDark: isDark,
                icon: Icons.person_outline,
                label: 'Last Name',
                controller: _lastnameCtrl,
                editing: _editing,
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Required' : null,
              ),
           _buildReadOnly(

                context,
                isDark: isDark,
                icon: Icons.phone_outlined,
                label: 'Phone Number',
                value: widget.user.phone ?? '',
              ),

              // Read-only fields
              _buildReadOnly(
                context,
                isDark: isDark,
                icon: Icons.email_outlined,
                label: 'Email Address',
                value: widget.user.email ?? '',
              ),

              const SizedBox(height: 30),

              if (_editing) ...[
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: teseGreen,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: _saving ? null : _save,
                    child: _saving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                                color: Colors.white, strokeWidth: 2),
                          )
                        : const Text(
                            'Save Changes',
                            style: TextStyle(
                                fontSize: 15, fontWeight: FontWeight.bold),
                          ),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: isDark ? Colors.white70 : Colors.black54,
                      side: BorderSide(
                          color: isDark ? Colors.white24 : Colors.black26),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: _saving ? null : _cancelEdit,
                    child: const Text('Cancel',
                        style: TextStyle(fontSize: 15)),
                  ),
                ),
              ],

              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildField(
    BuildContext context, {
    required bool isDark,
    required IconData icon,
    required String label,
    required TextEditingController controller,
    required bool editing,
    TextInputType keyboardType = TextInputType.text,
    FormFieldValidator<String>? validator,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: isDark ? Colors.grey[900] : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: editing
              ? teseGreen.withOpacity(0.6)
              : (isDark ? Colors.grey[800]! : Colors.grey[200]!),
        ),
        boxShadow: [
          if (!isDark)
            BoxShadow(
              color: Colors.black.withOpacity(0.02),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
        ],
      ),
      child: Row(
        children: [
          Icon(icon,
              color: editing
                  ? teseGreen
                  : (isDark ? Colors.white70 : Colors.black54)),
          const SizedBox(width: 16),
          Expanded(
            child: TextFormField(
              controller: controller,
              enabled: editing,
              keyboardType: keyboardType,
              validator: validator,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : Colors.black87,
                  ),
              decoration: InputDecoration(
                labelText: label,
                labelStyle: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: isDark ? Colors.white54 : Colors.black45,
                    ),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                disabledBorder: InputBorder.none,
                errorBorder: InputBorder.none,
                focusedErrorBorder: InputBorder.none,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReadOnly(
    BuildContext context, {
    required bool isDark,
    required IconData icon,
    required String label,
    required String value,
  }) {
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? Colors.grey[900] : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark ? Colors.grey[800]! : Colors.grey[200]!,
        ),
        boxShadow: [
          if (!isDark)
            BoxShadow(
              color: Colors.black.withOpacity(0.02),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
        ],
      ),
      child: Row(
        children: [
          Icon(icon, color: isDark ? Colors.white70 : Colors.black54),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: isDark ? Colors.white54 : Colors.black45,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                value.isNotEmpty ? value : 'Not set',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : Colors.black87,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

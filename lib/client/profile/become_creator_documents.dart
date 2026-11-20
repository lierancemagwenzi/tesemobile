import 'dart:io';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_liveness_detection_randomized_plugin/index.dart';
import 'package:mvc_pattern/mvc_pattern.dart';
import 'package:smacredit/client/profile/become_creator_screen.dart';
import 'package:smacredit/src/auth/models/RegistrationDocumentsModel.dart';
import 'package:smacredit/src/auth/models/UploadIDModel.dart';
import 'package:smacredit/src/auth/widgets/liveness.dart';
import 'package:smacredit/src/helpers/Message.dart';
import 'package:smacredit/src/theme/app_theme.dart';
import 'package:smacredit/src/widgets/CustomButtons.dart';
import 'package:smacredit/src/widgets/CustomOverlay.dart';
import 'package:smacredit/src/auth/controller/LoginController.dart';

class BecomeCreatorDocuments extends StatefulWidget {
  const BecomeCreatorDocuments({super.key});

  @override
  _BecomeCreatorDocumentsState createState() => _BecomeCreatorDocumentsState();
}

class _BecomeCreatorDocumentsState extends StateMVC<BecomeCreatorDocuments> {
  late LoginController _con;

  _BecomeCreatorDocumentsState() : super(LoginController()) {
    _con = controller as LoginController;
  }

  UploadIdModel? idFront;
  UploadIdModel? idBack;
  File? selfieFile;

  bool get _selfieReady => _con.selfie != null;
  bool get _docsReady => idFront != null && idBack != null;
  bool get _canProceed => _selfieReady && _docsReady;

  // ── Selfie / liveness ──────────────────────────────────────────────────────

  Future<void> _captureSelfieAndroid() async {
    final cameras = await availableCameras();
    if (!mounted) return;
    if (cameras.isEmpty) {
      CustomMessageHandler().showErrorSnakeBar(context, 'Camera not active!');
      return;
    }
    final result = await Navigator.push<File>(
      context,
      MaterialPageRoute(builder: (_) => const FaceDetectionPage()),
    );
    if (result != null) {
      setState(() => selfieFile = result);
      _con.uploadSelfie(result);
    }
  }

  Future<void> _captureSelfieIOS() async {
    final String? response = await FlutterLivenessDetectionRandomizedPlugin
        .instance
        .livenessDetection(
          context: context,
          config: LivenessDetectionConfig(
            cameraResolution: ResolutionPreset.medium,
            imageQuality: 100,
            isEnableMaxBrightness: true,
            durationLivenessVerify: 60,
            showDurationUiText: false,
            startWithInfoScreen: true,
            useCustomizedLabel: false,
          ),
          isEnableSnackBar: true,
          shuffleListWithSmileLast: true,
          isDarkMode: true,
          showCurrentStep: true,
        );
    if (response != null) {
      final file = File(response);
      setState(() => selfieFile = file);
      _con.uploadSelfie(file);
    }
  }

  void _startSelfie() {
    if (Platform.isAndroid) {
      _captureSelfieAndroid();
    } else {
      _captureSelfieIOS();
    }
  }

  // ── ID documents ───────────────────────────────────────────────────────────

  void _pickIDDocument() {
    Navigator.pushNamed(context, '/IDPicker').then((value) {
      if (value != null) {
        final files = value as List<UploadIdModel>;
        setState(() {
          idFront = files[0];
          idBack = files[1];
        });
      }
    });
  }

  // ── Proceed ────────────────────────────────────────────────────────────────

  Future<void> _proceed() async {
    final result = await _con.VerifyID({
      'selfie': _con.selfie?.fileLink,
      'id_card': idFront?.fileLink,
    });

    if (!mounted) return;

    if (result != null && result.canProceed == true) {
      final docs = RegistrationDocumentsModel(
        selfie: _con.selfie!,
        type: 'idcard',
        idFront: idFront,
        idBack: idBack,
      );
      final converted = await Navigator.push<bool>(
        context,
        MaterialPageRoute(builder: (_) => BecomeCreatorScreen(documents: docs)),
      );
      if (converted == true && mounted) {
        Navigator.pop(context, true);
      }
    } else {
      CustomMessageHandler().showErrorSnakeBar(
        context,
        'Verification failed. Ensure your photos are clear and match your ID.',
      );
    }
  }

  // ── Build ──────────────────────────────────────────────────────────────────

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
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    children: [
                      const SizedBox(height: 16),
                      _buildHeader(),
                      const SizedBox(height: 32),
                      _buildStepIndicator(),
                      const SizedBox(height: 28),
                      _buildCard(isDark),
                      const SizedBox(height: 32),
                      if (_canProceed) _buildProceedButton(),
                      const SizedBox(height: 24),
                    ],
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
      children: [
        Text(
          "IDENTITY VERIFICATION",
          style: TextStyle(
            color: brandGreen,
            fontSize: 20,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.4,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          "We need to verify your identity before activating your creator account. Please complete both steps below.",
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 13, height: 1.5),
        ),
      ],
    );
  }

  Widget _buildStepIndicator() {
    return Row(
      children: [
        _stepDot(label: "Identity", done: true, active: true),
        Expanded(child: Container(height: 1, color: Colors.white12)),
        _stepDot(label: "Details", done: false, active: false),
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
            color: active ? brandGreen : Colors.white12,
          ),
          child: Icon(
            done ? Icons.person_search : Icons.edit_note,
            color: Colors.white,
            size: 16,
          ),
        ),
        const SizedBox(height: 4),
        Text(label, style: TextStyle(color: active ? brandGreen : Colors.white38, fontSize: 10)),
      ],
    );
  }

  Widget _buildCard(bool isDark) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.06),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.white.withOpacity(0.12)),
          ),
          child: Column(
            children: [
              _buildUploadTile(
                icon: Icons.face_retouching_natural_rounded,
                title: "Liveness Check",
                subtitle: _selfieReady ? "Selfie verified ✓" : "Scan your face to verify identity",
                isDone: _selfieReady,
                onTap: _startSelfie,
              ),
              const SizedBox(height: 16),
              Divider(color: Colors.white.withOpacity(0.08)),
              const SizedBox(height: 16),
              _buildUploadTile(
                icon: Icons.badge_outlined,
                title: "ID Document",
                subtitle: _docsReady
                    ? "Front & back uploaded ✓"
                    : "Upload front and back of your National ID",
                isDone: _docsReady,
                onTap: _pickIDDocument,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildUploadTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool isDone,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: _con.loading ? null : onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.04),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isDone ? brandGreen.withOpacity(0.5) : Colors.white10,
          ),
        ),
        child: Row(
          children: [
            Container(
              height: 50,
              width: 50,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isDone ? brandGreen : Colors.white.withOpacity(0.08),
              ),
              child: Icon(isDone ? Icons.check_rounded : icon, color: Colors.white, size: 22),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: isDone ? brandGreen : Colors.white38,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios_rounded,
              color: Colors.white.withOpacity(0.2),
              size: 14,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProceedButton() {
    return SizedBox(
      width: double.infinity,
      child: CustomButtons.filledButton(
        text: 'VERIFY & CONTINUE',
        callback: _proceed,
      ),
    );
  }
}

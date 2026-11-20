import 'package:flutter/material.dart';
import 'package:smacredit/src/auth/repository/login_repository.dart';
import 'package:smacredit/src/theme/app_theme.dart';

enum _TvApproveStatus { confirming, loading, success, error }

/// Shown when the app is opened via a `/tv/approve?code=...` deep link
/// (the user scanned a QR code shown on a TV screen). Lets the already
/// signed-in user confirm or reject the TV sign-in request.
class TvApproveScreen extends StatefulWidget {
  final String code;
  const TvApproveScreen({super.key, required this.code});

  @override
  State<TvApproveScreen> createState() => _TvApproveScreenState();
}

class _TvApproveScreenState extends State<TvApproveScreen> {
  _TvApproveStatus _status = _TvApproveStatus.confirming;
  String? _message;

  Future<void> _approve() async {
    setState(() => _status = _TvApproveStatus.loading);
    final result = await tv_approve(widget.code);
    if (!mounted) return;
    setState(() {
      _status = result.success ? _TvApproveStatus.success : _TvApproveStatus.error;
      _message = result.message;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : Colors.black87;
    final subTextColor = isDark ? Colors.white70 : Colors.black54;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 30.0),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 84,
                  height: 84,
                  decoration: BoxDecoration(
                    color: brandGreen.withOpacity(0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    _status == _TvApproveStatus.success
                        ? Icons.check_circle_rounded
                        : _status == _TvApproveStatus.error
                            ? Icons.error_rounded
                            : Icons.tv_rounded,
                    color: _status == _TvApproveStatus.error ? Colors.redAccent : brandGreen,
                    size: 44,
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  _titleFor(_status),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: textColor,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  _status == _TvApproveStatus.confirming || _status == _TvApproveStatus.loading
                      ? "Someone is trying to sign in to a TV using your account. Approve this request only if it's you."
                      : (_message ?? ''),
                  textAlign: TextAlign.center,
                  style: TextStyle(color: subTextColor, fontSize: 14, height: 1.5),
                ),
                const SizedBox(height: 32),
                if (_status == _TvApproveStatus.confirming) ...[
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: _approve,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: brandGreen,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'Approve sign-in',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).maybePop(),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: textColor,
                        side: BorderSide(color: subTextColor.withOpacity(0.4)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text('Cancel'),
                    ),
                  ),
                ] else if (_status == _TvApproveStatus.loading) ...[
                  CircularProgressIndicator(color: brandGreen),
                ] else ...[
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: () => Navigator.of(context).maybePop(),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: brandGreen,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text('Done', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _titleFor(_TvApproveStatus status) {
    switch (status) {
      case _TvApproveStatus.confirming:
      case _TvApproveStatus.loading:
        return 'Sign in to TV?';
      case _TvApproveStatus.success:
        return 'TV signed in';
      case _TvApproveStatus.error:
        return 'Sign-in failed';
    }
  }
}

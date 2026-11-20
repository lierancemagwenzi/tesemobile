import 'package:flutter/material.dart';
import 'package:smacredit/client/payments/models/purchase_intent_model.dart';
import 'package:smacredit/client/payments/widgets/channel_purchase_button.dart';
import 'package:smacredit/client/payments/widgets/playlist_purchase_button.dart';
import 'package:smacredit/client/payments/widgets/video_purchase_button.dart';
import 'package:smacredit/client/respository/client_repositoy.dart';
import 'package:smacredit/src/content-creator/models/channel_model.dart';
import 'package:smacredit/src/theme/app_theme.dart';

enum _TvPurchaseStatus { loading, ready, error, submitted }

/// Shown when the app is opened via a `/pay/{code}` deep link (the user
/// scanned a QR code shown on a TV to pay for a video/channel/playlist).
/// Fetches what the TV wants to purchase, then hands off to the app's
/// existing purchase buttons to actually take payment.
class TvPurchaseScreen extends StatefulWidget {
  final String code;
  const TvPurchaseScreen({super.key, required this.code});

  @override
  State<TvPurchaseScreen> createState() => _TvPurchaseScreenState();
}

class _TvPurchaseScreenState extends State<TvPurchaseScreen> {
  _TvPurchaseStatus _status = _TvPurchaseStatus.loading;
  PurchaseIntentTarget? _target;
  bool _alreadyPaid = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final result = await get_purchase_intent(widget.code);
    if (!mounted) return;
    final intent = result.intent;
    if (intent?.target != null) {
      setState(() {
        _target = intent!.target;
        _alreadyPaid = intent.alreadyPaid;
        if (intent.expired) {
          _status = _TvPurchaseStatus.error;
          _errorMessage = 'This code has expired. Generate a new one on your TV.';
        } else {
          _status = _TvPurchaseStatus.ready;
        }
      });
      return;
    }
    setState(() {
      _status = _TvPurchaseStatus.error;
      _errorMessage = _messageFor(result.statusCode, result.message);
    });
  }

  String _messageFor(int statusCode, String? serverMessage) {
    switch (statusCode) {
      case 403:
        return "This code belongs to a different account. Sign in with the account used on your TV.";
      case 404:
        return 'This code has expired or is invalid. Generate a new one on your TV.';
      default:
        return serverMessage ?? 'Something went wrong. Try again.';
    }
  }

  void _onPurchaseComplete() {
    if (!mounted) return;
    setState(() => _status = _TvPurchaseStatus.submitted);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : Colors.black87;
    final subTextColor = isDark ? Colors.white70 : Colors.black54;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text('Pay on TV', style: TextStyle(color: textColor)),
        iconTheme: IconThemeData(color: textColor),
      ),
      body: SafeArea(child: _buildBody(textColor, subTextColor)),
    );
  }

  Widget _buildBody(Color textColor, Color subTextColor) {
    switch (_status) {
      case _TvPurchaseStatus.loading:
        return Center(child: CircularProgressIndicator(color: brandGreen));
      case _TvPurchaseStatus.error:
        return _buildMessage(
          icon: Icons.error_rounded,
          iconColor: Colors.redAccent,
          title: 'Unable to load purchase',
          message: _errorMessage ?? 'Something went wrong.',
          textColor: textColor,
          subTextColor: subTextColor,
        );
      case _TvPurchaseStatus.submitted:
        return _buildMessage(
          icon: Icons.check_circle_rounded,
          iconColor: brandGreen,
          title: 'Payment submitted',
          message: "Check your TV — it'll unlock automatically once the payment is confirmed.",
          textColor: textColor,
          subTextColor: subTextColor,
        );
      case _TvPurchaseStatus.ready:
        return _buildReady(textColor, subTextColor);
    }
  }

  Widget _buildReady(Color textColor, Color subTextColor) {
    final target = _target!;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
      child: Column(
        children: [
          const Spacer(),
          if (target.thumbnail != null && target.thumbnail!.isNotEmpty)
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.network(
                target.thumbnail!,
                width: 180,
                height: 180,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => _placeholderThumb(),
              ),
            )
          else
            _placeholderThumb(),
          const SizedBox(height: 24),
          Text(
            target.title ?? 'Content on your TV',
            textAlign: TextAlign.center,
            style: TextStyle(color: textColor, fontSize: 20, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Text(_subtitleFor(target.type), style: TextStyle(color: subTextColor, fontSize: 14)),
          const Spacer(),
          if (_alreadyPaid)
            _buildMessage(
              icon: Icons.check_circle_rounded,
              iconColor: brandGreen,
              title: 'Already purchased',
              message: 'This is already unlocked on your account.',
              textColor: textColor,
              subTextColor: subTextColor,
            )
          else
            _buildPurchaseButton(target),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _placeholderThumb() {
    return Container(
      width: 180,
      height: 180,
      decoration: BoxDecoration(
        color: brandGreen.withOpacity(0.12),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Icon(Icons.tv_rounded, color: brandGreen, size: 56),
    );
  }

  String _subtitleFor(String type) {
    switch (type) {
      case 'video':
        return 'Video purchase requested on your TV';
      case 'channel':
        return 'Channel subscription requested on your TV';
      case 'playlist':
        return 'Playlist purchase requested on your TV';
      default:
        return 'Requested on your TV';
    }
  }

  Widget _buildPurchaseButton(PurchaseIntentTarget target) {
    switch (target.type) {
      case 'video':
        return VideoPurchaseButton(
          video: Video(
            id: target.id,
            title: target.title,
            price: target.price,
            currency: target.currency,
            thumbnailUrl: target.thumbnail,
          ),
          onPurchaseComplete: _onPurchaseComplete,
        );
      case 'channel':
        return ChannelPurchaseButton(
          channel: Channel(
            id: target.id,
            name: target.title,
            subscriptionPrice: target.price,
            subscriptionCurrency: target.currency,
            coverImageUrl: target.thumbnail,
          ),
          onPurchaseComplete: _onPurchaseComplete,
        );
      case 'playlist':
        return PlaylistPurchaseButton(
          playlist: Playlist(
            id: target.id,
            title: target.title,
            price: target.price,
            currency: target.currency,
            thumbnailUrl: target.thumbnail,
          ),
          onPurchaseComplete: _onPurchaseComplete,
        );
      default:
        return const Text(
          "This content type isn't supported yet.",
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.redAccent),
        );
    }
  }

  Widget _buildMessage({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String message,
    required Color textColor,
    required Color subTextColor,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 30.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(color: iconColor.withOpacity(0.12), shape: BoxShape.circle),
              child: Icon(icon, color: iconColor, size: 44),
            ),
            const SizedBox(height: 24),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(color: textColor, fontSize: 20, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(color: subTextColor, fontSize: 14, height: 1.5),
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).maybePop(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: brandGreen,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('Done', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

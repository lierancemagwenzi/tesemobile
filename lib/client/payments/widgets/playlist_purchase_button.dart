import 'package:flutter/material.dart';
import 'package:mvc_pattern/mvc_pattern.dart';
import 'package:smacredit/client/controller/client_user_controller.dart';
import 'package:smacredit/client/payments/models/payment.dart';
import 'package:smacredit/client/payments/models/payment_response.dart';
import 'package:smacredit/client/payments/visa_matercard_payment.dart';
import 'package:smacredit/client/payments/widgets/payment_form.dart';
import 'package:smacredit/client/payments/widgets/payment_widget.dart';
import 'package:smacredit/client/payments/widgets/paystack_payment_widget.dart';
import 'package:smacredit/client/payments/widgets/qr_code_payment.dart';
import 'package:smacredit/src/brand/app_brand.dart';
import 'package:smacredit/src/content-creator/models/channel_model.dart';
import 'package:smacredit/src/helpers/Message.dart';
import 'package:smacredit/src/repositories/user_repository.dart';
import 'package:smacredit/src/utils/xhelper.dart';

class PlaylistPurchaseButton extends StatefulWidget {
  final Playlist playlist;
  final VoidCallback? onPurchaseComplete;

  const PlaylistPurchaseButton({
    super.key,
    required this.playlist,
    this.onPurchaseComplete,
  });

  @override
  StateMVC<PlaylistPurchaseButton> createState() => _PlaylistPurchaseButtonState();
}

class _PlaylistPurchaseButtonState extends StateMVC<PlaylistPurchaseButton> {
  late final ClientUserController _con;
  bool _loading = false;

  _PlaylistPurchaseButtonState() : super(ClientUserController()) {
    _con = controller as ClientUserController;
  }

  Future<void> _handleTap() async {
    UtilsHelper.ensureAuth(
      context,
      action: 'to purchase this playlist',
      onAuthenticated: _showPaymentSheet,
    );
  }

  Future<void> _showPaymentSheet() async {
    if (AppBrand.isStrima) {
      await _payWithPaystack();
      return;
    }

    final PaymentSelection? result =
        await showModalBottomSheet<PaymentSelection>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => const PaymentModal(),
    );
    if (result == null || !mounted) return;

    setState(() => _loading = true);

    final map = {
      'wallet': result.method,
      'amount': widget.playlist.price ?? 1,
      'currency': widget.playlist.currency ?? 'USD',
      'paymentDescription': 'Playlist purchase',
      'payer': currentuser.value.user?.fullname ?? '',
      'user_id': currentuser.value.user?.id,
      'playlist_id': widget.playlist.id,
      'payerMobile': result.ecoCashNumber ?? '',
    };

    final PaymentResponseWrapper? res = await _con.buyPlaylist(map);

    if (!mounted) return;
    setState(() => _loading = false);

    if (res == null) {
      CustomMessageHandler()
          .showErrorSnakeBar(context, 'Something went wrong. Try again.');
      return;
    }

    final method = result.method.toLowerCase();
    if (method == 'visa' || method == 'mastercard') {
      await Navigator.pushNamed(
        context,
        '/VisaMastercardPayment',
        arguments: VisaPaymentArgs(response: res, method: result.method),
      );
    } else if (method == 'ecocash') {
      await Navigator.pushNamed(
        context,
        '/PaymentWaitingScreen',
        arguments: result.ecoCashNumber,
      );
    } else if (method == 'zimswitch') {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => TesePaymentWebView(
            initialUrl: res.response
                    ?.paymentInitiationResponse?.paymentRedirectUrl ??
                '',
            successUrl: '',
            onPaymentSuccess: () {},
          ),
        ),
      );
    } else if (method == 'innbucks') {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => TesePaymentQR(
            paymentData:
                res.response?.paymentInitiationResponse?.paymentToken ?? '',
            amount:
                '${res.purchase?.currency ?? ''}${res.purchase?.amount?.toStringAsFixed(2) ?? '0.00'}',
            method: method,
          ),
        ),
      );
    }

    if (mounted) widget.onPurchaseComplete?.call();
  }

  Future<void> _payWithPaystack() async {
    setState(() => _loading = true);

    final map = {
      'amount': widget.playlist.price ?? 1,
      'currency': widget.playlist.currency ?? 'ZAR',
      'paymentDescription': 'Playlist purchase',
      'user_id': currentuser.value.user?.id,
      'playlist_id': widget.playlist.id,
    };

    final res = await _con.buyPlaylistPaystack(map);

    if (!mounted) return;
    setState(() => _loading = false);

    final authorizationUrl = res.data?.authorizationUrl;
    final reference = res.data?.reference;
    if (authorizationUrl == null || reference == null) {
      CustomMessageHandler().showErrorSnakeBar(
        context,
        res.errorMessage ?? 'Something went wrong. Try again.',
      );
      return;
    }

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PaystackPaymentWebView(
          authorizationUrl: authorizationUrl,
          reference: reference,
          onPaymentResult: (success) {
            Navigator.pop(context);
            if (!mounted) return;
            if (success) {
              CustomMessageHandler()
                  .showSuccessSnakeBar(context, 'Payment successful.');
              widget.onPurchaseComplete?.call();
            } else {
              CustomMessageHandler().showErrorSnakeBar(
                  context, 'Payment was not completed.');
            }
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final price = widget.playlist.price;
    final currency = widget.playlist.currency ?? (AppBrand.isStrima ? 'ZAR' : 'USD');
    final label = price != null && price > 0
        ? 'Buy · $currency ${price.toStringAsFixed(2)}'
        : 'Purchase';

    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: _loading ? null : _handleTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFFFF4B2B),
          foregroundColor: Colors.white,
          disabledBackgroundColor: const Color(0xFFFF4B2B).withValues(alpha: 0.5),
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          elevation: 0,
        ),
        child: _loading
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                    color: Colors.white, strokeWidth: 2),
              )
            : Text(
                label,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
      ),
    );
  }
}

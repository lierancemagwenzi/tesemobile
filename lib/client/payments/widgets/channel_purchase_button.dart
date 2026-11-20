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

class ChannelPurchaseButton extends StatefulWidget {
  final Channel channel;
  final VoidCallback? onPurchaseComplete;

  const ChannelPurchaseButton({
    super.key,
    required this.channel,
    this.onPurchaseComplete,
  });

  @override
  StateMVC<ChannelPurchaseButton> createState() =>
      _ChannelPurchaseButtonState();
}

class _ChannelPurchaseButtonState extends StateMVC<ChannelPurchaseButton> {
  late final ClientUserController _con;
  bool _loading = false;

  _ChannelPurchaseButtonState() : super(ClientUserController()) {
    _con = controller as ClientUserController;
  }

  Future<void> _handleTap() async {
    UtilsHelper.ensureAuth(
      context,
      action: 'to subscribe to this channel',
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
      'amount': widget.channel.subscriptionPrice ?? 1,
      'currency': widget.channel.subscriptionCurrency ?? 'USD',
      'paymentDescription': 'Channel subscription payment',
      'payer': currentuser.value.user?.fullname ?? '',
      'user_id': currentuser.value.user?.id,
      'channel_id': widget.channel.id,
      'payerMobile': result.ecoCashNumber ?? '',
    };

    final PaymentResponseWrapper? res = await _con.buyChannel(map);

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
      'amount': widget.channel.subscriptionPrice ?? 1,
      'currency': widget.channel.subscriptionCurrency ?? 'ZAR',
      'paymentDescription': 'Channel subscription payment',
      'user_id': currentuser.value.user?.id,
      'channel_id': widget.channel.id,
    };

    final res = await _con.buyChannelPaystack(map);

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
    final price = widget.channel.subscriptionPrice;
    final currency = widget.channel.subscriptionCurrency ?? (AppBrand.isStrima ? 'ZAR' : 'USD');
    final label = price != null && price > 0
        ? 'Subscribe · $currency ${price.toStringAsFixed(2)}'
        : 'Subscribe';

    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: _loading ? null : _handleTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF00D285),
          foregroundColor: Colors.white,
          disabledBackgroundColor:
              const Color(0xFF00D285).withValues(alpha: 0.5),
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

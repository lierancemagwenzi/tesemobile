import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../respository/client_repositoy.dart';

/// Strima-only Paystack checkout screen. Deliberately NOT a variant of TesePaymentWebView:
/// Paystack's callback_url is hit on both success AND failure, so reaching it can't be treated
/// as success by itself (unlike SmatPay's successUrl) — this widget intercepts the redirect,
/// then calls GET /api/payments/paystack/verify/:reference to get the real status before
/// reporting a result.
class PaystackPaymentWebView extends StatefulWidget {
  final String authorizationUrl;
  final String reference;
  final ValueChanged<bool> onPaymentResult;

  const PaystackPaymentWebView({
    super.key,
    required this.authorizationUrl,
    required this.reference,
    required this.onPaymentResult,
  });

  @override
  State<PaystackPaymentWebView> createState() =>
      _PaystackPaymentWebViewState();
}

class _PaystackPaymentWebViewState extends State<PaystackPaymentWebView> {
  late final WebViewController _controller;
  bool _isLoading = true;
  bool _isVerifying = false;

  static const String _callbackUrlMarker = '/api/payments/paystack/callback';

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (url) => setState(() => _isLoading = true),
          onPageFinished: (url) => setState(() => _isLoading = false),
          onNavigationRequest: (NavigationRequest request) {
            if (request.url.contains(_callbackUrlMarker)) {
              _verifyAndReturn();
              return NavigationDecision.prevent;
            }
            return NavigationDecision.navigate;
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.authorizationUrl));
  }

  Future<void> _verifyAndReturn() async {
    if (_isVerifying) return;
    setState(() => _isVerifying = true);
    final status = await verify_paystack_transaction(widget.reference);
    if (!mounted) return;
    widget.onPaymentResult(status == 'success');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Secure Payment"),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => _controller.reload(),
          ),
        ],
      ),
      body: Stack(
        children: [
          WebViewWidget(controller: _controller),
          if (_isLoading || _isVerifying)
            const Center(child: CircularProgressIndicator()),
        ],
      ),
    );
  }
}

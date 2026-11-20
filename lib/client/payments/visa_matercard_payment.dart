import 'package:flutter/material.dart';
import 'package:smacredit/client/payments/models/payment_response.dart';
import 'package:webview_flutter/webview_flutter.dart';

/// Bundles the args passed to the /VisaMastercardPayment route.
class VisaPaymentArgs {
  final PaymentResponseWrapper response;
  final String method; // 'visa' | 'mastercard'

  const VisaPaymentArgs({required this.response, required this.method});
}

class VisMasterCardPayment extends StatefulWidget {
  final PaymentResponseWrapper response;
  final String method;

  const VisMasterCardPayment({
    super.key,
    required this.response,
    required this.method,
  });

  @override
  State<VisMasterCardPayment> createState() => _VisMasterCardPaymentState();
}

class _VisMasterCardPaymentState extends State<VisMasterCardPayment> {
  late final WebViewController _controller;
  bool _isLoading = true;

  String get _url {
    final p = widget.response.response?.paymentInitiationResponse;
    if (widget.method.toLowerCase() == 'mastercard') {
      return p?.paymentMasterCardSkinnedUrl ?? '';
    }
    return p?.paymentVisaSkinnedUrl ?? '';
  }

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (_) => setState(() => _isLoading = true),
          onPageFinished: (_) => setState(() => _isLoading = false),
          onWebResourceError: (_) => setState(() => _isLoading = false),
        ),
      )
      ..loadRequest(Uri.parse(_url.isNotEmpty ? _url : 'about:blank'));
  }

  @override
  Widget build(BuildContext context) {
    final title =
        widget.method[0].toUpperCase() + widget.method.substring(1);
    return Scaffold(
      appBar: AppBar(
        centerTitle: false,
        title: Text(title),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => _controller.reload(),
          ),
        ],
      ),
      body: Stack(
        children: [
          if (_url.isNotEmpty)
            WebViewWidget(controller: _controller)
          else
            const Center(child: Text('Payment URL not available.')),
          if (_isLoading && _url.isNotEmpty)
            const Center(
              child: CircularProgressIndicator(color: Color(0xFF00D285)),
            ),
        ],
      ),
    );
  }
}

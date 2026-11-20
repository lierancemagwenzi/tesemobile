import 'dart:io';
import 'package:flutter/material.dart';
import 'package:smacredit/client/payments/visa_matercard_payment.dart';
import 'package:intl/intl.dart';
import 'package:smacredit/client/payments/models/payment.dart';
import 'package:smacredit/client/payments/models/payment_response.dart';
import 'package:smacredit/client/payments/widgets/payment_form.dart';
import 'package:smacredit/client/payments/widgets/payment_widget.dart';
import 'package:smacredit/client/payments/widgets/paystack_payment_widget.dart';
import 'package:smacredit/client/payments/widgets/qr_code_payment.dart';
import 'package:smacredit/client/respository/client_repositoy.dart';
import 'package:smacredit/client/subscriptions/models/active_subscription_model.dart';
import 'package:smacredit/client/subscriptions/models/plans_model.dart';
import 'package:smacredit/src/helpers/Message.dart';
import 'package:smacredit/src/repositories/user_repository.dart';
import 'package:smacredit/src/theme/app_theme.dart';
import 'package:smacredit/src/brand/app_brand.dart';

class SubscriptionScreen extends StatefulWidget {
  const SubscriptionScreen({super.key});

  @override
  State<SubscriptionScreen> createState() => _SubscriptionScreenState();
}

class _SubscriptionScreenState extends State<SubscriptionScreen> {
  bool _loading = true;
  UserSubscriptionResponse? _subResponse;
  SubscriptionResponse? _plansResponse;
  int? _purchasingPlanId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final results = await Future.wait([
      get_my_subscription(),
      get_subscription_plans(),
    ]);
    if (!mounted) return;
    setState(() {
      _subResponse = results[0] as UserSubscriptionResponse?;
      _plansResponse = results[1] as SubscriptionResponse?;
      _loading = false;
    });
  }

  Future<void> _subscribe(SubscriptionPlan plan) async {
    if (AppBrand.isStrima) {
      await _subscribeWithPaystack(plan);
      return;
    }

    final PaymentSelection? result = await showModalBottomSheet<PaymentSelection>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => const PaymentModal(),
    );
    if (result == null) return;

    setState(() => _purchasingPlanId = plan.id);

    final PaymentResponseWrapper? res = await buy_subscription({
      'plan_id': plan.id,
      'wallet': result.method,
      'payer': currentuser.value.user?.fullname ?? '',
      'payerMobile': result.ecoCashNumber ?? '',
      'currency': plan.currency,
      'amount': plan.amount,
    });

    setState(() => _purchasingPlanId = null);

    if (!mounted) return;

    if (res == null) {
      CustomMessageHandler().showErrorSnakeBar(context, 'Payment failed. Please try again.');
      return;
    }

    _handlePaymentResult(result, res);
  }

  Future<void> _subscribeWithPaystack(SubscriptionPlan plan) async {
    setState(() => _purchasingPlanId = plan.id);

    final res = await buy_subscription_paystack({
      'plan_id': plan.id,
      'currency': plan.currency,
      'amount': plan.amount,
    });

    setState(() => _purchasingPlanId = null);

    if (!mounted) return;

    final authorizationUrl = res.data?.authorizationUrl;
    final reference = res.data?.reference;
    if (authorizationUrl == null || reference == null) {
      CustomMessageHandler().showErrorSnakeBar(
        context,
        res.errorMessage ?? 'Payment failed. Please try again.',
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
            } else {
              CustomMessageHandler().showErrorSnakeBar(
                  context, 'Payment was not completed.');
            }
          },
        ),
      ),
    ).then((_) => _load());
  }

  void _handlePaymentResult(PaymentSelection sel, PaymentResponseWrapper res) {
    final method = sel.method.toLowerCase();
    if (method == 'visa' || method == 'mastercard') {
      Navigator.pushNamed(
        context,
        '/VisaMastercardPayment',
        arguments: VisaPaymentArgs(response: res, method: sel.method),
      ).then((_) => _load());
    } else if (method == 'ecocash') {
      Navigator.pushNamed(
        context,
        '/PaymentWaitingScreen',
        arguments: sel.ecoCashNumber,
      ).then((_) => _load());
    } else if (method == 'zimswitch') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => TesePaymentWebView(
            initialUrl:
                res.response?.paymentInitiationResponse?.paymentRedirectUrl ?? '',
            successUrl: '',
            onPaymentSuccess: () {},
          ),
        ),
      ).then((_) => _load());
    } else if (method == 'innbucks') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => TesePaymentQR(
            paymentData:
                res.response?.paymentInitiationResponse?.paymentToken ?? '',
            amount: res.response?.paymentInitiationResponse?.paymentId ?? '',
            method: method,
          ),
        ),
      ).then((_) => _load());
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : Colors.black;
    final subTextColor = isDark ? Colors.white70 : Colors.black54;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
        centerTitle: true,
        title: Text(
          'My Subscription',
          style: TextStyle(
              color: textColor, fontSize: 16, fontWeight: FontWeight.w600),
        ),
        leading: BackButton(color: textColor),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_subResponse?.hasSubscription == true &&
                        _subResponse!.subscription != null) ...[
                      _ActiveSubscriptionCard(
                        sub: _subResponse!.subscription!,
                        isDark: isDark,
                        textColor: textColor,
                        subTextColor: subTextColor,
                      ),
                    ] else ...[
                      _NoSubscriptionBanner(isDark: isDark),
                      const SizedBox(height: 28),
                      Text(
                        'Available Plans',
                        style: TextStyle(
                          color: textColor,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 14),
                      if (_plansResponse == null || _plansResponse!.plans.isEmpty)
                        Center(
                          child: Padding(
                            padding: const EdgeInsets.only(top: 20),
                            child: Text('No plans available.',
                                style: TextStyle(color: subTextColor)),
                          ),
                        )
                      else
                        ..._plansResponse!.plans.map(
                          (plan) => _PlanCard(
                            plan: plan,
                            isDark: isDark,
                            textColor: textColor,
                            subTextColor: subTextColor,
                            isPurchasing: _purchasingPlanId == plan.id,
                            onSubscribe: () => _subscribe(plan),
                          ),
                        ),
                    ],
                  ],
                ),
              ),
            ),
    );
  }
}

// ── Active subscription card ─────────────────────────────────────────────────

class _ActiveSubscriptionCard extends StatelessWidget {
  final UserSubscription sub;
  final bool isDark;
  final Color textColor;
  final Color subTextColor;

  const _ActiveSubscriptionCard({
    required this.sub,
    required this.isDark,
    required this.textColor,
    required this.subTextColor,
  });

  @override
  Widget build(BuildContext context) {
    final expiry = sub.expiryDate;
    final expiryStr = expiry != null
        ? DateFormat('dd MMM yyyy').format(expiry)
        : 'No expiry';
    final isActive = sub.status.toLowerCase() == 'active';

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [brandGreen, const Color(0xFF00A86B)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: brandGreen.withOpacity(0.3),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.verified_rounded, color: Colors.white, size: 22),
              const SizedBox(width: 8),
              Text(
                sub.plan?.name ?? '${AppBrand.appName} Subscription',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  isActive ? 'Active' : sub.status,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          if (sub.plan?.description.isNotEmpty == true) ...[
            Text(
              sub.plan!.description,
              style: TextStyle(
                  color: Colors.white.withOpacity(0.85), fontSize: 13),
            ),
            const SizedBox(height: 16),
          ],
          _row(Icons.payments_outlined,
              '${sub.currency} ${sub.amount.toStringAsFixed(2)}'),
          const SizedBox(height: 8),
          _row(Icons.calendar_today_outlined, 'Expires $expiryStr'),
          const SizedBox(height: 8),
          _row(Icons.payment_outlined, sub.paymentMethod),
        ],
      ),
    );
  }

  Widget _row(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, color: Colors.white70, size: 16),
        const SizedBox(width: 8),
        Text(text,
            style: const TextStyle(color: Colors.white, fontSize: 13)),
      ],
    );
  }
}

// ── No-subscription banner ────────────────────────────────────────────────────

class _NoSubscriptionBanner extends StatelessWidget {
  final bool isDark;
  const _NoSubscriptionBanner({required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1C1C1E) : Colors.grey.shade100,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.black12),
      ),
      child: Column(
        children: [
          Icon(Icons.workspace_premium_outlined,
              size: 48, color: brandGreen),
          const SizedBox(height: 12),
          const Text(
            'No Active Subscription',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          Text(
            'Subscribe to unlock premium content and exclusive features.',
            textAlign: TextAlign.center,
            style: TextStyle(
                color: isDark ? Colors.white60 : Colors.black54,
                fontSize: 13,
                height: 1.5),
          ),
        ],
      ),
    );
  }
}

// ── Plan card ─────────────────────────────────────────────────────────────────

class _PlanCard extends StatelessWidget {
  final SubscriptionPlan plan;
  final bool isDark;
  final Color textColor;
  final Color subTextColor;
  final bool isPurchasing;
  final VoidCallback onSubscribe;

  const _PlanCard({
    required this.plan,
    required this.isDark,
    required this.textColor,
    required this.subTextColor,
    required this.isPurchasing,
    required this.onSubscribe,
  });

  @override
  Widget build(BuildContext context) {
    final durationLabel = plan.durationDays == 30
        ? 'Monthly'
        : plan.durationDays == 365
            ? 'Yearly'
            : '${plan.durationDays} days';

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1C1C1E) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? Colors.white12 : Colors.black12,
        ),
        boxShadow: isDark
            ? []
            : [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: brandGreen.withOpacity(0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.workspace_premium_outlined,
                color: brandGreen, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(plan.name,
                        style: TextStyle(
                            color: textColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 15)),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: brandGreen.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(durationLabel,
                          style: TextStyle(
                              color: brandGreen,
                              fontSize: 11,
                              fontWeight: FontWeight.w600)),
                    ),
                  ],
                ),
                if (plan.description.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(plan.description,
                      style: TextStyle(color: subTextColor, fontSize: 12),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis),
                ],
                const SizedBox(height: 6),
                Text(
                  '${plan.currency} ${plan.amount.toStringAsFixed(2)}',
                  style: TextStyle(
                      color: brandGreen,
                      fontWeight: FontWeight.bold,
                      fontSize: 14),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          isPurchasing
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2))
              : ElevatedButton(
                  onPressed: onSubscribe,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: brandGreen,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    elevation: 0,
                  ),
                  child: const Text('Subscribe',
                      style: TextStyle(
                          fontSize: 13, fontWeight: FontWeight.w600)),
                ),
        ],
      ),
    );
  }
}

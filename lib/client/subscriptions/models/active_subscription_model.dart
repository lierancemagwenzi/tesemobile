import 'package:smacredit/client/subscriptions/models/plans_model.dart';

class UserSubscriptionResponse {
  final bool hasSubscription;
  final UserSubscription? subscription;

  UserSubscriptionResponse({
    required this.hasSubscription,
    this.subscription,
  });

  factory UserSubscriptionResponse.fromJson(Map<String, dynamic> json) {
    return UserSubscriptionResponse(
      hasSubscription: json['has_subscription'] ?? false,
      subscription: json['subscription'] != null
          ? UserSubscription.fromJson(json['subscription'])
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'has_subscription': hasSubscription,
      'subscription': subscription?.toJson(),
    };
  }
}

class UserSubscription {
  final int id;
  final int userId;
  final int planId;
  final String reference;
  final String paymentMethod;
  final double amount;
  final String currency;
  final String status;
  final DateTime? expiryDate;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final SubscriptionPlan? plan;

  UserSubscription({
    required this.id,
    required this.userId,
    required this.planId,
    required this.reference,
    required this.paymentMethod,
    required this.amount,
    required this.currency,
    required this.status,
    this.expiryDate,
    this.createdAt,
    this.updatedAt,
    this.plan,
  });

  factory UserSubscription.fromJson(Map<String, dynamic> json) {
    return UserSubscription(
      id: json['id'] ?? 0,
      userId: json['user_id'] ?? 0,
      planId: json['plan_id'] ?? 0,
      reference: json['reference'] ?? '',
      paymentMethod: json['payment_method'] ?? '',
      amount: double.tryParse(json['amount']?.toString() ?? '') ?? 0.0,
      currency: json['currency'] ?? '',
      status: json['status'] ?? '',
      expiryDate: json['expiry_date'] != null
          ? DateTime.tryParse(
        json['expiry_date'].toString().replaceFirst(' ', 'T'),
      )
          : null,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(
        json['createdAt'].toString().replaceFirst(' ', 'T'),
      )
          : null,
      updatedAt: json['updatedAt'] != null
          ? DateTime.tryParse(
        json['updatedAt'].toString().replaceFirst(' ', 'T'),
      )
          : null,
      plan: json['plan'] != null
          ? SubscriptionPlan.fromJson(json['plan'])
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'plan_id': planId,
      'reference': reference,
      'payment_method': paymentMethod,
      'amount': amount,
      'currency': currency,
      'status': status,
      'expiry_date': expiryDate?.toIso8601String(),
      'createdAt': createdAt?.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
      'plan': plan?.toJson(),
    };
  }
}
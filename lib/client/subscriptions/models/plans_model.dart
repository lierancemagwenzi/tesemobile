class SubscriptionResponse {
  final bool enabled;
  final List<SubscriptionPlan> plans;

  SubscriptionResponse({
    required this.enabled,
    required this.plans,
  });

  factory SubscriptionResponse.fromJson(Map<String, dynamic> json) {
    return SubscriptionResponse(
      enabled: json['enabled'] ?? false,
      plans: (json['plans'] as List<dynamic>?)
          ?.map((e) => SubscriptionPlan.fromJson(e))
          .toList() ??
          [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'enabled': enabled,
      'plans': plans.map((e) => e.toJson()).toList(),
    };
  }
}

class SubscriptionPlan {
  final int id;
  final String name;
  final String description;
  final double amount;
  final String currency;
  final int durationDays;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  SubscriptionPlan({
    required this.id,
    required this.name,
    required this.description,
    required this.amount,
    required this.currency,
    required this.durationDays,
    this.createdAt,
    this.updatedAt,
  });

  factory SubscriptionPlan.fromJson(Map<String, dynamic> json) {
    return SubscriptionPlan(
      id: json['id'] ?? 0,
      name: json['name'] ?? '',
      description: json['description'] ?? '',
      amount: double.tryParse(json['amount']?.toString() ?? '') ?? 0.0,
      currency: json['currency'] ?? '',
      durationDays: json['duration_days'] ?? 0,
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
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'amount': amount,
      'currency': currency,
      'duration_days': durationDays,
      'createdAt': createdAt?.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
    };
  }
}
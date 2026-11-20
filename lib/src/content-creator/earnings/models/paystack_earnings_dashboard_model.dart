/// One bucket of GET /api/creator/paystack-earnings-dashboard's monthlyEarnings series — always
/// 12 entries, oldest first, zero-filled for months with no sales.
class MonthlyEarning {
  final String month; // 'YYYY-MM'
  final String label; // e.g. 'Aug 2026'
  final double total;

  MonthlyEarning({required this.month, required this.label, required this.total});

  factory MonthlyEarning.fromJson(Map<String, dynamic> json) {
    return MonthlyEarning(
      month: json['month'] as String? ?? '',
      label: json['label'] as String? ?? '',
      total: (json['total'] as num?)?.toDouble() ?? 0,
    );
  }
}

class PaystackEarningsDashboard {
  final String currency;
  final double totalEarnings;
  final double currentMonthEarnings;
  final double previousMonthEarnings;
  final double earningsGrowthPercent;
  final List<MonthlyEarning> monthlyEarnings;

  PaystackEarningsDashboard({
    required this.currency,
    required this.totalEarnings,
    required this.currentMonthEarnings,
    required this.previousMonthEarnings,
    required this.earningsGrowthPercent,
    required this.monthlyEarnings,
  });

  factory PaystackEarningsDashboard.fromJson(Map<String, dynamic> json) {
    return PaystackEarningsDashboard(
      currency: json['currency'] as String? ?? 'ZAR',
      totalEarnings: (json['totalEarnings'] as num?)?.toDouble() ?? 0,
      currentMonthEarnings: (json['currentMonthEarnings'] as num?)?.toDouble() ?? 0,
      previousMonthEarnings: (json['previousMonthEarnings'] as num?)?.toDouble() ?? 0,
      earningsGrowthPercent: (json['earningsGrowthPercent'] as num?)?.toDouble() ?? 0,
      monthlyEarnings: (json['monthlyEarnings'] as List<dynamic>? ?? [])
          .map((e) => MonthlyEarning.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

/// GET /api/creator/payout-balance response — how much of a creator's Paystack earnings is
/// actually available to request as a payout right now.
class PayoutBalance {
  final String currency;
  final double totalEarnings;
  final double availableBalance;
  final double minPayoutAmount;

  PayoutBalance({
    required this.currency,
    required this.totalEarnings,
    required this.availableBalance,
    required this.minPayoutAmount,
  });

  factory PayoutBalance.fromJson(Map<String, dynamic> json) {
    return PayoutBalance(
      currency: json['currency'] as String? ?? 'ZAR',
      totalEarnings: (json['totalEarnings'] as num?)?.toDouble() ?? 0,
      availableBalance: (json['availableBalance'] as num?)?.toDouble() ?? 0,
      minPayoutAmount: (json['minPayoutAmount'] as num?)?.toDouble() ?? 0,
    );
  }
}

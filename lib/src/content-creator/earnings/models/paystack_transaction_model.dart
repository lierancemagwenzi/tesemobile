/// One row from GET /api/creator/paystack-transactions — a single sale (video, channel
/// subscription, or playlist purchase) attributed to the logged-in creator.
class PaystackTransaction {
  final String? title;
  final double amount;
  final String currency;
  final String status;
  final DateTime? date;
  final String? reference;
  final String type; // 'video' | 'channel' | 'playlist'
  final String? buyer;

  PaystackTransaction({
    this.title,
    required this.amount,
    required this.currency,
    required this.status,
    this.date,
    this.reference,
    required this.type,
    this.buyer,
  });

  factory PaystackTransaction.fromJson(Map<String, dynamic> json) {
    return PaystackTransaction(
      title: json['title'] as String?,
      amount: (json['amount'] as num?)?.toDouble() ?? 0,
      currency: json['currency'] as String? ?? '',
      status: json['status'] as String? ?? '',
      date: json['date'] != null ? DateTime.tryParse(json['date']) : null,
      reference: json['reference'] as String?,
      type: json['type'] as String? ?? '',
      buyer: json['buyer'] as String?,
    );
  }
}

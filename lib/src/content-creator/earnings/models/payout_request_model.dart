/// One row from GET/POST /api/creator/payout-requests — a creator's payout request and its
/// current lifecycle state ('pending' | 'paid' | 'rejected').
class PayoutRequest {
  final int? id;
  final double amount;
  final String currency;
  final String status;
  final String? reference;
  final String bankAccountName;
  final String bankAccountNumber;
  final String bankName;
  final String? bankCode;
  final String? adminNote;
  final DateTime? processedAt;
  final DateTime? createdAt;

  PayoutRequest({
    this.id,
    required this.amount,
    required this.currency,
    required this.status,
    this.reference,
    required this.bankAccountName,
    required this.bankAccountNumber,
    required this.bankName,
    this.bankCode,
    this.adminNote,
    this.processedAt,
    this.createdAt,
  });

  factory PayoutRequest.fromJson(Map<String, dynamic> json) {
    return PayoutRequest(
      id: json['id'] as int?,
      amount: double.tryParse('${json['amount']}') ?? 0,
      currency: json['currency'] as String? ?? 'ZAR',
      status: json['status'] as String? ?? 'pending',
      reference: json['reference'] as String?,
      bankAccountName: json['bank_account_name'] as String? ?? '',
      bankAccountNumber: json['bank_account_number'] as String? ?? '',
      bankName: json['bank_name'] as String? ?? '',
      bankCode: json['bank_code'] as String?,
      adminNote: json['admin_note'] as String?,
      processedAt: json['processed_at'] != null ? DateTime.tryParse(json['processed_at']) : null,
      createdAt: json['createdAt'] != null ? DateTime.tryParse(json['createdAt']) : null,
    );
  }
}

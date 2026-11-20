/// A creator's saved payout bank account (GET/POST /api/creator/bank-details).
class CreatorBankDetail {
  final String accountHolderName;
  final String accountNumber;
  final String bankName;
  final String? bankCode;

  CreatorBankDetail({
    required this.accountHolderName,
    required this.accountNumber,
    required this.bankName,
    this.bankCode,
  });

  factory CreatorBankDetail.fromJson(Map<String, dynamic> json) {
    return CreatorBankDetail(
      accountHolderName: json['account_holder_name'] as String? ?? '',
      accountNumber: json['account_number'] as String? ?? '',
      bankName: json['bank_name'] as String? ?? '',
      bankCode: json['bank_code'] as String?,
    );
  }
}

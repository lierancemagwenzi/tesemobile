class PaymentResponseWrapper {
  final ResponseData? response;
  final PurchaseData? purchase;

  PaymentResponseWrapper({this.response, this.purchase});

  factory PaymentResponseWrapper.fromJson(Map<String, dynamic> json) {
    return PaymentResponseWrapper(
      response: json['response'] != null
          ? ResponseData.fromJson(json['response'])
          : null,
      purchase: json['purchase'] != null
          ? PurchaseData.fromJson(json['purchase'])
          : null,
    );
  }
}

class ResponseData {
  final AuthData? auth;
  final PaymentInitiationResponse? paymentInitiationResponse;

  ResponseData({this.auth, this.paymentInitiationResponse});

  factory ResponseData.fromJson(Map<String, dynamic> json) {
    return ResponseData(
      auth: json['auth'] != null ? AuthData.fromJson(json['auth']) : null,
      paymentInitiationResponse: json['paymentInitiationResponse'] != null
          ? PaymentInitiationResponse.fromJson(
              json['paymentInitiationResponse'],
            )
          : null,
    );
  }
}

class AuthData {
  final String? token;
  final UserData? user;
  final ErrorResponse? errorResponse;

  AuthData({this.token, this.user, this.errorResponse});

  factory AuthData.fromJson(Map<String, dynamic> json) {
    return AuthData(
      token: json['token'],
      user: json['user'] != null ? UserData.fromJson(json['user']) : null,
      errorResponse: json['errorResponse'] != null
          ? ErrorResponse.fromJson(json['errorResponse'])
          : null,
    );
  }
}

class UserData {
  final int? id;
  final String? email;
  final String? role;
  final String? token;

  UserData({this.id, this.email, this.role, this.token});

  factory UserData.fromJson(Map<String, dynamic> json) {
    return UserData(
      id: json['id'],
      email: json['email'],
      role: json['role'],
      token: json['token'],
    );
  }
}

class ErrorResponse {
  final String? errorMessage;
  final int? statusCode;

  ErrorResponse({this.errorMessage, this.statusCode});

  factory ErrorResponse.fromJson(Map<String, dynamic> json) {
    return ErrorResponse(
      errorMessage: json['errorMessage'],
      statusCode: json['statusCode'],
    );
  }
}

class PaymentInitiationResponse {
  final String? status;
  final String? paymentId;
  final String? paymentRedirectUrl;
  final String? paymentCode;
  final String? paymentApplicationID;
  final dynamic paymentTokenExpiry;
  final String? paymentResponseMessage;
  final String? paymentToken;
  final String? paymentZimSwitchSkinnedUrl;
  final String? paymentVisaSkinnedUrl;
  final String? paymentMasterCardSkinnedUrl;

  PaymentInitiationResponse({
    this.status,
    this.paymentId,
    this.paymentRedirectUrl,
    this.paymentCode,
    this.paymentApplicationID,
    this.paymentTokenExpiry,
    this.paymentResponseMessage,
    this.paymentToken,
    this.paymentZimSwitchSkinnedUrl,
    this.paymentVisaSkinnedUrl,
    this.paymentMasterCardSkinnedUrl,
  });

  factory PaymentInitiationResponse.fromJson(Map<String, dynamic> json) {
    return PaymentInitiationResponse(
      status: json['status'],
      paymentId: json['paymentId'],
      paymentRedirectUrl: json['paymentRedirectUrl'],
      paymentCode: json['paymentCode'],
      paymentToken: json['paymentToken'],
      paymentApplicationID: json['paymentApplicationID'],
      paymentTokenExpiry: json['paymentTokenExpiry'],
      paymentResponseMessage: json['paymentResponseMessage'],
      paymentZimSwitchSkinnedUrl: json['paymentZimSwitchSkinnedUrl'],
      paymentVisaSkinnedUrl: json['paymentVisaSkinnedUrl'],
      paymentMasterCardSkinnedUrl: json['paymentMasterCardSkinnedUrl'],
    );
  }
}

/// Response shape from the strima-only Paystack purchase endpoints
/// (buy-video-paystack, buy-channel-paystack, buy-playlist-paystack,
/// subscriptions/purchase-paystack) — deliberately a separate, simpler model from
/// PaymentResponseWrapper/ResponseData above rather than trying to force-fit it into
/// SmatPay's nested {auth, response:{paymentInitiationResponse}} shape, since it's
/// genuinely a different response contract, not a variant of the same one.
class PaystackPaymentResponse {
  final String? authorizationUrl;
  final String? reference;
  final PurchaseData? purchase;

  PaystackPaymentResponse({this.authorizationUrl, this.reference, this.purchase});

  factory PaystackPaymentResponse.fromJson(Map<String, dynamic> json) {
    final response = json['response'] as Map<String, dynamic>?;
    // Subscriptions come back under 'subscription', everything else under 'purchase' —
    // both are the same *_purchase/platform_subscription row shape server-side.
    final purchaseJson = (json['purchase'] ?? json['subscription']) as Map<String, dynamic>?;
    return PaystackPaymentResponse(
      authorizationUrl: response?['authorization_url'],
      reference: response?['reference'],
      purchase: purchaseJson != null ? PurchaseData.fromJson(purchaseJson) : null,
    );
  }
}

class PurchaseData {
  final int? id;
  final int? userId;
  final int? videoId;
  final String? reference;
  final double? amount;
  final String? paymentMethod;
  final String? status;
  final String? currency;
  final String? createdAt;
  final String? updatedAt;

  PurchaseData({
    this.id,
    this.userId,
    this.videoId,
    this.reference,
    this.amount,
    this.paymentMethod,
    this.status,
    this.currency,
    this.createdAt,
    this.updatedAt,
  });

  factory PurchaseData.fromJson(Map<String, dynamic> json) {
    return PurchaseData(
      id: json['id'],
      userId: json['user_id'],
      videoId: json['video_id'],
      reference: json['reference'],
      amount: json['amount']?.toDouble(), // Safely convert int to double
      paymentMethod: json['payment_method'],
      status: json['status'],
      currency: json['currency'],
      createdAt: json['createdAt'],
      updatedAt: json['updatedAt'],
    );
  }
}

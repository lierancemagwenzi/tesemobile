/// The content a TV wants the signed-in phone to pay for, as returned by
/// `GET /purchase-intents/:code` (`target: {type, id, title, price,
/// currency, thumbnail}`). `type` is one of 'video', 'channel', 'playlist'
/// (also 'event' server-side, not yet supported by the TV-purchase screen).
class PurchaseIntentTarget {
  final String type;
  final int id;
  final String? title;
  final double? price;
  final String? currency;
  final String? thumbnail;

  PurchaseIntentTarget({
    required this.type,
    required this.id,
    this.title,
    this.price,
    this.currency,
    this.thumbnail,
  });

  factory PurchaseIntentTarget.fromJson(Map<String, dynamic> json) {
    return PurchaseIntentTarget(
      type: json['type'] as String? ?? '',
      id: json['id'] is int
          ? json['id'] as int
          : int.tryParse('${json['id']}') ?? 0,
      title: json['title'] as String?,
      price: json['price'] == null
          ? null
          : double.tryParse(json['price'].toString()),
      currency: json['currency'] as String?,
      thumbnail: json['thumbnail'] as String?,
    );
  }
}

class PurchaseIntentModel {
  final PurchaseIntentTarget? target;
  final bool expired;
  final bool alreadyPaid;

  PurchaseIntentModel({
    this.target,
    this.expired = false,
    this.alreadyPaid = false,
  });

  factory PurchaseIntentModel.fromJson(Map<String, dynamic> json) {
    return PurchaseIntentModel(
      target: json['target'] != null
          ? PurchaseIntentTarget.fromJson(
              json['target'] as Map<String, dynamic>,
            )
          : null,
      expired: json['expired'] == true,
      alreadyPaid: json['already_paid'] == true,
    );
  }
}

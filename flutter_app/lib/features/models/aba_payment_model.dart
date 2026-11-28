class AbaPaymentModel {
  final String transactionId;
  final String orderId;
  final String orderNumber;
  final double amount;
  final String currency;
  final String status; // PENDING | PAID | FAILED | EXPIRED | CANCELLED
  final String qrString;
  final String qrImage;
  final String deeplink;
  final DateTime? expiresAt;
  final DateTime? paidAt;

  const AbaPaymentModel({
    required this.transactionId,
    required this.orderId,
    required this.orderNumber,
    required this.amount,
    required this.currency,
    required this.status,
    required this.qrString,
    required this.qrImage,
    required this.deeplink,
    this.expiresAt,
    this.paidAt,
  });

  factory AbaPaymentModel.fromJson(Map<String, dynamic> json) {
    final paymentMap =
        json['payment'] is Map<String, dynamic> ? json['payment'] as Map<String, dynamic> : json;

    return AbaPaymentModel(
      transactionId: (paymentMap['transactionId'] ?? '').toString(),
      orderId: (paymentMap['orderId'] ?? '').toString(),
      orderNumber: (paymentMap['orderNumber'] ?? paymentMap['orderId'] ?? '').toString(),
      amount: (paymentMap['amount'] as num?)?.toDouble() ?? 0.0,
      currency: (paymentMap['currency'] ?? 'USD').toString(),
      status: (paymentMap['status'] ?? 'PENDING').toString().toUpperCase(),
      qrString: (paymentMap['qrString'] ?? '').toString(),
      qrImage: (paymentMap['qrImage'] ?? '').toString(),
      deeplink: (paymentMap['deeplink'] ?? '').toString(),
      expiresAt: paymentMap['expiresAt'] != null
          ? DateTime.tryParse(paymentMap['expiresAt'].toString())
          : null,
      paidAt: paymentMap['paidAt'] != null
          ? DateTime.tryParse(paymentMap['paidAt'].toString())
          : null,
    );
  }

  AbaPaymentModel copyWith({
    String? status,
    DateTime? paidAt,
  }) {
    return AbaPaymentModel(
      transactionId: transactionId,
      orderId: orderId,
      orderNumber: orderNumber,
      amount: amount,
      currency: currency,
      status: status ?? this.status,
      qrString: qrString,
      qrImage: qrImage,
      deeplink: deeplink,
      expiresAt: expiresAt,
      paidAt: paidAt ?? this.paidAt,
    );
  }
}

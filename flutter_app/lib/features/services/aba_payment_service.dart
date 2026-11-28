import '../../core/core.dart';
import '../models/aba_payment_model.dart';

class AbaPaymentService {
  AbaPaymentService(this._api);
  final ApiClient _api;

  Future<AbaPaymentModel> createQrPayment({
    required String orderId,
    String? currency,
  }) async {
    final json = await _api.post('/payments/aba/create-qr', data: {
      'orderId': orderId,
      if (currency != null && currency.isNotEmpty) 'currency': currency,
    });
    return AbaPaymentModel.fromJson(json);
  }

  Future<AbaPaymentModel> checkPaymentStatus(String transactionId) async {
    final json = await _api.get('/payments/$transactionId/status');
    return AbaPaymentModel.fromJson(json);
  }

  Future<String> cancelPayment(String transactionId) async {
    final json = await _api.post('/payments/$transactionId/cancel');
    final paymentMap = json['payment'] as Map<String, dynamic>?;
    return (paymentMap?['status'] ?? 'CANCELLED').toString().toUpperCase();
  }
}

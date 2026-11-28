import '../models/aba_payment_model.dart';
import '../services/aba_payment_service.dart';

class AbaPaymentRepository {
  final AbaPaymentService _service;

  AbaPaymentRepository(this._service);

  Future<AbaPaymentModel> createQr({
    required String orderId,
    String? currency,
  }) {
    return _service.createQrPayment(orderId: orderId, currency: currency);
  }

  Future<AbaPaymentModel> getStatus(String transactionId) {
    return _service.checkPaymentStatus(transactionId);
  }

  Future<String> cancel(String transactionId) {
    return _service.cancelPayment(transactionId);
  }
}

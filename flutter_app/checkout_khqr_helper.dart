import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'lib/core/core.dart';
import 'lib/features/payment/controllers/aba_payment_controller.dart';
import 'lib/features/repositories/aba_payment_repository.dart';
import 'lib/features/screens/khqr_payment_screen.dart';
import 'lib/features/services/aba_payment_service.dart';

Future<void> openAbaKhqrCheckout({
  required BuildContext context,
  required String orderId,
  String? currency,
}) async {
  final api = context.read<ApiClient>();
  final service = AbaPaymentService(api);
  final repo = AbaPaymentRepository(service);
  final controller = AbaPaymentController(repo);

  await Navigator.of(context).push(
    MaterialPageRoute(
      builder:
          (_) => KhqrPaymentScreen(
            controller: controller,
            orderId: orderId,
            currency: currency,
          ),
    ),
  );

  controller.dispose();
}

import 'package:flutter/material.dart';
import '../models/aba_payment_model.dart';

class PaymentResultScreen extends StatelessWidget {
  final AbaPaymentModel payment;

  const PaymentResultScreen({super.key, required this.payment});

  @override
  Widget build(BuildContext context) {
    final isPaid = payment.status == 'PAID';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Payment Result'),
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Icon(
                isPaid ? Icons.check_circle : Icons.error_outline,
                size: 76,
                color: isPaid ? Colors.green : Colors.orange.shade700,
              ),
              const SizedBox(height: 16),
              Text(
                isPaid ? 'Payment Successful' : 'Payment ${payment.status}',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                isPaid
                    ? 'Your KHQR payment has been verified and your order is confirmed.'
                    : 'Your payment was not completed (${payment.status}).',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.black54),
              ),
              const SizedBox(height: 24),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      _row('Order Number', payment.orderNumber),
                      const Divider(),
                      _row('Transaction ID', payment.transactionId),
                      const Divider(),
                      _row(
                        'Amount',
                        '${payment.currency == 'KHR' ? payment.amount.toStringAsFixed(0) : payment.amount.toStringAsFixed(2)} ${payment.currency}',
                      ),
                      const Divider(),
                      _row('Status', payment.status),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () {
                  Navigator.of(context).popUntil((route) => route.isFirst);
                },
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: const Text('Continue Shopping'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _row(String k, String v) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(k, style: const TextStyle(color: Colors.black54)),
          Text(v, style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

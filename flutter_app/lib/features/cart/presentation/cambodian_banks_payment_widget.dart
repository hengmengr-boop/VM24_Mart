import 'package:flutter/material.dart';

class CambodianBanksPaymentWidget extends StatelessWidget {
  const CambodianBanksPaymentWidget({
    super.key,
    required this.amount,
    required this.selectedMethod,
    required this.onSelectMethod,
    required this.onSuccess,
    required this.onFail,
  });

  final double amount;
  final String selectedMethod;
  final ValueChanged<String> onSelectMethod;
  final VoidCallback onSuccess;
  final ValueChanged<String> onFail;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFF39A85A),
          width: 2.5,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF39A85A).withValues(alpha: 0.3),
            blurRadius: 12,
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: const Color(0xFF39A85A),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Center(
              child: Text('COD', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 11)),
            ),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Cash on Delivery (COD)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFF1E2D24))),
                SizedBox(height: 2),
                Text('Pay upon item arrival & confirm via Telegram', style: TextStyle(color: Colors.grey, fontSize: 11.5)),
              ],
            ),
          ),
          const Icon(Icons.check_circle_rounded, color: Color(0xFF39A85A)),
        ],
      ),
    );
  }
}

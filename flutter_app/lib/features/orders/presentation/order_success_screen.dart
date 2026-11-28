import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/core.dart';

class OrderSuccessScreen extends StatelessWidget {
  const OrderSuccessScreen({super.key, required this.order});
  final Order order;

  Future<void> _sendInvoiceToTelegram(BuildContext context) async {
    final itemsText = order.items.map((i) => '• ${i.name} ${i.variantLabel != null ? '(${i.variantLabel})' : ''} x ${i.quantity} = ${money(i.price * i.quantity)}').join('\n');
    final dateStr = order.createdAt?.toLocal().toString().split('.').first ?? '';
    final fixedTotal = order.itemsPrice + 0.50;

    final invoiceText = Uri.encodeComponent('''
📋 វិក្កយបត្របញ្ជាទិញ (ORDER INVOICE)
──────────────────
🆔 លេខវិក្កយបត្រ: #${order.orderNumber}
👤 អតិថិជន: ${order.shippingAddress.fullName}
📞 ទូរស័ព្ទ: ${order.shippingAddress.phone}
📍 ទីតាំងដឹកជញ្ជូន: ${order.shippingAddress.line1}, ${order.shippingAddress.city}
──────────────────
🛒 មុខទំនិញ (Items):
$itemsText
──────────────────
💵 សរុបរង: ${money(order.itemsPrice)}
🚚 សេវាដឹកជញ្ជូន: ${money(0.50)}
💰 *សរុបចុងក្រោយ: ${money(fixedTotal)}*
📅 កាលបរិច្ឆេទ: $dateStr
──────────────────
🙏 សូមអរគុណសម្រាប់ការបញ្ជាទិញ!
''');
    final url = Uri.parse('https://t.me/RAhengmeng369?text=$invoiceText');
    try {
      if (await canLaunchUrl(url)) {
        await launchUrl(url, mode: LaunchMode.externalApplication);
      } else {
        await launchUrl(url, mode: LaunchMode.platformDefault);
      }
    } catch (e) {
      if (context.mounted) {
        showSnack(context, 'Could not open Telegram: $e', error: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final dateStr = order.createdAt?.toLocal().toString().split('.').first ?? '';
    final fixedTotal = order.itemsPrice + 0.50;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7F6),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 500),
            child: Card(
              margin: const EdgeInsets.all(12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
              clipBehavior: Clip.antiAlias,
              child: ListView(
                children: [
                  // Top Green Banner
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                    color: const Color(0xFF00965E),
                    child: Row(
                      children: [
                        const Icon(Icons.check_circle_outline_rounded, color: Colors.white, size: 24),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Text('ការកម្ម៉ង់ទទួលបានជោគជ័យ!', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                        ),
                        IconButton(
                          icon: const Icon(Icons.telegram, color: Colors.white),
                          onPressed: () => _sendInvoiceToTelegram(context),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, color: Colors.white),
                          onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
                        ),
                      ],
                    ),
                  ),

                  // Store Info & Invoice Number
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: const Color(0xFF143D2B),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Center(
                                child: Text('VM', style: TextStyle(color: Color(0xFFC7F36A), fontWeight: FontWeight.w900, fontSize: 16)),
                              ),
                            ),
                            const SizedBox(width: 12),
                            const Text('VM24 Online Mart', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: Color(0xFF1E2D24))),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Text('លេខវិក្កយបត្រ : #${order.orderNumber}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF1E2D24))),
                        const SizedBox(height: 2),
                        Text('កាលបរិច្ឆេទ: $dateStr', style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
                        const SizedBox(height: 20),

                        // Customer Info Card
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF7F8F2),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: Colors.grey.shade200),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('ព័ត៌មានអតិថិជន', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF143D2B))),
                              const SizedBox(height: 10),
                              _infoRow('ឈ្មោះ:', order.shippingAddress.fullName),
                              const SizedBox(height: 6),
                              _infoRow('ទូរស័ព្ទ:', order.shippingAddress.phone),
                              const SizedBox(height: 6),
                              _infoRow('ទីតាំងដឹកជញ្ជូន:', '${order.shippingAddress.line1}, ${order.shippingAddress.city}'),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),

                        // Items Section Title
                        const Text('បញ្ជីទំនិញបញ្ជាទិញ', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15, color: Color(0xFF1E2D24))),
                        const SizedBox(height: 10),

                        // Table Header
                        Container(
                          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Row(
                            children: [
                              Expanded(flex: 3, child: Text('ទំនិញ', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.grey))),
                              Expanded(flex: 1, child: Text('ទំហំ', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.grey), textAlign: TextAlign.center)),
                              Expanded(flex: 1, child: Text('ចំនួន', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.grey), textAlign: TextAlign.center)),
                              Expanded(flex: 1, child: Text('តម្លៃ', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.grey), textAlign: TextAlign.end)),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),

                        // Item Rows
                        for (final item in order.items) ...[
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                            child: Row(
                              children: [
                                Expanded(
                                  flex: 3,
                                  child: Row(
                                    children: [
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(8),
                                        child: SizedBox(width: 36, height: 36, child: AppImage(url: item.image, fit: BoxFit.cover)),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(item.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                            if (item.variantLabel != null)
                                              Text(item.variantLabel!, style: TextStyle(color: Colors.grey.shade600, fontSize: 11)),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const Expanded(flex: 1, child: Text('-', style: TextStyle(fontSize: 12), textAlign: TextAlign.center)),
                                Expanded(flex: 1, child: Text('x${item.quantity}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold), textAlign: TextAlign.center)),
                                Expanded(flex: 1, child: Text(money(item.price * item.quantity), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13), textAlign: TextAlign.end)),
                              ],
                            ),
                          ),
                          const Divider(height: 12),
                        ],
                        const SizedBox(height: 10),

                        // Subtotal & Shipping Summary
                        _summaryRow('តម្លៃទំនិញ', money(order.itemsPrice)),
                        const SizedBox(height: 6),
                        _summaryRow('ថ្លៃដឹកជញ្ជូន', money(0.50)),
                        const Divider(height: 16),
                        _summaryRow('សរុបចុងក្រោយ', money(fixedTotal), isBold: true, color: const Color(0xFF00965E)),
                        const SizedBox(height: 24),

                        // Bottom Action Buttons
                        Row(
                          children: [
                            Expanded(
                              flex: 6,
                              child: FilledButton.icon(
                                onPressed: () => _sendInvoiceToTelegram(context),
                                icon: const Icon(Icons.telegram, color: Colors.white),
                                label: const Text('ផ្ញើវិក្កយបត្រទៅ Admin', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                style: FilledButton.styleFrom(
                                  backgroundColor: const Color(0xFF0088CC),
                                  foregroundColor: Colors.white,
                                  minimumSize: const Size.fromHeight(50),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              flex: 5,
                              child: OutlinedButton.icon(
                                onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
                                icon: const Icon(Icons.shopping_bag_outlined, size: 16),
                                label: const Text('បន្តការទិញ', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: const Color(0xFF143D2B),
                                  side: const BorderSide(color: Color(0xFF143D2B), width: 1.5),
                                  minimumSize: const Size.fromHeight(50),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _infoRow(String label, String val) => Row(
        children: [
          Text(label, style: TextStyle(color: Colors.grey.shade600, fontSize: 13, fontWeight: FontWeight.bold)),
          const SizedBox(width: 8),
          Expanded(child: Text(val, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF1E2D24)))),
        ],
      );

  Widget _summaryRow(String label, String value, {bool isBold = false, Color? color}) => Row(
        children: [
          Text(label, style: TextStyle(color: isBold ? const Color(0xFF1E2D24) : Colors.grey.shade600, fontSize: isBold ? 15 : 13, fontWeight: FontWeight.bold)),
          const Spacer(),
          Text(value, style: TextStyle(fontWeight: FontWeight.w900, fontSize: isBold ? 18 : 14, color: color ?? const Color(0xFF1E2D24))),
        ],
      );
}

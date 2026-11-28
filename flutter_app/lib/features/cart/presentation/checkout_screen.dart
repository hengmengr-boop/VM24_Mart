import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/core.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../../auth/presentation/login_screen.dart';
import '../../notifications/data/notifications_cubit.dart';
import '../../orders/data/order_service.dart';
import '../../orders/data/orders_cubit.dart';
import '../../orders/presentation/order_success_screen.dart';
import '../../profile/data/addresses_cubit.dart';
import '../cubit/cart_cubit.dart';
import 'aba_payment_widget.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  String? _addressId;
  String _paymentMethod = 'cod'; // 'cod' or 'aba'
  bool _placing = false;
  bool _voucherApplied = false;
  double _discountAmount = 0.0;

  final _voucherCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  @override
  void dispose() {
    _voucherCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Address? _selected(List<Address> list) {
    if (list.isEmpty) return null;
    for (final a in list) {
      if (a.id == _addressId) return a;
    }
    return list.firstWhere((a) => a.isDefault, orElse: () => list.first);
  }

  void _applyVoucher(double subtotal) {
    final code = _voucherCtrl.text.trim().toUpperCase();
    if (code == 'VM24' || code == 'DISCOUNT10') {
      setState(() {
        _voucherApplied = true;
        _discountAmount = subtotal * 0.10;
      });
      showSnack(context, 'Voucher applied successfully! 10% OFF');
    } else {
      showSnack(context, 'Invalid voucher code. Try "VM24"', error: true);
    }
  }

  void _showLoadingOverlay() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => PopScope(
        canPop: false,
        child: AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          content: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircularProgressIndicator(color: Color(0xFF39A85A)),
                const SizedBox(height: 20),
                const Text('Placing your order...', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 6),
                Text(
                  'Please wait while we secure your items.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _place(Address? address) async {
    HapticFeedback.mediumImpact();
    setState(() => _placing = true);
    _showLoadingOverlay();

    try {
      final order = await context.read<OrderService>().placeOrder(
            addressId: address?.id ?? 'default_addr',
            paymentMethod: _paymentMethod,
          );
      if (!mounted) return;
      Navigator.of(context).pop(); // Dismiss loading overlay
      context.read<CartCubit>().load(silent: true);
      context.read<OrdersCubit>().load(silent: true);
      context.read<NotificationsCubit>().addNotification(
            titleKh: 'ការបញ្ជាទិញបានជោគជ័យ! (${order.orderNumber})',
            titleEn: 'Order Placed Successfully! (${order.orderNumber})',
            bodyKh: 'អរគុណសម្រាប់ការទិញទំនិញពី VM24 Online Mart។ សរុប ${money(order.totalPrice)}',
            bodyEn: 'Thank you for your purchase from VM24 Online Mart. Total ${money(order.totalPrice)}',
            icon: Icons.shopping_bag_rounded,
            color: const Color(0xFF39A85A),
          );
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => OrderSuccessScreen(order: order)),
      );
    } on ApiException catch (e) {
      if (mounted) {
        Navigator.of(context).pop(); // Dismiss loading overlay
        showSnack(context, e.message, error: true);
        context.read<CartCubit>().load(silent: true);
        setState(() => _placing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.select((AuthBloc b) => b.state.user);

    if (user == null) {
      return Scaffold(
        backgroundColor: const Color(0xFF0A2216),
        appBar: AppBar(backgroundColor: Colors.transparent, foregroundColor: Colors.white, title: const Text('Payment Checkout')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.lock_outline_rounded, size: 64, color: Color(0xFFC7F36A)),
                const SizedBox(height: 16),
                const Text('Sign in required for checkout', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                const Text('Please sign in to complete your order and save shipping details.',
                    textAlign: TextAlign.center, style: TextStyle(color: Colors.white70)),
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const LoginScreen())),
                  icon: const Icon(Icons.login),
                  label: const Text('Sign In / Register'),
                  style: FilledButton.styleFrom(backgroundColor: const Color(0xFF39A85A), foregroundColor: Colors.white),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFF0A2216), // Cyberpunk Dark Forest Green Background
      appBar: AppBar(
        title: const Text('Payment Checkout', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Colors.white,
        centerTitle: true,
      ),
      body: BlocBuilder<CartCubit, AsyncState<Cart>>(
        builder: (context, cartState) {
          final cart = cartState.data;
          if (cart == null) return const Center(child: CircularProgressIndicator(color: Color(0xFFC7F36A)));
          final finalTotal = (cart.total - _discountAmount).clamp(0.0, double.infinity);

          return BlocBuilder<AddressesCubit, AsyncState<List<Address>>>(
            builder: (context, addrState) => AsyncView<List<Address>>(
              state: addrState,
              onRetry: () => context.read<AddressesCubit>().load(),
              builder: (addresses) {
                final selected = _selected(addresses);
                return Column(
                  children: [
                    Expanded(
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 700),
                          child: ListView(
                            padding: const EdgeInsets.all(16),
                            children: [
                              // Voucher Code Input Card (matching Figma prototype)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(20),
                                  boxShadow: [
                                    BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, 4)),
                                  ],
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: TextField(
                                        controller: _voucherCtrl,
                                        decoration: const InputDecoration(
                                          hintText: 'លេខកូដបញ្ចុះតម្លៃ (e.g. VM24)',
                                          border: InputBorder.none,
                                          isDense: true,
                                        ),
                                      ),
                                    ),
                                    FilledButton(
                                      onPressed: () => _applyVoucher(cart.subtotal),
                                      style: FilledButton.styleFrom(
                                        backgroundColor: const Color(0xFF143D2B),
                                        foregroundColor: Colors.white,
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                      ),
                                      child: const Text('ប្រើ', style: TextStyle(fontWeight: FontWeight.bold)),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 16),

                              // Order Summary Card (matching Figma prototype)
                              Container(
                                padding: const EdgeInsets.all(20),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(24),
                                  boxShadow: [
                                    BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, 4)),
                                  ],
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _summaryRow('តម្លៃទំនិញ', money(cart.subtotal)),
                                    const SizedBox(height: 10),
                                    _summaryRow('ថ្លៃដឹកជញ្ជូន', money(cart.shippingPrice)),
                                    if (_voucherApplied) ...[
                                      const SizedBox(height: 10),
                                      _summaryRow('បញ្ចុះតម្លៃ (10%)', '-${money(_discountAmount)}', color: Colors.green.shade700),
                                    ],
                                    const Divider(height: 24),
                                    Row(
                                      children: [
                                        const Text('សរុប', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: Color(0xFF143D2B))),
                                        const Spacer(),
                                        Text(money(finalTotal), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 22, color: Color(0xFF143D2B))),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 24),

                              // Select Payment Method Header
                              const Text('ជ្រើសរើសវិធីទូទាត់\nSelect Payment Method', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 18, height: 1.3)),
                              const SizedBox(height: 14),

                              // Cash on Delivery (COD) Option
                              GestureDetector(
                                onTap: () => setState(() => _paymentMethod = 'cod'),
                                child: Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: _paymentMethod == 'cod' ? const Color(0xFF39A85A) : Colors.transparent,
                                      width: 2.5,
                                    ),
                                    boxShadow: [
                                      BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10),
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
                                      Icon(
                                        _paymentMethod == 'cod' ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
                                        color: _paymentMethod == 'cod' ? const Color(0xFF39A85A) : Colors.grey,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),

                              // ABA PayWay / KHQR Option
                              GestureDetector(
                                onTap: () => setState(() => _paymentMethod = 'khqr'),
                                child: Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: _paymentMethod == 'khqr' ? const Color(0xFF39A85A) : Colors.transparent,
                                      width: 2.5,
                                    ),
                                    boxShadow: [
                                      BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10),
                                    ],
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 42,
                                        height: 42,
                                        decoration: BoxDecoration(
                                          color: const Color(0xFF143D2B),
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                        child: const Center(
                                          child: Text('ABA', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 11)),
                                        ),
                                      ),
                                      const SizedBox(width: 14),
                                      const Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text('ABA PayWay / KHQR', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFF1E2D24))),
                                            SizedBox(height: 2),
                                            Text('Scan KHQR via ABA Mobile or any Bank App', style: TextStyle(color: Colors.grey, fontSize: 11.5)),
                                          ],
                                        ),
                                      ),
                                      Icon(
                                        _paymentMethod == 'khqr' ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
                                        color: _paymentMethod == 'khqr' ? const Color(0xFF39A85A) : Colors.grey,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              if (_paymentMethod == 'khqr') ...[
                                const SizedBox(height: 16),
                                AbaPaymentWidget(
                                  amount: finalTotal,
                                  shipping: cart.shippingPrice,
                                  customerName: user.name,
                                  email: user.email,
                                  phone: user.phone ?? '',
                                  items: cart.items.map((i) => {'name': i.name, 'price': i.unitPrice, 'quantity': i.quantity}).toList(),
                                  onSuccess: () => _place(selected),
                                  onFail: (err) => showSnack(context, err, error: true),
                                ),
                              ],
                              const SizedBox(height: 12),
                              TextField(
                                controller: _notesCtrl,
                                decoration: InputDecoration(
                                  labelText: 'Notes / Fast delivery instructions',
                                  hintText: 'e.g., Leave at front door',
                                  filled: true,
                                  fillColor: Colors.white,
                                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    // Bottom Floating Checkout / Pay Now Button
                    SafeArea(
                      top: false,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF39A85A).withValues(alpha: 0.5),
                                blurRadius: 16,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: FilledButton(
                            onPressed: (_placing || cart.isEmpty || cart.hasUnavailable)
                                ? null
                                : () => _place(selected),
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xFF143D2B),
                              foregroundColor: Colors.white,
                              minimumSize: const Size.fromHeight(56),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
                                side: const BorderSide(color: Color(0xFF39A85A), width: 1.5),
                              ),
                            ),
                            child: _placing
                                ? const SizedBox(
                                    height: 22,
                                    width: 22,
                                    child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                                  )
                                : Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text('ទូទាត់ (${cart.itemsCount})', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16, letterSpacing: 0.5)),
                                      const Spacer(),
                                      Text(money(finalTotal), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: Color(0xFFC7F36A))),
                                    ],
                                  ),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          );
        },
      ),
    );
  }

  Widget _summaryRow(String label, String value, {Color? color}) => Row(
        children: [
          Text(label, style: TextStyle(color: Colors.grey.shade600, fontSize: 14, fontWeight: FontWeight.bold)),
          const Spacer(),
          Text(value, style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: color ?? const Color(0xFF1E2D24))),
        ],
      );
}

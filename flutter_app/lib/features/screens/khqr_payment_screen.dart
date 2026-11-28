import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../payment/controllers/aba_payment_controller.dart';
import '../models/aba_payment_model.dart';
import 'payment_result_screen.dart';

class KhqrPaymentScreen extends StatefulWidget {
  final AbaPaymentController controller;
  final String? orderId;
  final String? currency;
  final String? pendingTransactionId;

  const KhqrPaymentScreen({
    super.key,
    required this.controller,
    this.orderId,
    this.currency,
    this.pendingTransactionId,
  });

  @override
  State<KhqrPaymentScreen> createState() => _KhqrPaymentScreenState();
}

class _KhqrPaymentScreenState extends State<KhqrPaymentScreen> {
  bool _navigatedToResult = false;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onControllerUpdated);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.pendingTransactionId != null && widget.pendingTransactionId!.isNotEmpty) {
        widget.controller.resumePendingTransaction(widget.pendingTransactionId!);
      } else if (widget.orderId != null && widget.orderId!.isNotEmpty) {
        widget.controller.startKhqrPayment(
          orderId: widget.orderId!,
          currency: widget.currency,
        );
      }
    });
  }

  void _onControllerUpdated() {
    if (!mounted || _navigatedToResult) return;
    final p = widget.controller.payment;
    if (p != null && p.status != 'PENDING') {
      _navigatedToResult = true;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => PaymentResultScreen(payment: p),
        ),
      );
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerUpdated);
    super.dispose();
  }

  String _formatDuration(Duration d) {
    final mins = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final secs = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  Widget _buildQrWidget(AbaPaymentModel p) {
    if (p.qrImage.isNotEmpty) {
      try {
        final cleanBase64 = p.qrImage.contains(',')
            ? p.qrImage.split(',').last
            : p.qrImage;
        final bytes = base64Decode(cleanBase64);
        return Image.memory(
          bytes,
          width: 220,
          height: 220,
          fit: BoxFit.contain,
        );
      } catch (_) {}
    }

    if (p.qrString.isNotEmpty) {
      return QrImageView(
        data: p.qrString,
        version: QrVersions.auto,
        size: 220,
        backgroundColor: Colors.white,
      );
    }

    return const SizedBox(
      width: 220,
      height: 220,
      child: Center(child: Text('QR unavailable')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final ctrl = widget.controller;
        final p = ctrl.payment;

        return Scaffold(
          appBar: AppBar(
            title: const Text('ABA KHQR Payment'),
            centerTitle: true,
          ),
          body: SafeArea(
            child: ctrl.isLoading && p == null
                ? const Center(child: CircularProgressIndicator())
                : p == null
                    ? _buildErrorState(ctrl.errorMessage ?? 'Unable to load payment.')
                    : SingleChildScrollView(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (ctrl.errorMessage != null) ...[
                              Container(
                                padding: const EdgeInsets.all(12),
                                margin: const EdgeInsets.only(bottom: 12),
                                decoration: BoxDecoration(
                                  color: Colors.red.shade50,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: Colors.red.shade200),
                                ),
                                child: Text(
                                  ctrl.errorMessage!,
                                  style: TextStyle(color: Colors.red.shade800),
                                ),
                              ),
                            ],
                            Card(
                              elevation: 2,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  children: [
                                    const Text(
                                      'Scan with ABA Mobile or any KHQR Bank App',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 15,
                                      ),
                                    ),
                                    const SizedBox(height: 16),
                                    Container(
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(color: Colors.grey.shade300),
                                      ),
                                      child: _buildQrWidget(p),
                                    ),
                                    if (p.expiresAt != null) ...[
                                      const SizedBox(height: 12),
                                      Text(
                                        'Expires in: ${_formatDuration(ctrl.remainingTime)}',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                          color: Colors.orange.shade800,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 14),
                            Card(
                              elevation: 1,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  children: [
                                    _infoRow('Order Number', p.orderNumber),
                                    const Divider(),
                                    _infoRow('Transaction ID', p.transactionId),
                                    const Divider(),
                                    _infoRow(
                                      'Total Amount',
                                      '${p.currency == 'KHR' ? p.amount.toStringAsFixed(0) : p.amount.toStringAsFixed(2)} ${p.currency}',
                                    ),
                                    const Divider(),
                                    _infoRow('Currency', p.currency),
                                    const Divider(),
                                    _infoRow('Payment Status', p.status),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 20),
                            ElevatedButton.icon(
                              onPressed: ctrl.isCheckingStatus
                                  ? null
                                  : () => ctrl.checkStatus(silent: false),
                              icon: ctrl.isCheckingStatus
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(strokeWidth: 2),
                                    )
                                  : const Icon(Icons.refresh),
                              label: const Text('Check Payment Status'),
                              style: ElevatedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(vertical: 14),
                              ),
                            ),
                            const SizedBox(height: 10),
                            OutlinedButton(
                              onPressed: ctrl.isCheckingStatus
                                  ? null
                                  : () => ctrl.cancelPayment(),
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                foregroundColor: Colors.red.shade700,
                              ),
                              child: const Text('Cancel Payment'),
                            ),
                          ],
                        ),
                      ),
          ),
        );
      },
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.black54)),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(String msg) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(msg, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Back to Checkout'),
            ),
          ],
        ),
      ),
    );
  }
}

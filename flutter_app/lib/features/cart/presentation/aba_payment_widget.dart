import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:flutter_bakong_khqr/flutter_bakong_khqr.dart';
import '../../../core/core.dart';

class AbaPaymentWidget extends StatefulWidget {
  const AbaPaymentWidget({
    super.key,
    required this.amount,
    required this.shipping,
    required this.customerName,
    required this.email,
    required this.phone,
    required this.items,
    required this.onSuccess,
    required this.onFail,
  });

  final double amount;
  final double shipping;
  final String customerName;
  final String email;
  final String phone;
  final List<Map<String, dynamic>> items;
  final VoidCallback onSuccess;
  final ValueChanged<String> onFail;

  @override
  State<AbaPaymentWidget> createState() => _AbaPaymentWidgetState();
}

class _AbaPaymentWidgetState extends State<AbaPaymentWidget> {
  String? _qrCode;
  bool _isLoading = true;

  Timer? _timer;
  Duration _remainingTime = const Duration(minutes: 5);
  bool _isExpired = false;

  @override
  void initState() {
    super.initState();
    _startTimer();
    _generateKhqr();
  }

  void _generateKhqr() {
    try {
      final qrString = KhqrHelper.generateKhqrString(
        bakongAccountId: "ra_hengmeng1@bkrt",
        merchantName: "HENG MENG RA",
        merchantCity: "Phnom Penh",
        amount: widget.amount,
        currency: "USD",
      );
      debugPrint("GENERATED KHQR STRING: $qrString");
      if (mounted) {
        setState(() {
          _qrCode = qrString;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      setState(() {
        if (_remainingTime.inSeconds > 0) {
          _remainingTime = _remainingTime - const Duration(seconds: 1);
        } else {
          _isExpired = true;
          _timer?.cancel();
        }
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _formatDuration(Duration d) {
    final mins = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final secs = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  void _copyToClipboard(BuildContext context, String text, String label) {
    Clipboard.setData(ClipboardData(text: text));
    showSnack(context, '$label copied to clipboard!');
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: const Color(0xFF39A85A).withValues(alpha: 0.3), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF143D2B).withValues(alpha: 0.08),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header banner with ABA branding
          Container(
            padding: const EdgeInsets.all(20),
            decoration: const BoxDecoration(
              color: Color(0xFF143D2B),
              borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
            ),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Center(
                    child: Text('ABA', style: TextStyle(color: Color(0xFF143D2B), fontWeight: FontWeight.w900, fontSize: 16)),
                  ),
                ),
                const SizedBox(width: 14),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('ABA PayWay / KHQR', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                      SizedBox(height: 2),
                      Text('Scan with ABA Mobile App', style: TextStyle(color: Colors.white70, fontSize: 11.5)),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFF39A85A),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text('KHQR', style: TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w900)),
                ),
              ],
            ),
          ),

          // KHQR Card Body
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                // Merchant Name & Amount
                const Text('HENGMENG RA', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15, color: Color(0xFF1E2D24))),
                const SizedBox(height: 4),
                Text('VM24 Online Mart', style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
                const SizedBox(height: 16),

                // KHQR Red Box with official QR image asset & fallback to QrImageView
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF9FAFB),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 16),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE53935),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Text('KHQR', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 15, letterSpacing: 2)),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        '\$${widget.amount.toStringAsFixed(2)}',
                        style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 26, color: Color(0xFF143D2B)),
                      ),
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.grey.shade300, width: 2),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.05),
                              blurRadius: 10,
                            ),
                          ],
                        ),
                        child: _isLoading
                            ? const SizedBox(
                                width: 160,
                                height: 160,
                                child: Center(child: CircularProgressIndicator(color: Color(0xFF143D2B))),
                              )
                            : QrImageView(
                                data: _qrCode ?? '00020101021230350003ABA0113ra_hengmeng1@bkrt5204000053038405802KH5910Hengmeng Ra6007PhnomPenh6304',
                                version: QrVersions.auto,
                                size: 160.0,
                                backgroundColor: Colors.white,
                              ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.timer_outlined, size: 16, color: _isExpired ? Colors.red : Colors.orange.shade800),
                          const SizedBox(width: 6),
                          Text(
                            _isExpired ? 'QR Code Expired' : 'Expires in: ${_formatDuration(_remainingTime)}',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                              color: _isExpired ? Colors.red : Colors.orange.shade800,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                // Copyable Account Numbers
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF4F7F6),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          const CircleAvatar(radius: 12, backgroundColor: Color(0xFF39A85A), child: Icon(Icons.qr_code, size: 14, color: Colors.white)),
                          const SizedBox(width: 10),
                          const Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Bakong ID', style: TextStyle(fontSize: 10, color: Colors.grey, fontWeight: FontWeight.bold)),
                              Text('ra_hengmeng1@bkrt', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13, color: Color(0xFF143D2B))),
                            ],
                          ),
                          const Spacer(),
                          IconButton(
                            icon: const Icon(Icons.copy_rounded, size: 18, color: Color(0xFF39A85A)),
                            onPressed: () => _copyToClipboard(context, 'ra_hengmeng1@bkrt', 'Bakong ID'),
                            tooltip: 'Copy Bakong ID',
                          ),
                        ],
                      ),
                      const Divider(height: 12),
                      Row(
                        children: [
                          const CircleAvatar(radius: 12, backgroundColor: Colors.black, child: Text('៛', style: TextStyle(color: Colors.white, fontSize: 11))),
                          const SizedBox(width: 10),
                          const Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('KHR Account', style: TextStyle(fontSize: 10, color: Colors.grey, fontWeight: FontWeight.bold)),
                              Text('071 217 9684', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13, color: Color(0xFF143D2B))),
                            ],
                          ),
                          const Spacer(),
                          IconButton(
                            icon: const Icon(Icons.copy_rounded, size: 18, color: Color(0xFF39A85A)),
                            onPressed: () => _copyToClipboard(context, '0712179684', 'KHR Account'),
                            tooltip: 'Copy KHR',
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Confirm Payment Button
                FilledButton.icon(
                  onPressed: _isExpired ? null : widget.onSuccess,
                  icon: const Icon(Icons.check_circle_rounded),
                  label: Text(_isExpired ? 'QR Code Expired' : 'Confirm Payment · \$${widget.amount.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                  style: FilledButton.styleFrom(
                    backgroundColor: _isExpired ? Colors.grey : const Color(0xFF143D2B),
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(52),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class KhqrHelper {
  static String generateKhqrString({
    required String bakongAccountId,
    required String merchantName,
    required String merchantCity,
    required double amount,
    required String currency, // 'USD' or 'KHR'
  }) {
    String formattedAmount;
    String currencyCode;
    if (currency.toUpperCase() == 'USD') {
      formattedAmount = double.parse(amount.toStringAsFixed(2)).toStringAsFixed(2);
      currencyCode = '840';
    } else {
      formattedAmount = amount.round().toString();
      currencyCode = '116';
    }

    String tlv(String tag, String value) {
      final lengthStr = value.length.toString().padLeft(2, '0');
      return '$tag$lengthStr$value';
    }

    final sub00 = '0003ABA';
    final sub01 = tlv('01', bakongAccountId);
    final tag30Val = sub00 + sub01;
    final tag30 = tlv('30', tag30Val);

    final payloadWithoutCrc =
        '000201' +
        '010212' +
        tag30 +
        '52040000' +
        '5303$currencyCode' +
        tlv('54', formattedAmount) +
        '5802KH' +
        tlv('59', merchantName) +
        tlv('60', merchantCity) +
        '6304';

    final crc = _calculateCrc16(payloadWithoutCrc);
    return payloadWithoutCrc + crc;
  }

  static String _calculateCrc16(String data) {
    int crc = 0xFFFF;
    final bytes = data.codeUnits;
    for (int byte in bytes) {
      crc = crc ^ (byte << 8);
      for (int i = 0; i < 8; i++) {
        if ((crc & 0x8000) != 0) {
          crc = (crc << 1) ^ 0x1021;
        } else {
          crc = crc << 1;
        }
        crc = crc & 0xFFFF;
      }
    }
    return crc.toRadixString(16).toUpperCase().padLeft(4, '0');
  }
}

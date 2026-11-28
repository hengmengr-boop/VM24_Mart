import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/core.dart';
import '../data/wallet_cubit.dart';

class WalletVisaScreen extends StatefulWidget {
  const WalletVisaScreen({super.key});

  @override
  State<WalletVisaScreen> createState() => _WalletVisaScreenState();
}

class _WalletVisaScreenState extends State<WalletVisaScreen> {
  bool _showBalance = true;
  bool _isCardFrozen = false;

  // Card details state
  final String _cardNumber = '4532 8890 1234 5678';
  final String _cardHolder = 'CHANTHA VANTHY';
  final String _expiry = '12/29';

  Future<void> _sendReceiptToAdmin(double amount) async {
    HapticFeedback.mediumImpact();
    final txnCode = 'TXN-${DateTime.now().millisecondsSinceEpoch.toString().substring(5)}';
    final msg = Uri.encodeComponent('សួស្តី Admin (@RAhengmeng369), ខ្ញុំបានវេរលុយចំនួន \$${amount.toStringAsFixed(2)} តាម KHQR រួចរាល់ហើយ។ លេខកូដសំគាល់: $txnCode។ សូមពិនិត្យ និងដាក់លុយចូលក្នុង App Wallet របស់ខ្ញុំផង។');
    final url = Uri.parse('https://t.me/RAhengmeng369?text=$msg');
    try {
      if (await canLaunchUrl(url)) {
        await launchUrl(url, mode: LaunchMode.externalApplication);
      } else {
        await launchUrl(url, mode: LaunchMode.platformDefault);
      }
    } catch (e) {
      if (mounted) {
        showSnack(context, 'Could not open Telegram: $e', error: true);
      }
    }
  }

  void _openTopUpFlow() {
    HapticFeedback.selectionClick();
    final amountCtrl = TextEditingController(text: '10.00');
    double selectedPreset = 10.0;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 24,
            bottom: MediaQuery.of(context).viewInsets.bottom + 24,
          ),
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF162920),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.qr_code_2_rounded, color: Color(0xFFC7F36A), size: 22),
                    ),
                    const SizedBox(width: 12),
                    const Text(
                      'បញ្ចូលលុយតាម KHQR (Top Up Wallet)',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF162920)),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.close, size: 20),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Preset Amounts: $10, $25, $50, $100
                const Text('ជ្រើសរើសចំនួនទឹកប្រាក់ (Select Amount \$):', style: TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Row(
                  children: [10.0, 25.0, 50.0, 100.0].map((val) {
                    final isSel = selectedPreset == val && amountCtrl.text == '${val.toInt()}.00';
                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          child: OutlinedButton(
                            onPressed: () {
                              HapticFeedback.selectionClick();
                              setModalState(() {
                                selectedPreset = val;
                                amountCtrl.text = '${val.toInt()}.00';
                              });
                            },
                            style: OutlinedButton.styleFrom(
                              backgroundColor: isSel ? const Color(0xFF2D4F3E) : Colors.white,
                              foregroundColor: isSel ? Colors.white : const Color(0xFF162920),
                              side: BorderSide(color: isSel ? const Color(0xFF2D4F3E) : const Color(0xFFE5E7EB)),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              padding: const EdgeInsets.symmetric(vertical: 10),
                            ),
                            child: Text('\$${val.toInt()}', style: const TextStyle(fontWeight: FontWeight.bold)),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: amountCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: 'ចំនួនទឹកប្រាក់ (\$ USD)',
                    prefixIcon: const Icon(Icons.attach_money, color: Color(0xFF2D4F3E)),
                    filled: true,
                    fillColor: const Color(0xFFFAF9F5),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                ),
                const SizedBox(height: 20),

                FilledButton.icon(
                  onPressed: () {
                    HapticFeedback.mediumImpact();
                    final topUpAmt = double.tryParse(amountCtrl.text.trim()) ?? 10.0;
                    if (topUpAmt <= 0) {
                      showSnack(context, 'សូមបញ្ចូលចំនួនទឹកប្រាក់ឱ្យបានត្រឹមត្រូវ', error: true);
                      return;
                    }
                    Navigator.pop(ctx);
                    _showAdminPayKhqrModal(topUpAmt);
                  },
                  icon: const Icon(Icons.qr_code_2_rounded),
                  label: const Text('បង្ហាញ QR ទូទាត់ (Show KHQR Code)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF2D4F3E),
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(52),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showAdminPayKhqrModal(double amount) {
    HapticFeedback.selectionClick();
    final payUrl = 'https://pay.ababank.com/oRF8/tb1obu43?amount=${amount.toStringAsFixed(2)}&currency=USD';

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        contentPadding: EdgeInsets.zero,
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header
              Container(
                padding: const EdgeInsets.all(20),
                decoration: const BoxDecoration(
                  color: Color(0xFF008351),
                  borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Center(
                        child: Text('ABA', style: TextStyle(color: Color(0xFF008351), fontWeight: FontWeight.w900, fontSize: 10)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('ស្កេនទូទាត់ \$${amount.toStringAsFixed(2)}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                          const SizedBox(height: 2),
                          const Text('Official Merchant KHQR', style: TextStyle(color: Colors.white70, fontSize: 11)),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: Colors.white),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
              ),

              // KHQR Card Body
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    const Text('HENGMENG RA', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: Color(0xFF1E2D24))),
                    const SizedBox(height: 2),
                    const Text('VM24 Online Mart Admin Account', style: TextStyle(color: Colors.grey, fontSize: 12)),
                    const SizedBox(height: 14),

                    // Red KHQR Box
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF9FAFB),
                        borderRadius: BorderRadius.circular(20),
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
                          const SizedBox(height: 10),
                          Text(
                            'USD ${amount.toStringAsFixed(2)}',
                            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 26, color: Color(0xFF143D2B)),
                          ),
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: Colors.grey.shade300, width: 2),
                            ),
                            child: QrImageView(
                              data: payUrl,
                              version: QrVersions.auto,
                              size: 150.0,
                              backgroundColor: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Action Button: Send Receipt to Telegram
                    FilledButton.icon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        _sendReceiptToAdmin(amount);
                      },
                      icon: const Icon(Icons.telegram, color: Colors.white),
                      label: const Text('ផ្ញើវិក្កយបត្រទៅ Admin (@RAhengmeng369)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF0088CC),
                        foregroundColor: Colors.white,
                        minimumSize: const Size.fromHeight(50),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<WalletCubit, WalletState>(
      builder: (context, walletState) {
        final balance = walletState.balance;
        final transactions = walletState.transactions;

        return Scaffold(
          backgroundColor: const Color(0xFFFAF9F5),
          appBar: AppBar(
            title: const Text(
              'កាបូបប្រាក់ខ្ញុំ (My Wallet)',
              style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF162920), fontSize: 18),
            ),
            backgroundColor: Colors.transparent,
            elevation: 0,
            foregroundColor: const Color(0xFF162920),
            centerTitle: true,
          ),
          body: SafeArea(
            child: ListView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              children: [
                // 1. Balance Card (#FFFFFF surface with #E5E7EB border)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeInOutCubic,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: const Color(0xFFE5E7EB), width: 1.5),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.03),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Text(
                            'សមតុល្យសរុប (Total Balance)',
                            style: TextStyle(
                              color: Colors.grey,
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const Spacer(),
                          IconButton(
                            icon: Icon(
                              _showBalance ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                              color: const Color(0xFF2D4F3E),
                              size: 20,
                            ),
                            onPressed: () {
                              HapticFeedback.selectionClick();
                              setState(() => _showBalance = !_showBalance);
                            },
                            tooltip: 'Show/Hide Balance',
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 200),
                        child: Text(
                          _showBalance ? '\$${balance.toStringAsFixed(2)}' : '••••••••',
                          key: ValueKey(_showBalance.toString() + balance.toString()),
                          style: const TextStyle(
                            fontFeatures: [FontFeature.tabularFigures()],
                            fontSize: 32,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF162920),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: _openTopUpFlow,
                              icon: const Icon(Icons.qr_code_2_rounded, size: 20),
                              label: const Text('បញ្ចូលលុយ', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                              style: FilledButton.styleFrom(
                                backgroundColor: const Color(0xFF2D4F3E),
                                foregroundColor: Colors.white,
                                minimumSize: const Size.fromHeight(46),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () {
                                HapticFeedback.lightImpact();
                                showSnack(context, 'មុខងារផ្ទេរប្រាក់កំពុងរៀបចំ...');
                              },
                              icon: const Icon(Icons.send_rounded, size: 18),
                              label: const Text('ផ្ទេរប្រាក់', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: const Color(0xFF162920),
                                side: const BorderSide(color: Color(0xFF2D4F3E), width: 1.5),
                                minimumSize: const Size.fromHeight(46),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // 2. Virtual Visa Card (195px tall, #162920 to #2D4F3E gradient)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeInOutCubic,
                  height: 195,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF162920), Color(0xFF2D4F3E)],
                    ),
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF162920).withValues(alpha: 0.25),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: _isCardFrozen
                                  ? Colors.red.shade800.withValues(alpha: 0.8)
                                  : Colors.white.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              _isCardFrozen ? 'Frozen • Visa' : 'Active • Virtual',
                              style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                            ),
                          ),
                          const Spacer(),
                          const Text(
                            'VISA',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                              fontSize: 22,
                              fontStyle: FontStyle.italic,
                              letterSpacing: 1.5,
                            ),
                          ),
                        ],
                      ),
                      Text(
                        _isCardFrozen ? '•••• •••• •••• ••••' : _cardNumber,
                        style: const TextStyle(
                          fontFeatures: [FontFeature.tabularFigures()],
                          color: Colors.white,
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 2,
                        ),
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'CARDHOLDER',
                                style: TextStyle(color: Colors.white.withValues(alpha: 0.6), fontSize: 9, fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _cardHolder,
                                style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold, letterSpacing: 1),
                              ),
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                'EXPIRES',
                                style: TextStyle(color: Colors.white.withValues(alpha: 0.6), fontSize: 9, fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _expiry,
                                style: const TextStyle(
                                  fontFeatures: [FontFeature.tabularFigures()],
                                  color: Colors.white,
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // Freeze Card Switch Tile
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xFFE5E7EB)),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        _isCardFrozen ? Icons.ac_unit_rounded : Icons.credit_card_rounded,
                        color: _isCardFrozen ? Colors.blue.shade700 : const Color(0xFF2D4F3E),
                        size: 20,
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text(
                          'បង្កកកាត Visa បណ្ដោះអាសន្ន (Freeze Card)',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF162920)),
                        ),
                      ),
                      Switch(
                        value: _isCardFrozen,
                        activeTrackColor: const Color(0xFF2D4F3E),
                        onChanged: (v) {
                          HapticFeedback.lightImpact();
                          setState(() => _isCardFrozen = v);
                          showSnack(context, v ? 'កាតរបស់អ្នកត្រូវបានបង្កកបណ្ដោះអាសន្ន!' : 'កាតរបស់អ្នកត្រូវបានបើកដំណើរការវិញ!');
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // 3. Recent Transactions Header ("ប្រតិបត្តិការថ្មីៗ")
                Row(
                  children: [
                    const Text(
                      'ប្រតិបត្តិការថ្មីៗ (Recent Transactions)',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF162920)),
                    ),
                    const Spacer(),
                    Text(
                      '${transactions.length} items',
                      style: const TextStyle(color: Colors.grey, fontSize: 12),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Transactions List
                for (final tx in transactions)
                  Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: const Color(0xFFE5E7EB)),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 20,
                          backgroundColor: tx.isCredit ? const Color(0xFFDCF2E3) : const Color(0xFFFFEBEB),
                          child: Icon(
                            tx.isCredit ? Icons.arrow_downward_rounded : Icons.arrow_upward_rounded,
                            color: tx.isCredit ? const Color(0xFF39A85A) : Colors.red,
                            size: 18,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                tx.titleKh,
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5, color: Color(0xFF162920)),
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: Colors.grey.shade100,
                                      borderRadius: BorderRadius.circular(6),
                                      border: Border.all(color: Colors.grey.shade300),
                                    ),
                                    child: Text(
                                      tx.txnCode,
                                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 10, color: Color(0xFF2D4F3E)),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    tx.date,
                                    style: const TextStyle(color: Colors.grey, fontSize: 11),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        Text(
                          '${tx.isCredit ? '+' : '-'}\$${tx.amount.toStringAsFixed(2)}',
                          style: TextStyle(
                            fontFeatures: const [FontFeature.tabularFigures()],
                            fontWeight: FontWeight.w900,
                            fontSize: 15,
                            color: tx.isCredit ? const Color(0xFF39A85A) : Colors.red,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

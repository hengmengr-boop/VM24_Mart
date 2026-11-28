import 'package:flutter/material.dart';

import '../../../core/core.dart';

class WalletTransaction {
  const WalletTransaction({
    required this.id,
    required this.title,
    required this.amount,
    required this.date,
    required this.isCredit,
  });

  final String id;
  final String title;
  final double amount;
  final String date;
  final bool isCredit;
}

class WalletScreen extends StatefulWidget {
  const WalletScreen({super.key});

  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  double _balance = 150.00;
  final List<WalletTransaction> _transactions = [
    const WalletTransaction(
      id: 'tx_1',
      title: 'Top Up via ABA KHQR',
      amount: 50.00,
      date: 'Nov 26, 2026',
      isCredit: true,
    ),
    const WalletTransaction(
      id: 'tx_2',
      title: 'Order Purchase #ORD-80865846',
      amount: 20.00,
      date: 'Nov 25, 2026',
      isCredit: false,
    ),
    const WalletTransaction(
      id: 'tx_3',
      title: 'Top Up via ACLEDA Mobile',
      amount: 100.00,
      date: 'Nov 20, 2026',
      isCredit: true,
    ),
  ];

  void _showTopUpDialog() {
    final amountCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Row(
          children: [
            Icon(Icons.account_balance_wallet_rounded, color: Color(0xFF143D2B)),
            SizedBox(width: 10),
            Text('Top Up Wallet', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Enter amount to top up (\$ USD):', style: TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            TextField(
              controller: amountCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                hintText: 'e.g. 50.00',
                prefixIcon: Icon(Icons.attach_money),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 14),
            const Text('Quick Select:', style: TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [10, 20, 50, 100].map((val) {
                return ActionChip(
                  label: Text('\$$val'),
                  onPressed: () {
                    amountCtrl.text = '$val.00';
                  },
                );
              }).toList(),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              final val = double.tryParse(amountCtrl.text.trim());
              if (val != null && val > 0) {
                setState(() {
                  _balance += val;
                  _transactions.insert(
                    0,
                    WalletTransaction(
                      id: DateTime.now().millisecondsSinceEpoch.toString(),
                      title: 'Top Up Wallet',
                      amount: val,
                      date: 'Just now',
                      isCredit: true,
                    ),
                  );
                });
                Navigator.pop(ctx);
                showSnack(context, 'Wallet topped up with \$${val.toStringAsFixed(2)} successfully!');
              } else {
                showSnack(context, 'Please enter a valid amount', error: true);
              }
            },
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF143D2B),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('Top Up Now', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7F6),
      appBar: AppBar(
        title: const Text('My Wallet', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              // Wallet Balance Card
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF143D2B), Color(0xFF246340)],
                  ),
                  borderRadius: BorderRadius.circular(26),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF143D2B).withValues(alpha: 0.3),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.account_balance_wallet_rounded, color: Color(0xFFC7F36A), size: 28),
                        const SizedBox(width: 10),
                        const Text(
                          'TOTAL WALLET BALANCE',
                          style: TextStyle(color: Color(0xFFC7F36A), fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1.1),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Text('ACTIVE', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      '\$${_balance.toStringAsFixed(2)}',
                      style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w900),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: _showTopUpDialog,
                            icon: const Icon(Icons.add_circle_outline_rounded),
                            label: const Text('Top Up', style: TextStyle(fontWeight: FontWeight.bold)),
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xFF39A85A),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                              minimumSize: const Size.fromHeight(44),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => showSnack(context, 'Withdrawal request submitted'),
                            icon: const Icon(Icons.arrow_upward_rounded),
                            label: const Text('Withdraw', style: TextStyle(fontWeight: FontWeight.bold)),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.white,
                              side: const BorderSide(color: Colors.white70),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                              minimumSize: const Size.fromHeight(44),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Recent Transactions
              Row(
                children: [
                  const Text('Recent Transactions', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: Color(0xFF1E2D24))),
                  const Spacer(),
                  Text('${_transactions.length} items', style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
                ],
              ),
              const SizedBox(height: 12),

              for (final tx in _transactions)
                Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: tx.isCredit ? const Color(0xFFDCF2E3) : const Color(0xFFFFEBEB),
                      child: Icon(
                        tx.isCredit ? Icons.arrow_downward_rounded : Icons.arrow_upward_rounded,
                        color: tx.isCredit ? const Color(0xFF39A85A) : Colors.red,
                        size: 20,
                      ),
                    ),
                    title: Text(tx.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                    subtitle: Text(tx.date, style: const TextStyle(color: Colors.grey, fontSize: 11)),
                    trailing: Text(
                      '${tx.isCredit ? '+' : '-'}\$${tx.amount.toStringAsFixed(2)}',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 15,
                        color: tx.isCredit ? const Color(0xFF39A85A) : Colors.red,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

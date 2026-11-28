import 'package:flutter_bloc/flutter_bloc.dart';

class WalletTxItem {
  const WalletTxItem({
    required this.id,
    required this.txnCode,
    required this.titleKh,
    required this.titleEn,
    required this.amount,
    required this.date,
    required this.isCredit,
  });

  final String id;
  final String txnCode;
  final String titleKh;
  final String titleEn;
  final double amount;
  final String date;
  final bool isCredit;
}

class WalletState {
  const WalletState({
    required this.balance,
    required this.transactions,
  });

  final double balance;
  final List<WalletTxItem> transactions;

  WalletState copyWith({
    double? balance,
    List<WalletTxItem>? transactions,
  }) {
    return WalletState(
      balance: balance ?? this.balance,
      transactions: transactions ?? this.transactions,
    );
  }
}

class WalletCubit extends Cubit<WalletState> {
  WalletCubit()
      : super(
          const WalletState(
            balance: 0.00,
            transactions: [],
          ),
        );

  void creditWallet(
    double amount, {
    required String titleKh,
    required String titleEn,
    String? txnCode,
  }) {
    final code = txnCode ?? 'TXN-${DateTime.now().millisecondsSinceEpoch.toString().substring(5)}';
    final newBalance = state.balance + amount;
    final newTx = WalletTxItem(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      txnCode: code,
      titleKh: titleKh,
      titleEn: titleEn,
      amount: amount,
      date: 'ទើបតែឥឡូវនេះ (Just now)',
      isCredit: true,
    );
    emit(WalletState(
      balance: newBalance,
      transactions: [newTx, ...state.transactions],
    ));
  }

  void debitWallet(
    double amount, {
    required String titleKh,
    required String titleEn,
    String? txnCode,
  }) {
    final code = txnCode ?? 'TXN-${DateTime.now().millisecondsSinceEpoch.toString().substring(5)}';
    final newBalance = (state.balance - amount).clamp(0.0, double.infinity);
    final newTx = WalletTxItem(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      txnCode: code,
      titleKh: titleKh,
      titleEn: titleEn,
      amount: amount,
      date: 'ទើបតែឥឡូវនេះ (Just now)',
      isCredit: false,
    );
    emit(WalletState(
      balance: newBalance,
      transactions: [newTx, ...state.transactions],
    ));
  }
}

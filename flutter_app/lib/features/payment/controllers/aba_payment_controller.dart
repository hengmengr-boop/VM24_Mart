import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../models/aba_payment_model.dart';
import '../../repositories/aba_payment_repository.dart';

class AbaPaymentController extends ChangeNotifier {
  final AbaPaymentRepository _repository;

  AbaPaymentController(this._repository);

  AbaPaymentModel? payment;
  bool isLoading = false;
  bool isCheckingStatus = false;
  String? errorMessage;
  Duration remainingTime = Duration.zero;

  Timer? _countdownTimer;
  Timer? _pollTimer;

  Future<void> startKhqrPayment({
    required String orderId,
    String? currency,
  }) async {
    _setLoading(true);
    errorMessage = null;
    try {
      payment = await _repository.createQr(orderId: orderId, currency: currency);
      _startTimers();
    } catch (e) {
      errorMessage = e.toString().replaceFirst('Exception: ', '');
    } finally {
      _setLoading(false);
    }
  }

  Future<void> resumePendingTransaction(String transactionId) async {
    _setLoading(true);
    errorMessage = null;
    try {
      payment = await _repository.getStatus(transactionId);
      if (payment?.status == 'PENDING') {
        _startTimers();
      } else {
        _stopTimers();
      }
    } catch (e) {
      errorMessage = e.toString().replaceFirst('Exception: ', '');
    } finally {
      _setLoading(false);
    }
  }

  Future<void> checkStatus({bool silent = false}) async {
    final current = payment;
    if (current == null || current.transactionId.isEmpty) return;

    if (!silent) {
      isCheckingStatus = true;
      errorMessage = null;
      notifyListeners();
    }

    try {
      final updated = await _repository.getStatus(current.transactionId);
      payment = updated;
      if (updated.status != 'PENDING') {
        _stopTimers();
      }
    } catch (e) {
      if (!silent) {
        errorMessage = e.toString().replaceFirst('Exception: ', '');
      }
    } finally {
      if (!silent) {
        isCheckingStatus = false;
      }
      notifyListeners();
    }
  }

  Future<void> cancelPayment() async {
    final current = payment;
    if (current == null || current.transactionId.isEmpty) return;

    isCheckingStatus = true;
    errorMessage = null;
    notifyListeners();

    try {
      final nextStatus = await _repository.cancel(current.transactionId);
      payment = current.copyWith(status: nextStatus);
      _stopTimers();
    } catch (e) {
      errorMessage = e.toString().replaceFirst('Exception: ', '');
    } finally {
      isCheckingStatus = false;
      notifyListeners();
    }
  }

  void _startTimers() {
    _stopTimers();
    _updateRemaining();

    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      _updateRemaining();
    });

    _pollTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (payment?.status == 'PENDING') {
        checkStatus(silent: true);
      }
    });
  }

  void _updateRemaining() {
    final exp = payment?.expiresAt;
    if (exp == null) {
      remainingTime = Duration.zero;
      notifyListeners();
      return;
    }
    final diff = exp.difference(DateTime.now());
    remainingTime = diff.isNegative ? Duration.zero : diff;
    if (remainingTime == Duration.zero && payment?.status == 'PENDING') {
      payment = payment!.copyWith(status: 'EXPIRED');
      _stopTimers();
    }
    notifyListeners();
  }

  void _stopTimers() {
    _countdownTimer?.cancel();
    _countdownTimer = null;
    _pollTimer?.cancel();
    _pollTimer = null;
  }

  void _setLoading(bool value) {
    isLoading = value;
    notifyListeners();
  }

  @override
  void dispose() {
    _stopTimers();
    super.dispose();
  }
}

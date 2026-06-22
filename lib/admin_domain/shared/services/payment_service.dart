import 'package:flutter/foundation.dart';

class PaymentService {

  static Future<bool> processRefund(String transactionId) async {
    debugPrint('Initiating refund API request for TXN: $transactionId...');


    await Future.delayed(const Duration(seconds: 2));

    debugPrint('Refund successful for TXN: $transactionId');
    return true;
  }
}
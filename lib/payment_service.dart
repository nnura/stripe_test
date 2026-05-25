import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_stripe/flutter_stripe.dart';

class PaymentService {
  static Future<bool> processPayment(
    double amount,
    String idempotencyKey,
  ) async {
    try {
      final result = await FirebaseFunctions.instanceFor(region: 'us-central1')
          .httpsCallable(
            'createPaymentIntent',
            options: HttpsCallableOptions(
              timeout: const Duration(seconds: 30),
            ),
          )
          .call({
        'amount': amount.toDouble(),
        'currency': 'sgd',
        'idempotencyKey': idempotencyKey,
      });

      final clientSecret = result.data['clientSecret'];
      debugPrint('STRIPE: got clientSecret, initialising sheet...');

      await Stripe.instance.initPaymentSheet(
        paymentSheetParameters: SetupPaymentSheetParameters(
          paymentIntentClientSecret: clientSecret,
          merchantDisplayName: 'FoodBot',
          style: ThemeMode.system,
          returnURL: 'foodbot://stripe-redirect',
        ),
      );

      debugPrint('STRIPE: sheet initialised, presenting...');
      await Stripe.instance.presentPaymentSheet();
      debugPrint('STRIPE: sheet completed');

      return true;
    } on StripeException catch (e) {
      debugPrint('STRIPE exception: code=${e.error.code} msg=${e.error.message}');
      return false;
    } catch (e) {
      debugPrint('PAYMENT error: $e');
      return false;
    }
  }
}

import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';
import 'package:flutter_stripe/flutter_stripe.dart';
import 'firebase_options.dart';
import 'login_page.dart';
import 'order_page.dart';
import 'cart_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } on FirebaseException catch (e) {
    if (e.code != 'duplicate-app') {
      rethrow;
    }
  }

  final currentUser = FirebaseAuth.instance.currentUser;
  final cartProvider = CartProvider();

  // If user is already logged in, load their cart
  if (currentUser != null) {
    await cartProvider.loadForUser(currentUser.uid);
  }

  Stripe.publishableKey = 'pk_test_51TYem62KYHHEc95Gqx7CtWc90nb2iKcp8xGGJZQjSfO3RqZkAVdidTJJ8F62rUb1pi3Xuq8HwhfD5MlivmLOIXzD00MV1qUwTQ';
  await Stripe.instance.applySettings();

  runApp(
    ChangeNotifierProvider.value(
      value: cartProvider,
      child: const CustomerApp(),
    ),
  );
}

class CustomerApp extends StatelessWidget {
  const CustomerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'FoodBot',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1565C0),
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: const Color(0xFFF5F7FA),
        useMaterial3: true,
      ),
      home: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            // Still loading — show splash screen
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }
          if (snapshot.hasData) {
            return const OrderPage(); // logged in
          }
          return const LoginPage(); // not logged in
        },
      ),
    );
  }
}

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

class CartItem {
  final String itemId;
  final String itemName;
  final double price;
  int quantity;

  CartItem({
    required this.itemId,
    required this.itemName,
    required this.price,
    this.quantity = 1,
  });

  Map<String, dynamic> toMap() => {
        'itemId': itemId,
        'itemName': itemName,
        'price': price,
        'quantity': quantity,
        'subtotal': price * quantity,
      };

  factory CartItem.fromMap(Map<String, dynamic> map) => CartItem(
        itemId: map['itemId'],
        itemName: map['itemName'],
        price: (map['price'] as num).toDouble(),
        quantity: map['quantity'],
      );
}

class CartProvider extends ChangeNotifier {
  final List<CartItem> _items = [];
  static const _key = 'cart_items';
  static const _userKey = 'cart_user_id';
  static const _idempotencyKey = 'cart_idempotency_key';
  bool _isLoading = false;
  bool get isLoading => _isLoading;
  String _sessionKey = const Uuid().v4();

  String get idempotencyKey => _sessionKey;

  List<CartItem> get items => List.unmodifiable(_items);

  int get totalItemCount => _items.fold(0, (sum, item) => sum + item.quantity);

  double get totalPrice =>
      _items.fold(0, (sum, item) => sum + item.price * item.quantity);

  bool get isEmpty => _items.isEmpty;

  Future<void> loadForUser(String userId) async {
    _isLoading = true;
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    final savedUserId = prefs.getString(_userKey);
    final stored = prefs.getString(_key);
    final savedKey = prefs.getString(_idempotencyKey);

    _items.clear();

    if (stored != null && savedUserId == userId) {
      final List decoded = jsonDecode(stored);
      _items.addAll(decoded.map((e) => CartItem.fromMap(e)));
      _sessionKey = savedKey ?? const Uuid().v4();
    } else {
      await prefs.remove(_key);
      _sessionKey = const Uuid().v4();
    }

    await prefs.setString(_userKey, userId);
    await prefs.setString(_idempotencyKey, _sessionKey);

    _isLoading = false;
    notifyListeners();
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key,
      jsonEncode(_items.map((i) => i.toMap()).toList()),
    );
  }

  void addItem(String itemId, String itemName, double price) {
    final existing = _items.where((i) => i.itemId == itemId);
    if (existing.isNotEmpty) {
      existing.first.quantity++;
    } else {
      _items.add(CartItem(itemId: itemId, itemName: itemName, price: price));
    }
    _save();
    notifyListeners();
  }

  void increment(String itemId) {
    final item = _items.firstWhere((i) => i.itemId == itemId);
    item.quantity++;
    _save();
    notifyListeners();
  }

  void decrement(String itemId) {
    final item = _items.firstWhere((i) => i.itemId == itemId);
    if (item.quantity <= 1) {
      _items.removeWhere((i) => i.itemId == itemId);
    } else {
      item.quantity--;
    }
    _save();
    notifyListeners();
  }

  void remove(String itemId) {
    _items.removeWhere((i) => i.itemId == itemId);
    _save();
    notifyListeners();
  }

  void clear() {
    _items.clear();
    _sessionKey = const Uuid().v4();
    _save();
    _saveIdempotencyKey();
    notifyListeners();
  }

  Future<void> _saveIdempotencyKey() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_idempotencyKey, _sessionKey);
  }
}

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/cart_model.dart';

class OrderModel {
  final String id;
  final String userId;
  final List<Map<String, dynamic>> items;
  final double totalAmount;
  final String status;
  final DateTime createdAt;
  final String shippingAddress;
  final String paymentMethod;
  final String orderNumber;

  OrderModel({
    required this.id,
    required this.userId,
    required this.items,
    required this.totalAmount,
    required this.status,
    required this.createdAt,
    required this.shippingAddress,
    required this.paymentMethod,
    this.orderNumber = '',
  });

  factory OrderModel.fromFirestore(Map<String, dynamic> data, String id) {
    return OrderModel(
      id: id,
      userId: data['userId'] ?? '',
      items: List<Map<String, dynamic>>.from(data['items'] ?? []),
      totalAmount: (data['totalAmount'] ?? 0).toDouble(),
      status: data['status'] ?? 'Confirmed',
      createdAt: data['createdAt']?.toDate() ?? DateTime.now(),
      shippingAddress: data['shippingAddress'] ?? '',
      paymentMethod: data['paymentMethod'] ?? '',
      orderNumber: data['orderNumber'] ?? '',
    );
  }
}

class OrderProvider with ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  List<OrderModel> _orders = [];
  bool _isLoading = false;

  List<OrderModel> get orders => _orders;
  bool get isLoading => _isLoading;

  // ─── Place Order ─────────────────────────────────────────────────────────────
  Future<bool> placeOrder({
    required String userId,
    required String userName,
    required String userEmail,
    required List<CartItem> cartItems,
    required double total,
    required String address,
    required String paymentMethod,
  }) async {
    try {
      _isLoading = true;
      notifyListeners();

      final now = DateTime.now();
      final orderNumber =
          'ORD-${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}-${now.millisecondsSinceEpoch.toString().substring(8)}';

      final items = cartItems
          .map((item) => {
                'productId': item.product.id,
                'name': item.product.name,
                'imageUrl': item.product.imageUrl,
                'category': item.product.category,
                'price': item.product.finalPrice,
                'originalPrice': item.product.price,
                'quantity': item.quantity,
                'size': item.selectedSize,
                'color': item.selectedColor,
                'subtotal': item.totalPrice,
              })
          .toList();

      // ── Top-level orders collection ──
      final docRef = await _firestore.collection('orders').add({
        'orderNumber': orderNumber,
        'userId': userId,
        'userName': userName,
        'userEmail': userEmail,
        'items': items,
        'itemCount': cartItems.fold(0, (s, i) => s + i.quantity),
        'totalAmount': total,
        'status': 'Confirmed',
        'createdAt': FieldValue.serverTimestamp(),
        'shippingAddress': address,
        'paymentMethod': paymentMethod,
      });

      // ── users/{uid}/orders subcollection ──
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('orders')
          .doc(docRef.id)
          .set({
        'orderId': docRef.id,
        'orderNumber': orderNumber,
        'totalAmount': total,
        'itemCount': cartItems.fold(0, (s, i) => s + i.quantity),
        'status': 'Confirmed',
        'createdAt': FieldValue.serverTimestamp(),
        'paymentMethod': paymentMethod,
      });

      // ── Update user stats ──
      await _firestore.collection('users').doc(userId).set({
        'totalOrders': FieldValue.increment(1),
        'totalSpent': FieldValue.increment(total),
        'lastOrderAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Place order error: $e');
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // ─── Fetch Orders ─────────────────────────────────────────────────────────────
  Future<void> fetchOrders(String userId) async {
    _isLoading = true;
    notifyListeners();
    try {
      final snapshot = await _firestore
          .collection('orders')
          .where('userId', isEqualTo: userId)
          .orderBy('createdAt', descending: true)
          .get();

      _orders = snapshot.docs
          .map((doc) => OrderModel.fromFirestore(doc.data(), doc.id))
          .toList();
    } catch (e) {
      debugPrint('Fetch orders error: $e');
    }
    _isLoading = false;
    notifyListeners();
  }
}

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/cart_model.dart';
import '../models/product_model.dart';

class CartProvider with ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  final List<CartItem> _items = [];
  final Set<String> _wishlist = {};
  String? _userId;

  List<CartItem> get items => _items;
  Set<String> get wishlist => _wishlist;

  int get itemCount => _items.fold(0, (sum, i) => sum + i.quantity);

  // ─── Price getters (used by CartScreen & CheckoutScreen) ─────────────────────
  double get subtotal => _items.fold(0.0, (sum, i) => sum + i.totalPrice);
  double get deliveryFee =>
      subtotal >= 5000 ? 0.0 : 299.0; // free above PKR 5000
  double get total => subtotal + deliveryFee;

  // ─── User ─────────────────────────────────────────────────────────────────────
  void setUser(String uid) {
    _userId = uid;
  }

  void clearUser() {
    _userId = null;
    _items.clear();
    _wishlist.clear();
    notifyListeners();
  }

  // ─── Cart ─────────────────────────────────────────────────────────────────────
  void addToCart(ProductModel product, String size, String color) {
    final index = _items.indexWhere((i) =>
        i.product.id == product.id &&
        i.selectedSize == size &&
        i.selectedColor == color);

    if (index >= 0) {
      _items[index].quantity++;
    } else {
      _items.add(
          CartItem(product: product, selectedSize: size, selectedColor: color));
    }
    notifyListeners();
    _syncCartToFirestore();
  }

  void removeFromCart(int index) {
    _items.removeAt(index);
    notifyListeners();
    _syncCartToFirestore();
  }

  void updateQuantity(int index, int quantity) {
    if (quantity <= 0) {
      _items.removeAt(index);
    } else {
      _items[index].quantity = quantity;
    }
    notifyListeners();
    _syncCartToFirestore();
  }

  void clearCart() {
    _items.clear();
    notifyListeners();
    _syncCartToFirestore();
  }

  // ─── Wishlist ─────────────────────────────────────────────────────────────────
  void toggleWishlist(String productId) {
    if (_wishlist.contains(productId)) {
      _wishlist.remove(productId);
    } else {
      _wishlist.add(productId);
    }
    notifyListeners();
    _syncWishlistToFirestore();
  }

  bool isInWishlist(String productId) => _wishlist.contains(productId);

  // ─── Firestore sync ───────────────────────────────────────────────────────────
  Future<void> _syncCartToFirestore() async {
    if (_userId == null) return;
    try {
      final cartItems = _items
          .map((item) => {
                'productId': item.product.id,
                'name': item.product.name,
                'imageUrl': item.product.imageUrl,
                'price': item.product.finalPrice,
                'quantity': item.quantity,
                'size': item.selectedSize,
                'color': item.selectedColor,
                'category': item.product.category,
              })
          .toList();

      await _firestore.collection('carts').doc(_userId).set({
        'userId': _userId,
        'items': cartItems,
        'itemCount': itemCount,
        'subtotal': subtotal,
        'deliveryFee': deliveryFee,
        'total': total,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('Cart sync error: $e');
    }
  }

  Future<void> _syncWishlistToFirestore() async {
    if (_userId == null) return;
    try {
      await _firestore
          .collection('users')
          .doc(_userId)
          .set({'wishlist': _wishlist.toList()}, SetOptions(merge: true));
    } catch (e) {
      debugPrint('Wishlist sync error: $e');
    }
  }

  Future<void> loadCartFromFirestore(String userId) async {
    _userId = userId;
    try {
      final doc = await _firestore.collection('carts').doc(userId).get();
      if (!doc.exists) return;

      final data = doc.data()!;
      final rawItems = List<Map<String, dynamic>>.from(data['items'] ?? []);

      _items.clear();
      for (final item in rawItems) {
        final product = ProductModel(
          id: item['productId'] ?? '',
          name: item['name'] ?? '',
          description: '',
          price: (item['price'] ?? 0).toDouble(),
          imageUrl: item['imageUrl'] ?? '',
          category: item['category'] ?? '',
        );
        _items.add(CartItem(
          product: product,
          quantity: item['quantity'] ?? 1,
          selectedSize: item['size'] ?? 'M',
          selectedColor: item['color'] ?? 'Default',
        ));
      }

      final userDoc = await _firestore.collection('users').doc(userId).get();
      if (userDoc.exists) {
        final wl = List<String>.from(userDoc.data()?['wishlist'] ?? []);
        _wishlist.addAll(wl);
      }

      notifyListeners();
    } catch (e) {
      debugPrint('Load cart error: $e');
    }
  }
}

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/product_model.dart';

class ProductProvider with ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  List<ProductModel> _products = [];
  List<ProductModel> _filteredProducts = [];
  bool _isLoading = false;
  String? _errorMessage;
  String _searchQuery = '';
  String _selectedCategory = 'All';

  // ─── Getters ────────────────────────────────────────────────────────────────

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String get searchQuery => _searchQuery;
  String get selectedCategory => _selectedCategory;

  /// All unique categories derived from loaded products, prefixed with "All"
  List<String> get categories {
    final cats = _products.map((p) => p.category).toSet().toList();
    cats.sort();
    return ['All', ...cats];
  }

  /// Featured products (unaffected by search/category filters)
  List<ProductModel> get featured =>
      _products.where((p) => p.isFeatured).toList();

  /// Products after applying both category filter and search query
  List<ProductModel> get products => _filteredProducts;

  // ─── Filtering helpers ───────────────────────────────────────────────────────

  void _applyFilters() {
    List<ProductModel> result = List.from(_products);

    // Category filter
    if (_selectedCategory != 'All') {
      result = result
          .where((p) =>
              p.category.toLowerCase() == _selectedCategory.toLowerCase())
          .toList();
    }

    // Search filter
    if (_searchQuery.isNotEmpty) {
      final q = _searchQuery.toLowerCase();
      result = result
          .where((p) =>
              p.name.toLowerCase().contains(q) ||
              p.description.toLowerCase().contains(q) ||
              p.category.toLowerCase().contains(q))
          .toList();
    }

    _filteredProducts = result;
    notifyListeners();
  }

  // ─── Public API ──────────────────────────────────────────────────────────────

  /// Search products by name, description, or category
  void search(String query) {
    _searchQuery = query.trim();
    _applyFilters();
  }

  /// Clear the current search query
  void clearSearch() {
    _searchQuery = '';
    _applyFilters();
  }

  /// Set the active category filter
  void setCategory(String category) {
    _selectedCategory = category;
    _applyFilters();
  }

  // ─── Firestore ───────────────────────────────────────────────────────────────

  Future<void> fetchProducts() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final snapshot = await _firestore.collection('products').get();
      _products = snapshot.docs
          .map((doc) => ProductModel.fromFirestore(doc.data(), doc.id))
          .toList();
      _applyFilters(); // apply any existing filters on fresh data
    } catch (e) {
      _errorMessage = 'Failed to load products: $e';
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> seedMockProducts() async {
    _isLoading = true;
    notifyListeners();

    final existing = await _firestore.collection('products').limit(1).get();
    if (existing.docs.isNotEmpty) {
      await fetchProducts();
      return;
    }

    final sample = [
      {
        'name': 'Floral Midi Dress',
        'description':
            'Elegant floral print midi dress, perfect for any occasion.',
        'price': 4999.0,
        'discountPrice': 3499.0,
        'imageUrl':
            'https://images.unsplash.com/photo-1515372039744-b8f02a3ae446?w=400',
        'category': 'Dresses',
        'sizes': ['XS', 'S', 'M', 'L', 'XL'],
        'colors': ['Pink', 'Blue', 'White'],
        'rating': 4.8,
        'reviewCount': 124,
        'isFeatured': true,
      },
      {
        'name': 'Classic Linen Blazer',
        'description':
            'Timeless linen blazer with a modern cut. Ideal for office or smart casual.',
        'price': 8999.0,
        'discountPrice': null,
        'imageUrl':
            'https://images.unsplash.com/photo-1591047139829-d91aecb6caea?w=400',
        'category': 'Blazers',
        'sizes': ['S', 'M', 'L', 'XL', 'XXL'],
        'colors': ['Beige', 'Navy', 'Grey'],
        'rating': 4.6,
        'reviewCount': 89,
        'isFeatured': true,
      },
      {
        'name': 'Boho Maxi Skirt',
        'description':
            'Free-spirited boho maxi skirt with intricate embroidery details.',
        'price': 3499.0,
        'discountPrice': 2799.0,
        'imageUrl':
            'https://images.unsplash.com/photo-1583496661160-fb5886a0aaaa?w=400',
        'category': 'Dresses',
        'sizes': ['XS', 'S', 'M', 'L'],
        'colors': ['Rust', 'Teal', 'Black'],
        'rating': 4.7,
        'reviewCount': 67,
        'isFeatured': false,
      },
      {
        'name': 'Leather Biker Jacket',
        'description':
            'Premium leather biker jacket with silver hardware details.',
        'price': 12999.0,
        'discountPrice': 9999.0,
        'imageUrl':
            'https://images.unsplash.com/photo-1551028719-00167b16eac5?w=400',
        'category': 'Jackets',
        'sizes': ['S', 'M', 'L', 'XL'],
        'colors': ['Black', 'Brown'],
        'rating': 4.9,
        'reviewCount': 210,
        'isFeatured': true,
      },
      {
        'name': 'Pearl Drop Earrings',
        'description':
            'Elegant freshwater pearl drop earrings with gold-plated hooks.',
        'price': 1499.0,
        'discountPrice': 999.0,
        'imageUrl':
            'https://images.unsplash.com/photo-1535632066927-ab7c9ab60908?w=400',
        'category': 'Accessories',
        'sizes': ['One Size'],
        'colors': ['Gold', 'Silver'],
        'rating': 4.9,
        'reviewCount': 311,
        'isFeatured': true,
      },
      {
        'name': 'Oversized Wool Coat',
        'description':
            'Luxurious oversized wool coat perfect for winter elegance.',
        'price': 15999.0,
        'discountPrice': 12999.0,
        'imageUrl':
            'https://images.unsplash.com/photo-1548624313-0396c75e4b1a?w=400',
        'category': 'Jackets',
        'sizes': ['XS', 'S', 'M', 'L', 'XL'],
        'colors': ['Camel', 'Black', 'Grey'],
        'rating': 4.8,
        'reviewCount': 178,
        'isFeatured': false,
      },
    ];

    for (final p in sample) {
      await _firestore.collection('products').add(p);
    }

    await fetchProducts();
  }
}

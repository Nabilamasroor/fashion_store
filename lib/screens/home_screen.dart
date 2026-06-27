import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../providers/auth_provider.dart';
import '../providers/product_provider.dart';
import '../providers/cart_provider.dart';
import '../models/product_model.dart';
import 'product_detail_screen.dart';
import 'cart_screen.dart';
import 'orders_screen.dart';
import 'profile_screen.dart';
import 'login_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0;
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ProductProvider>().fetchProducts();
    });
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _shopPage(),
      const CartScreen(),
      const OrdersScreen(),
      const ProfileScreen(),
    ];
    return Scaffold(
      backgroundColor: const Color(0xFF151515),
      body: pages[_tab],
      bottomNavigationBar: _bottomNav(),
    );
  }

  Widget _bottomNav() {
    final cart = context.watch<CartProvider>();
    return BottomNavigationBar(
      currentIndex: _tab,
      onTap: (i) => setState(() => _tab = i),
      type: BottomNavigationBarType.fixed,
      backgroundColor: Colors.black,
      selectedItemColor: Colors.white,
      unselectedItemColor: Colors.white38,
      items: [
        const BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home),
            label: 'Home'),
        BottomNavigationBarItem(
          icon: cart.itemCount > 0
              ? Badge(
                  label: Text('${cart.itemCount}'),
                  child: const Icon(Icons.shopping_bag_outlined))
              : const Icon(Icons.shopping_bag_outlined),
          activeIcon: const Icon(Icons.shopping_bag),
          label: 'Cart',
        ),
        const BottomNavigationBarItem(
            icon: Icon(Icons.receipt_long_outlined),
            activeIcon: Icon(Icons.receipt_long),
            label: 'Orders'),
        const BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            activeIcon: Icon(Icons.person),
            label: 'Profile'),
      ],
    );
  }

  Widget _shopPage() {
    final products = context.watch<ProductProvider>();
    return CustomScrollView(slivers: [
      SliverAppBar(
        expandedHeight: 160,
        floating: false,
        pinned: true,
        backgroundColor: Colors.black,
        flexibleSpace: FlexibleSpaceBar(
          background: Container(
            color: Colors.black,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 60),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Text(
                            'Hello, ${context.watch<AuthProvider>().user?.displayName?.split(' ').first ?? 'Fashionista'} 👋',
                            style: const TextStyle(
                                color: Colors.white54, fontSize: 13)),
                        const Spacer(),
                        GestureDetector(
                          onTap: () async {
                            await context.read<AuthProvider>().signOut();
                            if (mounted) {
                              Navigator.pushReplacement(
                                  context,
                                  MaterialPageRoute(
                                      builder: (_) => const LoginScreen()));
                            }
                          },
                          child: const Icon(Icons.logout,
                              color: Colors.white38, size: 20),
                        ),
                      ]),
                      const SizedBox(height: 6),
                      const Text('L U X E',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 28,
                              fontWeight: FontWeight.w300,
                              letterSpacing: 8)),
                    ]),
              ),
            ),
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (v) => context.read<ProductProvider>().search(v),
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Search products...',
                hintStyle: const TextStyle(color: Colors.white38),
                prefixIcon:
                    const Icon(Icons.search, color: Colors.white38, size: 20),
                filled: true,
                fillColor: const Color(0xFF1F1F1F),
                contentPadding: EdgeInsets.zero,
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(30),
                    borderSide: BorderSide.none),
              ),
            ),
          ),
        ),
      ),
      SliverToBoxAdapter(child: _categories()),
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
          child: Text('All Products (${products.products.length})',
              style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  letterSpacing: 1)),
        ),
      ),
      products.isLoading
          ? const SliverToBoxAdapter(
              child: Center(
                  child: Padding(
                      padding: EdgeInsets.all(40),
                      child: CircularProgressIndicator(color: Colors.white))))
          : products.products.isEmpty
              ? SliverToBoxAdapter(
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(40),
                      child: Column(children: [
                        const Icon(Icons.inventory_2_outlined,
                            size: 60, color: Colors.white24),
                        const SizedBox(height: 16),
                        const Text('No products found',
                            style: TextStyle(color: Colors.white54)),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: () => context
                              .read<ProductProvider>()
                              .seedMockProducts(),
                          child: const Text('Load Products'),
                        ),
                      ]),
                    ),
                  ),
                )
              : SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  sliver: SliverGrid(
                    delegate: SliverChildBuilderDelegate(
                        (ctx, i) => _productCard(products.products[i]),
                        childCount: products.products.length),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      childAspectRatio: 0.62,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                    ),
                  ),
                ),
      const SliverToBoxAdapter(child: SizedBox(height: 20)),
    ]);
  }

  Widget _categories() {
    final p = context.watch<ProductProvider>(); // ✅ instance, not class
    return SizedBox(
      height: 50,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
        itemCount:
            p.categories.length, // ✅ FIXED: was ProductProvider.categories
        itemBuilder: (_, i) {
          final cat =
              p.categories[i]; // ✅ FIXED: was ProductProvider.categories
          final sel = p.selectedCategory == cat;
          return GestureDetector(
            onTap: () => context.read<ProductProvider>().setCategory(cat),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.only(right: 10),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
              decoration: BoxDecoration(
                color: sel ? Colors.white : Colors.transparent,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: sel ? Colors.white : Colors.white24),
              ),
              child: Text(cat.toUpperCase(),
                  style: TextStyle(
                      color: sel ? Colors.black : Colors.white54,
                      fontWeight: sel ? FontWeight.bold : FontWeight.normal,
                      fontSize: 11,
                      letterSpacing: 1.5)),
            ),
          );
        },
      ),
    );
  }

  Widget _productCard(ProductModel p) {
    final cart = context.read<CartProvider>();
    return GestureDetector(
      onTap: () => Navigator.push(context,
          MaterialPageRoute(builder: (_) => ProductDetailScreen(product: p))),
      child: Container(
        decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            color: const Color(0xFF1F1F1F)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Stack(children: [
            ClipRRect(
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(12)),
              child: CachedNetworkImage(
                imageUrl: p.imageUrl,
                height: 200,
                width: double.infinity,
                fit: BoxFit.cover,
                placeholder: (_, __) => Container(
                    height: 200,
                    color: Colors.white10,
                    child: const Center(
                        child: CircularProgressIndicator(
                            color: Colors.white24, strokeWidth: 2))),
                errorWidget: (_, __, ___) => Container(
                    height: 200,
                    color: Colors.white10,
                    child: const Icon(Icons.image_outlined,
                        color: Colors.white24, size: 40)),
              ),
            ),
            if (p.discountPrice != null)
              Positioned(
                  top: 8,
                  left: 8,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                    decoration: BoxDecoration(
                        color: Colors.red,
                        borderRadius: BorderRadius.circular(4)),
                    child: Text('-${p.discountPercent}%',
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold)),
                  )),
            Positioned(
              top: 8,
              right: 8,
              child: GestureDetector(
                onTap: () {
                  cart.toggleWishlist(p.id);
                  setState(() {});
                },
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: const BoxDecoration(
                      color: Colors.black54, shape: BoxShape.circle),
                  child: Icon(
                    cart.isInWishlist(p.id)
                        ? Icons.favorite
                        : Icons.favorite_border,
                    size: 16,
                    color: cart.isInWishlist(p.id) ? Colors.red : Colors.white,
                  ),
                ),
              ),
            ),
          ]),
          Padding(
            padding: const EdgeInsets.all(10),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(p.name,
                  style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Colors.white),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis),
              const SizedBox(height: 4),
              Row(children: [
                const Icon(Icons.star, size: 11, color: Colors.amber),
                const SizedBox(width: 2),
                Text('${p.rating}',
                    style:
                        const TextStyle(fontSize: 10, color: Colors.white54)),
              ]),
              const SizedBox(height: 6),
              Row(children: [
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('PKR ${p.finalPrice.toStringAsFixed(0)}',
                      style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Colors.white)),
                  if (p.discountPrice != null)
                    Text('PKR ${p.price.toStringAsFixed(0)}',
                        style: const TextStyle(
                            fontSize: 10,
                            color: Colors.white38,
                            decoration: TextDecoration.lineThrough,
                            decorationColor: Colors.white38)),
                ]),
                const Spacer(),
                GestureDetector(
                  onTap: () {
                    cart.addToCart(p, p.sizes.isNotEmpty ? p.sizes.first : 'M',
                        p.colors.isNotEmpty ? p.colors.first : 'Default');
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                        content: Text('Added to cart!'),
                        duration: Duration(seconds: 1),
                        backgroundColor: Colors.white10));
                  },
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: const BoxDecoration(
                        color: Colors.white, shape: BoxShape.circle),
                    child: const Icon(Icons.add, color: Colors.black, size: 16),
                  ),
                ),
              ]),
            ]),
          ),
        ]),
      ),
    );
  }
}

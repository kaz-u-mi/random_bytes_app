import 'dart:math';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:random_bytes_app/automata/checkout_dfa.dart';
import 'package:random_bytes_app/models/models.dart';
import 'package:random_bytes_app/screens/checkout_screen.dart';
import 'package:random_bytes_app/screens/item_list_screen.dart';
import 'package:random_bytes_app/screens/my_orders_screen.dart';
import 'package:random_bytes_app/screens/profile_screen.dart';
import 'package:random_bytes_app/services/database_service.dart';

const Color softPink = Color(0xFFFDE2E4);
const Color backgroundGray = Color(0xFFF8F9FA);
const Color primaryPurple = Color(0xFFB8A2D6);
const Color cardPink = Color(0xFFFDE2E4);

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  /// One checkout DFA session (cart + state) for this customer.
  final CheckoutSession session = CheckoutSession();
  final Random _random = Random();

  void _refresh() {
    if (mounted) setState(() {});
  }

  Future<void> _openCheckout() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => CheckoutScreen(session: session)),
    );
    _refresh();
  }

  Future<void> _openProduct(Product p) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ItemListScreen(product: p, session: session),
      ),
    );
    _refresh();
  }

  void _addToCart(Product p) {
    final result = session.apply(CheckoutInput.addItem);
    if (!result.isValid) {
      _snack(result.message, isError: true);
      return;
    }
    setState(() => session.cart.add(p));
    _snack('${p.name} added to cart');
  }

  void _snack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(msg),
        duration: const Duration(seconds: 2),
        backgroundColor: isError ? Colors.redAccent : primaryPurple,
        behavior: SnackBarBehavior.floating,
      ));
  }

  /// "Surprise Me!" — picks a random Available snack.
  void _surpriseMe(List<Product> products) {
    final choices = products
        .where((p) => p.canOrder && session.cart.quantityOf(p.sku) < p.stock)
        .toList();

    if (choices.isEmpty) {
      _snack('No available snacks right now. Check back later!', isError: true);
      return;
    }

    final pick = choices[_random.nextInt(choices.length)];

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text('YOUR SURPRISE!',
            textAlign: TextAlign.center,
            style: GoogleFonts.pressStart2p(fontSize: 12, color: primaryPurple)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.card_giftcard, size: 80, color: primaryPurple),
            const SizedBox(height: 12),
            Text(pick.name,
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                    fontSize: 20, fontWeight: FontWeight.bold)),
            if (pick.description.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(pick.description,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.poppins(
                        fontSize: 12, color: Colors.black54)),
              ),
            const SizedBox(height: 8),
            Text('₱${pick.price.toStringAsFixed(2)}',
                style: GoogleFonts.poppins(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: primaryPurple)),
          ],
        ),
        actionsAlignment: MainAxisAlignment.spaceBetween,
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _surpriseMe(products);
            },
            child: const Text('Try again'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: primaryPurple),
            onPressed: () {
              Navigator.pop(ctx);
              _addToCart(pick);
            },
            child: const Text('Add to Cart',
                style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isWeb = size.width > 600;

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: backgroundGray,
      drawer: _buildDrawer(),
      body: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 1000),
          child: Column(
            children: [
              Container(
                padding: EdgeInsets.fromLTRB(15, isWeb ? 40 : 60, 25, 40),
                decoration: const BoxDecoration(
                  color: softPink,
                  borderRadius: BorderRadius.only(
                    bottomLeft: Radius.circular(40),
                    bottomRight: Radius.circular(40),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.menu,
                              color: primaryPurple, size: 30),
                          onPressed: () =>
                              _scaffoldKey.currentState?.openDrawer(),
                        ),
                        Text(
                          "RANDOM BYTES",
                          style: GoogleFonts.pressStart2p(
                              fontSize: isWeb ? 18 : 14, color: primaryPurple),
                        ),
                        _buildHeaderActions(),
                      ],
                    ),
                    const SizedBox(height: 35),
                    _buildHeaderText(isWeb),
                  ],
                ),
              ),
              Expanded(
                child: StreamBuilder<List<Product>>(
                  stream: DatabaseService.streamProducts(),
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return const Center(
                          child: Text("Something went wrong"));
                    }
                    if (!snapshot.hasData) {
                      return const Center(
                          child:
                          CircularProgressIndicator(color: primaryPurple));
                    }

                    final products = snapshot.data!;
                    // Available items first, Sold items last.
                    products.sort((a, b) {
                      if (a.canOrder == b.canOrder) {
                        return a.name.compareTo(b.name);
                      }
                      return a.canOrder ? -1 : 1;
                    });

                    return ListView(
                      padding: const EdgeInsets.symmetric(vertical: 25),
                      children: [
                        _surpriseButton(products),
                        const SizedBox(height: 30),
                        _sectionHeader("Today's Snacks"),
                        const SizedBox(height: 20),
                        products.isEmpty
                            ? const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 25),
                          child: Text(
                              "No snacks available today! Check back later."),
                        )
                            : _buildProductList(products, isClickable: true),
                        const SizedBox(height: 35),
                        _sectionHeader("Our Menu Gallery"),
                        const SizedBox(height: 20),
                        _buildProductList(_galleryItems, isClickable: false),
                        const SizedBox(height: 40),
                      ],
                    );
                  },
                ),
              )
            ],
          ),
        ),
      ),
    );
  }

  static final List<Product> _galleryItems = [
    Product(name: 'Cookies - Matcha', sku: 'G-001', category: 'Gallery', basePrice: 55, discountedPrice: 55, stock: 10, description: '', supplier: '', dateAdded: '', imageUrl: ''),
    Product(name: 'Cookies - Choco Chip', sku: 'G-002', category: 'Gallery', basePrice: 55, discountedPrice: 55, stock: 10, description: '', supplier: '', dateAdded: '', imageUrl: ''),
    Product(name: 'Brownies', sku: 'G-003', category: 'Gallery', basePrice: 55, discountedPrice: 55, stock: 10, description: '', supplier: '', dateAdded: '', imageUrl: ''),
    Product(name: 'Mini Donuts', sku: 'G-004', category: 'Gallery', basePrice: 55, discountedPrice: 55, stock: 10, description: '', supplier: '', dateAdded: '', imageUrl: ''),
  ];

  Widget _surpriseButton(List<Product> products) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 25),
      child: SizedBox(
        width: double.infinity,
        height: 64,
        child: ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: primaryPurple,
            elevation: 4,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22)),
          ),
          onPressed: () => _surpriseMe(products),
          icon: const Icon(Icons.casino_outlined, color: Colors.white),
          label: Text('SURPRISE ME!',
              style:
              GoogleFonts.pressStart2p(fontSize: 12, color: Colors.white)),
        ),
      ),
    );
  }

  Widget _buildProductList(List<Product> products,
      {required bool isClickable}) {
    return SizedBox(
      height: 270,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 25),
        itemCount: products.length,
        itemBuilder: (context, index) {
          final p = products[index];
          return _ProductCard(
            product: p,
            isClickable: isClickable,
            onTap: () => _openProduct(p),
          );
        },
      ),
    );
  }

  Widget _buildHeaderText(bool isWeb) {
    return Padding(
      padding: const EdgeInsets.only(left: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Sweet Surprises,\nOne Byte at a time.",
            style: GoogleFonts.poppins(
              fontSize: isWeb ? 42 : 32,
              fontWeight: FontWeight.bold,
              color: Colors.white,
              height: 1.1,
              shadows: [
                const Shadow(
                    color: Colors.black12,
                    blurRadius: 10,
                    offset: Offset(0, 5))
              ],
            ),
          ),
          const SizedBox(height: 15),
          Text(
            "Can't decide? Tap Surprise Me for a random snack!",
            style: GoogleFonts.poppins(
                fontSize: isWeb ? 14 : 11,
                color: Colors.black54,
                fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderActions() {
    final count = session.cart.totalQuantity;
    return Row(
      children: [
        Badge(
          isLabelVisible: count > 0,
          label: Text('$count'),
          backgroundColor: Colors.redAccent,
          child: IconButton(
            icon: const Icon(Icons.shopping_cart_outlined,
                color: primaryPurple),
            onPressed: _openCheckout,
          ),
        ),
        const SizedBox(width: 15),
        InkWell(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ProfileScreen()),
            );
          },
          child: const CircleAvatar(
            radius: 16,
            backgroundColor: Colors.white,
            child: Icon(Icons.person, size: 20, color: primaryPurple),
          ),
        )
      ],
    );
  }

  Widget _buildDrawer() {
    return Drawer(
      child: Column(
        children: [
          DrawerHeader(
            decoration: const BoxDecoration(color: softPink),
            child: Center(
              child: Text("RANDOM\nBYTES",
                  textAlign: TextAlign.center,
                  style: GoogleFonts.pressStart2p(
                      fontSize: 18, color: primaryPurple)),
            ),
          ),
          _drawerTile(
              Icons.home_outlined, "Home", () => Navigator.pop(context)),
          _drawerTile(Icons.shopping_cart_outlined, "My Cart", () {
            Navigator.pop(context);
            _openCheckout();
          }),
          _drawerTile(Icons.receipt_long_outlined, "My Orders & Tickets", () {
            Navigator.pop(context);
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const MyOrdersScreen()),
            );
          }),
          const Spacer(),
          _drawerTile(Icons.exit_to_app, "Logout", () async {
            await DatabaseService.logout();
            if (!mounted) return;
            Navigator.pushNamedAndRemoveUntil(
                context, '/login', (route) => false);
          }, color: Colors.redAccent),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _drawerTile(IconData icon, String title, VoidCallback onTap,
      {Color color = primaryPurple}) {
    return ListTile(
      leading: Icon(icon, color: color),
      title:
      Text(title, style: GoogleFonts.poppins(fontWeight: FontWeight.w500)),
      onTap: onTap,
    );
  }

  Widget _sectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 25),
      child: Text(
        title,
        style: GoogleFonts.poppins(
            fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87),
      ),
    );
  }
}

class _ProductCard extends StatelessWidget {
  final Product product;
  final bool isClickable;
  final VoidCallback onTap;

  const _ProductCard({
    required this.product,
    required this.isClickable,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isSold = isClickable && !product.canOrder;
    final enabled = isClickable && !isSold;

    return Padding(
      padding: const EdgeInsets.only(right: 20, bottom: 10),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30),
        elevation: 2,
        child: InkWell(
          borderRadius: BorderRadius.circular(30),
          onTap: enabled ? onTap : null,
          child: Container(
            width: 170,
            padding: const EdgeInsets.all(15),
            child: Opacity(
              opacity: enabled ? 1.0 : 0.6,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: cardPink.withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          const Icon(Icons.cookie,
                              size: 60, color: primaryPurple),
                          if (isSold)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 4),
                              color: Colors.red.withValues(alpha: 0.85),
                              child: const Text("SOLD",
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold)),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(product.name,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 13),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                  if (isClickable)
                    Text(
                      isSold ? "Sold" : "Available • ${product.stock} left",
                      style: TextStyle(
                          fontSize: 10,
                          color: isSold ? Colors.redAccent : Colors.green),
                    )
                  else
                    const Text("Gallery",
                        style: TextStyle(fontSize: 10, color: Colors.black38)),
                  const Spacer(),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('₱${product.price.toStringAsFixed(2)}',
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 15)),
                      Icon(
                          isClickable
                              ? Icons.add_shopping_cart
                              : Icons.visibility,
                          size: 18,
                          color: primaryPurple),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:random_bytes_app/models/models.dart';
import 'package:random_bytes_app/screens/checkout_screen.dart' as checkout;
import 'package:random_bytes_app/screens/item_list_screen.dart';
import 'package:random_bytes_app/screens/my_orders_screen.dart';
import 'package:random_bytes_app/screens/profile_screen.dart' as profile;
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
  final List<Map<String, String>> cart = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    await Future.delayed(const Duration(seconds: 1));
    if (mounted) {
      setState(() => _isLoading = false);
    }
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
                          icon: const Icon(Icons.menu, color: primaryPurple, size: 30),
                          onPressed: () => _scaffoldKey.currentState?.openDrawer(),
                        ),
                        Text(
                          "RANDOM BYTES",
                          style: GoogleFonts.pressStart2p(fontSize: isWeb ? 18 : 14, color: primaryPurple),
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
                child: StreamBuilder<QuerySnapshot>(
                  // 1. Listen to the 'products' collection in Firestore
                  stream: FirebaseFirestore.instance.collection('products').snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return const Center(child: Text("Something went wrong"));
                    }

                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator(color: primaryPurple));
                    }

                    final List<Product> firebaseProducts = snapshot.data!.docs.map((doc) {
                      return Product.fromMap(doc.data() as Map<String, dynamic>);
                    }).toList();

                    return ListView(
                      padding: const EdgeInsets.symmetric(vertical: 25),
                      children: [
                        _sectionHeader("Dessert Blind Box (Available Now)"),
                        const SizedBox(height: 20),

                        firebaseProducts.isEmpty
                            ? const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 25),
                          child: Text("No desserts available today! Check back later."),
                        )
                            : _buildProductList(firebaseProducts, isClickable: true),

                        const SizedBox(height: 35),
                        _sectionHeader("Our Menu Gallery"),
                        const SizedBox(height: 20),

                        _buildProductList([
                          Product(name: 'Cookies - Matcha', sku: 'G-001', category: 'Gallery', basePrice: 55, discountedPrice: 55, stock: 10, description: '', supplier: '', dateAdded: '', imageUrl: ''),
                          Product(name: 'Cookies - Choco Chip', sku: 'G-002', category: 'Gallery', basePrice: 55, discountedPrice: 55, stock: 10, description: '', supplier: '', dateAdded: '', imageUrl: ''),
                          Product(name: 'Brownies', sku: 'G-003', category: 'Gallery', basePrice: 55, discountedPrice: 55, stock: 10, description: '', supplier: '', dateAdded: '', imageUrl: ''),
                          Product(name: 'Mini Donuts', sku: 'G-004', category: 'Gallery', basePrice: 55, discountedPrice: 55, stock: 10, description: '', supplier: '', dateAdded: '', imageUrl: ''),
                        ], isClickable: false),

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

  Widget _buildProductList(List<Product> products, {required bool isClickable}) {
    return SizedBox(
      height: 260,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 25),
        itemCount: products.length,
        itemBuilder: (context, index) {
          final p = products[index];
          return _ProductCard(
            p.name, 
            "₱${p.basePrice}", 
            p.category == 'Dessert' ? Icons.inventory_2 : Icons.cookie,
            stock: p.stock,
            cart: cart, 
            isClickable: isClickable,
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
              shadows: [const Shadow(color: Colors.black12, blurRadius: 10, offset: Offset(0, 5))],
            ),
          ),
          const SizedBox(height: 15),
          Text(
            "Explore our daily Blind Box surprises!",
            style: GoogleFonts.poppins(fontSize: isWeb ? 14 : 11, color: Colors.black54, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderActions() {
    return Row(
      children: [
        IconButton(
          icon: const Icon(Icons.shopping_cart_outlined, color: primaryPurple),
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => checkout.CheckoutScreen(
                  cart: cart, 
                  completedOrders: DatabaseService.orders,
                ),
              ),
            );
          },
        ),
        const SizedBox(width: 15),
        InkWell(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => profile.ProfileScreen(
                  cart: cart,
                  completedOrders: DatabaseService.orders,
                ),
              ),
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
                  style: GoogleFonts.pressStart2p(fontSize: 18, color: primaryPurple)),
            ),
          ),
          _drawerTile(Icons.home_outlined, "Home", () => Navigator.pop(context)),
          _drawerTile(Icons.shopping_cart_outlined, "My Cart", () {
            Navigator.pop(context);
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => checkout.CheckoutScreen(
                  cart: cart, 
                  completedOrders: DatabaseService.orders,
                ),
              ),
            );
          }),
          _drawerTile(Icons.receipt_long_outlined, "My Orders", () {
            Navigator.pop(context);
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const MyOrdersScreen()),
            );
          }),
          const Spacer(),
          _drawerTile(Icons.exit_to_app, "Logout", () {
            Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
          }, color: Colors.redAccent),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _drawerTile(IconData icon, String title, VoidCallback onTap, {Color color = primaryPurple}) {
    return ListTile(
      leading: Icon(icon, color: color),
      title: Text(title, style: GoogleFonts.poppins(fontWeight: FontWeight.w500)),
      onTap: onTap,
    );
  }

  Widget _sectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 25),
      child: Text(
        title,
        style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87),
      ),
    );
  }
}

class _ProductCard extends StatelessWidget {
  final String title;
  final String price;
  final IconData icon;
  final int stock;
  final List<Map<String, String>> cart;
  final bool isClickable;

  const _ProductCard(
    this.title, 
    this.price, 
    this.icon, {
    required this.stock,
    required this.cart,
    this.isClickable = true,
  });

  @override
  Widget build(BuildContext context) {
    bool isOutOfStock = stock <= 0;

    return Padding(
      padding: const EdgeInsets.only(right: 20, bottom: 10),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30),
        elevation: 2,
        child: InkWell(
          borderRadius: BorderRadius.circular(30),
          onTap: (isClickable && !isOutOfStock) ? () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => ItemListScreen(
                  title: title,
                  price: price,
                  cart: cart,
                  completedOrders: DatabaseService.orders,
                ),
              ),
            );
          } : null,
          child: Container(
            width: 170,
            padding: const EdgeInsets.all(15),
            child: Opacity(
              opacity: (isClickable && !isOutOfStock) ? 1.0 : 0.6,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: cardPink.withOpacity(0.5),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Icon(icon, size: 60, color: primaryPurple),
                          if (isOutOfStock && isClickable)
                            Container(
                              padding: const EdgeInsets.all(4),
                              color: Colors.red.withOpacity(0.8),
                              child: const Text("OUT OF STOCK", style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13), maxLines: 1, overflow: TextOverflow.ellipsis),
                  Text(isOutOfStock ? "Restocking soon" : "Stock: $stock", style: const TextStyle(fontSize: 10, color: Colors.black38)),
                  const Spacer(),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(price, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                      Icon(isClickable ? Icons.add_shopping_cart : Icons.visibility, size: 18, color: primaryPurple),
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

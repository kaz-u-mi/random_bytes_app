import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:random_bytes_app/models/models.dart';
import 'package:random_bytes_app/screens/checkout_screen.dart';
import 'package:random_bytes_app/services/database_service.dart';

class ItemListScreen extends StatefulWidget {
  final String title;
  final String price;
  final List<Map<String, String>> cart;
  final List<AppOrder> completedOrders;

  const ItemListScreen({
    super.key,
    required this.cart,
    required this.completedOrders,
    this.title = "Sweet Surprise",
    this.price = "₱55.00",
  });

  @override
  State<ItemListScreen> createState() => _ItemListScreenState();
}

class _ItemListScreenState extends State<ItemListScreen> {
  void addToCart(String name, String price) {
    setState(() {
      widget.cart.add({"name": name, "price": price});
    });

    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text("$name added to cart"),
        duration: const Duration(seconds: 1),
        backgroundColor: const Color(0xFFB8A2D6),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const Color softPink = Color(0xFFFDE2E4);
    const Color primaryPurple = Color(0xFFB8A2D6);
    final isWeb = MediaQuery.of(context).size.width > 600;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: primaryPurple),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text("RANDOM BYTES", style: GoogleFonts.pressStart2p(fontSize: 12, color: primaryPurple)),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.shopping_cart_outlined, color: primaryPurple),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => CheckoutScreen(
                    cart: widget.cart, 
                    completedOrders: DatabaseService.orders,
                  ),
                ),
              );
            },
          ),
          const SizedBox(width: 15),
        ],
      ),
      body: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 800),
          child: SingleChildScrollView(
            child: Column(
              children: [
                Container(
                  margin: const EdgeInsets.all(20),
                  padding: const EdgeInsets.all(30),
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: softPink.withAlpha(128),
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Column(
                    children: [
                      Icon(Icons.card_giftcard, size: isWeb ? 200 : 120, color: softPink),
                      const SizedBox(height: 20),
                      Text(widget.title, style: GoogleFonts.poppins(fontSize: 22, fontWeight: FontWeight.bold)),
                      Text("Good Quality Affordable Desserts at Random.",
                          textAlign: TextAlign.center,
                          style: GoogleFonts.poppins(fontSize: 12, color: Colors.black45)),
                      const SizedBox(height: 10),
                      Text(widget.price, style: GoogleFonts.poppins(fontSize: 24, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 20),
                      SizedBox(
                        width: 200,
                        height: 50,
                        child: ElevatedButton(
                          onPressed: () => addToCart(widget.title, widget.price),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: primaryPurple,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                          ),
                          child: const Text("Add to Cart", style: TextStyle(color: Colors.white)),
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(25),
                  decoration: const BoxDecoration(
                    color: softPink,
                    borderRadius: BorderRadius.only(topLeft: Radius.circular(40), topRight: Radius.circular(40)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("Add More Items", style: GoogleFonts.poppins(fontWeight: FontWeight.bold, color: Colors.white)),
                      const SizedBox(height: 15),
                      _buildAddOnItem("Blind Box - No Nuts", "₱55"),
                      const SizedBox(height: 10),
                      _buildAddOnItem("Blind Box - Regular", "₱55"),
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAddOnItem(String name, String price) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Container(
            height: 50,
            width: 50,
            decoration: BoxDecoration(color: Colors.grey[200], borderRadius: BorderRadius.circular(10)),
            child: const Icon(Icons.cake, color: Color(0xFFB8A2D6)),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                Text(price, style: const TextStyle(fontSize: 11, color: Colors.black45)),
              ],
            ),
          ),
          ElevatedButton(
            onPressed: () => addToCart(name, price),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFB8A2D6).withAlpha(51),
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text("Add", style: TextStyle(color: Color(0xFFB8A2D6), fontSize: 11)),
          ),
        ],
      ),
    );
  }
}

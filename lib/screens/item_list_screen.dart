import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:random_bytes_app/automata/checkout_dfa.dart';
import 'package:random_bytes_app/models/models.dart';
import 'package:random_bytes_app/screens/checkout_screen.dart';
import 'package:random_bytes_app/services/database_service.dart';

/// Product details + "add more items" list. Part of the Browsing state.
class ItemListScreen extends StatefulWidget {
  final Product product;
  final CheckoutSession session;

  const ItemListScreen({
    super.key,
    required this.product,
    required this.session,
  });

  @override
  State<ItemListScreen> createState() => _ItemListScreenState();
}

class _ItemListScreenState extends State<ItemListScreen> {
  static const Color softPink = Color(0xFFFDE2E4);
  static const Color primaryPurple = Color(0xFFB8A2D6);

  Cart get cart => widget.session.cart;

  void addToCart(Product p) {
    if (!p.canOrder) {
      _snack('${p.name} is Sold.', isError: true);
      return;
    }
    if (cart.quantityOf(p.sku) >= p.stock) {
      _snack('Only ${p.stock} ${p.name} left — already all in your cart.',
          isError: true);
      return;
    }
    final result = widget.session.apply(CheckoutInput.addItem);
    if (!result.isValid) {
      _snack(result.message, isError: true);
      return;
    }
    setState(() => cart.add(p));
    _snack("${p.name} added to cart");
  }

  void _snack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(msg),
        duration: const Duration(seconds: 1),
        backgroundColor: isError ? Colors.redAccent : primaryPurple,
        behavior: SnackBarBehavior.floating,
      ));
  }

  Future<void> _openCheckout() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
          builder: (_) => CheckoutScreen(session: widget.session)),
    );
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final isWeb = MediaQuery.of(context).size.width > 600;
    final count = cart.totalQuantity;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: primaryPurple),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text("RANDOM BYTES",
            style: GoogleFonts.pressStart2p(fontSize: 12, color: primaryPurple)),
        centerTitle: true,
        actions: [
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
        ],
      ),
      // Live product data so Available/Sold and stock are always current.
      body: StreamBuilder<List<Product>>(
        stream: DatabaseService.streamProducts(),
        builder: (context, snapshot) {
          final all = snapshot.data ?? [widget.product];
          final product = all.firstWhere(
                (p) => p.sku == widget.product.sku,
            orElse: () => widget.product,
          );
          final others = all
              .where((p) => p.sku != product.sku && p.canOrder)
              .toList();

          return Center(
            child: Container(
              constraints: const BoxConstraints(maxWidth: 800),
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    _mainCard(product, isWeb),
                    if (others.isNotEmpty) _othersSection(others),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _mainCard(Product product, bool isWeb) {
    final sold = !product.canOrder;
    return Container(
      margin: const EdgeInsets.all(20),
      padding: const EdgeInsets.all(30),
      width: double.infinity,
      decoration: BoxDecoration(
        color: softPink.withAlpha(128),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Column(
        children: [
          Icon(Icons.card_giftcard,
              size: isWeb ? 200 : 120, color: primaryPurple),
          const SizedBox(height: 20),
          Text(product.name,
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                  fontSize: 22, fontWeight: FontWeight.bold)),
          Text(
              product.description.isNotEmpty
                  ? product.description
                  : "Good Quality Affordable Desserts at Random.",
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(fontSize: 12, color: Colors.black45)),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: (sold ? Colors.redAccent : Colors.green)
                  .withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              sold ? 'Sold' : 'Available • ${product.stock} left',
              style: GoogleFonts.poppins(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: sold ? Colors.redAccent : Colors.green,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text('₱${product.price.toStringAsFixed(2)}',
              style: GoogleFonts.poppins(
                  fontSize: 24, fontWeight: FontWeight.bold)),
          if (cart.quantityOf(product.sku) > 0)
            Text('In cart: ${cart.quantityOf(product.sku)}',
                style:
                GoogleFonts.poppins(fontSize: 12, color: primaryPurple)),
          const SizedBox(height: 20),
          SizedBox(
            width: 200,
            height: 50,
            child: ElevatedButton(
              onPressed: sold ? null : () => addToCart(product),
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryPurple,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20)),
              ),
              child: Text(sold ? "Sold" : "Add to Cart",
                  style: const TextStyle(color: Colors.white)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _othersSection(List<Product> others) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(25),
      decoration: const BoxDecoration(
        color: softPink,
        borderRadius: BorderRadius.only(
            topLeft: Radius.circular(40), topRight: Radius.circular(40)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("Add More Items",
              style: GoogleFonts.poppins(
                  fontWeight: FontWeight.bold, color: Colors.black87)),
          const SizedBox(height: 15),
          for (final p in others) ...[
            _buildAddOnItem(p),
            const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }

  Widget _buildAddOnItem(Product p) {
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
            decoration: BoxDecoration(
                color: Colors.grey[200],
                borderRadius: BorderRadius.circular(10)),
            child: const Icon(Icons.cake, color: primaryPurple),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p.name,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 13)),
                Text('₱${p.price.toStringAsFixed(2)} • ${p.stock} left',
                    style:
                    const TextStyle(fontSize: 11, color: Colors.black45)),
              ],
            ),
          ),
          ElevatedButton(
            onPressed: () => addToCart(p),
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryPurple.withAlpha(51),
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text("Add",
                style: TextStyle(color: primaryPurple, fontSize: 11)),
          ),
        ],
      ),
    );
  }
}
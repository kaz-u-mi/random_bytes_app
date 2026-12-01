import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'database_service.dart';
import 'models.dart';

class CheckoutScreen extends StatefulWidget {
  final List<Map<String, String>> cart;
  final List<AppOrder> completedOrders;

  const CheckoutScreen({
    super.key,
    required this.cart,
    required this.completedOrders,
  });

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _courseController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  bool _sendReceipt = false;

  @override
  void dispose() {
    _nameController.dispose();
    _courseController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  // --- INTEGRATED LOGIC ---
  void _processOrder() async {
    if (_formKey.currentState!.validate()) {
      // 1. Calculate Total
      double total = 0;
      for (var item in widget.cart) {
        String cleanPrice = item['price']!.replaceAll('₱', '').replaceAll(',', '').trim();
        total += double.tryParse(cleanPrice) ?? 0;
      }

      // 2. Create Order Object
      final newOrder = AppOrder(
        id: DateTime.now().millisecondsSinceEpoch.toString().substring(8),
        items: widget.cart.map((e) => e['name']).join(", "),
        total: "₱${total.toStringAsFixed(2)}",
        date: "${DateTime.now().month}/${DateTime.now().day}/${DateTime.now().year}",
        customer: _nameController.text,
        course: _courseController.text,
      );

      try {
        // 3. Save Order to Firestore (This links it to the User for History)
        await DatabaseService.placeOrder(newOrder);

        // 4. Reduce Stock for each item in Cart
        for (var item in widget.cart) {
          String sku = item['sku'] ?? '';
          if (sku.isNotEmpty) {
            await DatabaseService.reduceStock(sku, 1);
          }
        }

        if (!mounted) return;

        // 5. Success Dialog
        showDialog(
          context: context,
          barrierDismissible: false, // Force them to click OK
          builder: (context) => AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Text("SUCCESS!", style: GoogleFonts.pressStart2p(fontSize: 12)),
            content: Text(
              "Thank you, ${_nameController.text}!\n\nYour order has been placed and stock has been updated.",
              style: GoogleFonts.poppins(),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(context); // Close dialog
                  Navigator.pop(context); // Back to Dashboard
                  widget.cart.clear();    // Empty the cart
                },
                child: const Text("OK", style: TextStyle(color: Color(0xFFB8A2D6), fontWeight: FontWeight.bold)),
              )
            ],
          ),
        );
      } catch (e) {
        // Handle database errors
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Order Failed: $e"), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    const Color softPink = Color(0xFFFDE2E4);
    const Color primaryPurple = Color(0xFFB8A2D6);
    const Color bgGray = Color(0xFFF8F9FA);

    double totalPrice = 0;
    for (var item in widget.cart) {
      String cleanPrice = item['price']!.replaceAll('₱', '').replaceAll(',', '').trim();
      totalPrice += double.tryParse(cleanPrice) ?? 0;
    }

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: primaryPurple),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text("CHECKOUT", style: GoogleFonts.pressStart2p(fontSize: 14, color: primaryPurple)),
        centerTitle: true,
      ),
      body: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 800),
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(25),
              children: [
                Text("Customer Information", style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 15),
                _buildTextField(_nameController, "Full Name", Icons.person),
                const SizedBox(height: 12),
                _buildTextField(_courseController, "Course & Year", Icons.school),
                const SizedBox(height: 12),
                _buildTextField(_emailController, "Email Address", Icons.email, isEmail: true),

                const SizedBox(height: 10),
                SwitchListTile(
                  activeColor: primaryPurple,
                  title: Text("Send receipt to my email?", style: GoogleFonts.poppins(fontSize: 13)),
                  value: _sendReceipt,
                  onChanged: (val) => setState(() => _sendReceipt = val),
                ),

                const Divider(height: 40),
                Text("Order Summary", style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 15),

                if (widget.cart.isEmpty)
                  Center(child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Text("Your cart is empty!", style: GoogleFonts.poppins()),
                  ))
                else
                  ...widget.cart.asMap().entries.map((entry) {
                    return _buildOrderItem(
                      entry.value['name']!,
                      entry.value['price']!,
                      Icons.cookie_outlined, // Changed to cookie icon
                      softPink,
                      primaryPurple,
                      onDelete: () => setState(() => widget.cart.removeAt(entry.key)),
                    );
                  }),

                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(25),
                  decoration: BoxDecoration(
                    color: bgGray,
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text("Total Items:", style: GoogleFonts.poppins(color: Colors.black54)),
                          Text("${widget.cart.length}", style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text("Total Price:", style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.bold)),
                          Text("₱${totalPrice.toStringAsFixed(2)}",
                              style: GoogleFonts.poppins(fontSize: 22, fontWeight: FontWeight.bold, color: primaryPurple)),
                        ],
                      ),
                      const SizedBox(height: 25),
                      SizedBox(
                        width: double.infinity,
                        height: 55,
                        child: ElevatedButton(
                          onPressed: widget.cart.isEmpty ? null : _processOrder,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: primaryPurple,
                            elevation: 0,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                          ),
                          child: Text("PLACE ORDER", style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
                        ),
                      ),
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

  // --- UI HELPER METHODS ---

  Widget _buildTextField(TextEditingController controller, String label, IconData icon, {bool isEmail = false}) {
    return TextFormField(
      controller: controller,
      style: GoogleFonts.poppins(fontSize: 14),
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: const Color(0xFFB8A2D6)),
        filled: true,
        fillColor: const Color(0xFFFDE2E4).withOpacity(0.2),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
      ),
      validator: (val) {
        if (val == null || val.isEmpty) return "Required field";
        if (isEmail && !val.contains("@")) return "Invalid email";
        return null;
      },
    );
  }

  Widget _buildOrderItem(String title, String price, IconData icon, Color pink, Color purple, {required VoidCallback onDelete}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: pink.withOpacity(0.5)),
      ),
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(color: pink.withOpacity(0.3), borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, color: purple, size: 22),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 13)),
                Text(price, style: GoogleFonts.poppins(fontWeight: FontWeight.bold, color: purple, fontSize: 13)),
              ],
            ),
          ),
          IconButton(icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 20), onPressed: onDelete),
        ],
      ),
    );
  }
}
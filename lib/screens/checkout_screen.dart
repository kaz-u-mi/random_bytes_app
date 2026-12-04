 import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:random_bytes_app/models/models.dart';
import 'package:random_bytes_app/screens/simulated_payment_screen.dart';
import 'package:random_bytes_app/services/database_service.dart';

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
  String? _selectedPayment;
  bool _isSubmitting = false;

  static const Color softPink = Color(0xFFFDE2E4);
  static const Color primaryPurple = Color(0xFFB8A2D6);
  static const Color bgGray = Color(0xFFF8F9FA);

  @override
  void dispose() {
    _nameController.dispose();
    _courseController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  List<OrderItem> _buildOrderItems() {
    final Map<String, OrderItem> grouped = {};
    for (final item in widget.cart) {
      final name = item['name'] ?? 'Item';
      final sku = item['sku'] ?? '';
      final cleanPrice =
          (item['price'] ?? '0').replaceAll('₱', '').replaceAll(',', '').trim();
      final price = double.tryParse(cleanPrice) ?? 0;
      final key = '$name|$sku|$price';

      if (grouped.containsKey(key)) {
        final existing = grouped[key]!;
        grouped[key] = OrderItem(
          name: existing.name,
          quantity: existing.quantity + 1,
          unitPrice: existing.unitPrice,
          sku: existing.sku,
        );
      } else {
        grouped[key] = OrderItem(
          name: name,
          quantity: 1,
          unitPrice: price,
          sku: sku,
        );
      }
    }
    return grouped.values.toList();
  }

  double _cartTotal() {
    double total = 0;
    for (var item in widget.cart) {
      String cleanPrice =
          item['price']!.replaceAll('₱', '').replaceAll(',', '').trim();
      total += double.tryParse(cleanPrice) ?? 0;
    }
    return total;
  }

  Future<void> _processOrder() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedPayment == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a payment method.'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    final total = _cartTotal();
    final totalDisplay = '₱${total.toStringAsFixed(2)}';
    final orderItems = _buildOrderItems();
    final now = DateTime.now();
    final orderId = now.millisecondsSinceEpoch.toString().substring(8);

    String paymentStatus;
    if (_selectedPayment == PaymentMethod.cash) {
      paymentStatus = PaymentStatus.unpaid;
    } else {
      paymentStatus = PaymentStatus.awaitingConfirmation;
      final confirmed = await Navigator.push<bool>(
        context,
        MaterialPageRoute(
          builder: (_) => SimulatedPaymentScreen(
            paymentMethod: _selectedPayment!,
            orderId: orderId,
            totalDisplay: totalDisplay,
            onConfirmed: () {},
          ),
        ),
      );

      if (confirmed != true) {
        if (mounted) setState(() => _isSubmitting = false);
        return;
      }
      paymentStatus = PaymentStatus.paid;
    }

    final newOrder = AppOrder(
      id: orderId,
      items: orderItems.map((e) => '${e.name} x${e.quantity}').join(', '),
      itemsList: orderItems,
      total: totalDisplay,
      totalAmount: total,
      date: '${now.month}/${now.day}/${now.year}',
      customer: _nameController.text.trim(),
      course: _courseController.text.trim(),
      paymentMethod: _selectedPayment!,
      paymentStatus: paymentStatus,
      orderStatus: OrderStatus.orderPlaced,
      createdAt: now,
    );

    try {
      await DatabaseService.placeOrder(newOrder);

      for (var item in widget.cart) {
        String sku = item['sku'] ?? '';
        if (sku.isNotEmpty) {
          await DatabaseService.reduceStock(sku, 1);
        }
      }

      if (!mounted) return;

      final paymentNote = _selectedPayment == PaymentMethod.cash
          ? 'Pay with cash upon pickup. Payment status: Unpaid.'
          : 'Payment confirmed via $_selectedPayment. Payment status: Paid.';

      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text('SUCCESS!',
              style: GoogleFonts.pressStart2p(fontSize: 12)),
          content: Text(
            'Thank you, ${_nameController.text}!\n\n'
            'Order #$orderId placed.\n'
            'Status: ${OrderStatus.orderPlaced}\n'
            '$paymentNote',
            style: GoogleFonts.poppins(),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                Navigator.pop(context);
                widget.cart.clear();
              },
              child: const Text(
                'OK',
                style: TextStyle(
                  color: Color(0xFFB8A2D6),
                  fontWeight: FontWeight.bold,
                ),
              ),
            )
          ],
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Order Failed: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final totalPrice = _cartTotal();

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: primaryPurple),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text('CHECKOUT',
            style:
                GoogleFonts.pressStart2p(fontSize: 14, color: primaryPurple)),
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
                Text('Customer Information',
                    style: GoogleFonts.poppins(
                        fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 15),
                _buildTextField(_nameController, 'Full Name', Icons.person),
                const SizedBox(height: 12),
                _buildTextField(
                    _courseController, 'Course & Year', Icons.school),
                const SizedBox(height: 12),
                _buildTextField(
                    _emailController, 'Email Address', Icons.email,
                    isEmail: true),
                const SizedBox(height: 10),
                SwitchListTile(
                  activeThumbColor: primaryPurple,
                  title: Text('Send receipt to my email?',
                      style: GoogleFonts.poppins(fontSize: 13)),
                  value: _sendReceipt,
                  onChanged: (val) => setState(() => _sendReceipt = val),
                ),
                const Divider(height: 40),
                Text('Payment Method',
                    style: GoogleFonts.poppins(
                        fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Text(
                  'Choose how you want to pay. Digital payments are simulated.',
                  style: GoogleFonts.poppins(fontSize: 12, color: Colors.black45),
                ),
                const SizedBox(height: 12),
                _buildPaymentOption(
                  PaymentMethod.gcash,
                  Icons.account_balance_wallet_outlined,
                  'Pay via simulated GCash',
                ),
                _buildPaymentOption(
                  PaymentMethod.qrPh,
                  Icons.qr_code_2,
                  'Scan a demo QR Ph code',
                ),
                _buildPaymentOption(
                  PaymentMethod.cash,
                  Icons.payments_outlined,
                  'Pay upon pickup (starts Unpaid)',
                ),
                const Divider(height: 40),
                Text('Order Summary',
                    style: GoogleFonts.poppins(
                        fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 15),
                if (widget.cart.isEmpty)
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Text('Your cart is empty!',
                          style: GoogleFonts.poppins()),
                    ),
                  )
                else
                  ...widget.cart.asMap().entries.map((entry) {
                    return _buildOrderItem(
                      entry.value['name']!,
                      entry.value['price']!,
                      Icons.cookie_outlined,
                      softPink,
                      primaryPurple,
                      onDelete: () =>
                          setState(() => widget.cart.removeAt(entry.key)),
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
                          Text('Total Items:',
                              style:
                                  GoogleFonts.poppins(color: Colors.black54)),
                          Text('${widget.cart.length}',
                              style: GoogleFonts.poppins(
                                  fontWeight: FontWeight.bold)),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Total Price:',
                              style: GoogleFonts.poppins(
                                  fontSize: 18, fontWeight: FontWeight.bold)),
                          Text(
                            '₱${totalPrice.toStringAsFixed(2)}',
                            style: GoogleFonts.poppins(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: primaryPurple,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 25),
                      SizedBox(
                        width: double.infinity,
                        height: 55,
                        child: ElevatedButton(
                          onPressed: (widget.cart.isEmpty || _isSubmitting)
                              ? null
                              : _processOrder,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: primaryPurple,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                          ),
                          child: _isSubmitting
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : Text(
                                  'PLACE ORDER',
                                  style: GoogleFonts.poppins(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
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

  Widget _buildPaymentOption(String method, IconData icon, String subtitle) {
    final selected = _selectedPayment == method;
    return GestureDetector(
      onTap: () => setState(() => _selectedPayment = method),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected ? softPink.withValues(alpha: 0.55) : Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? primaryPurple : softPink.withValues(alpha: 0.7),
            width: selected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, color: primaryPurple),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(method,
                      style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
                  Text(subtitle,
                      style: GoogleFonts.poppins(
                          fontSize: 11, color: Colors.black45)),
                ],
              ),
            ),
            Icon(
              selected ? Icons.radio_button_checked : Icons.radio_button_off,
              color: primaryPurple,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField(
    TextEditingController controller,
    String label,
    IconData icon, {
    bool isEmail = false,
  }) {
    return TextFormField(
      controller: controller,
      style: GoogleFonts.poppins(fontSize: 14),
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: const Color(0xFFB8A2D6)),
        filled: true,
        fillColor: const Color(0xFFFDE2E4).withValues(alpha: 0.2),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide.none,
        ),
      ),
      validator: (val) {
        if (val == null || val.isEmpty) return 'Required field';
        if (isEmail && !val.contains('@')) return 'Invalid email';
        return null;
      },
    );
  }

  Widget _buildOrderItem(
    String title,
    String price,
    IconData icon,
    Color pink,
    Color purple, {
    required VoidCallback onDelete,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: pink.withValues(alpha: 0.5)),
      ),
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: pink.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: purple, size: 22),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: GoogleFonts.poppins(
                        fontWeight: FontWeight.bold, fontSize: 13)),
                Text(price,
                    style: GoogleFonts.poppins(
                        fontWeight: FontWeight.bold,
                        color: purple,
                        fontSize: 13)),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline,
                color: Colors.redAccent, size: 20),
            onPressed: onDelete,
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:random_bytes_app/automata/order_status_dfa.dart';
import 'package:random_bytes_app/automata/payment_status_dfa.dart';
import 'package:random_bytes_app/models/models.dart';
import 'package:random_bytes_app/screens/order_details_screen.dart';
import 'package:random_bytes_app/screens/order_status_widgets.dart';
import 'package:random_bytes_app/services/database_service.dart';

class AdminPage extends StatefulWidget {
  const AdminPage({super.key});

  @override
  State<AdminPage> createState() => _AdminPageState();
}

class _AdminPageState extends State<AdminPage> with TickerProviderStateMixin {
  late TabController _tabController;
  final Color primaryPurple = const Color(0xFFB8A2D6);

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _showProductDialog({Product? product}) {
    final nameCtrl = TextEditingController(text: product?.name ?? '');
    final skuCtrl = TextEditingController(text: product?.sku ?? '');
    final catCtrl = TextEditingController(text: product?.category ?? '');
    final basePriceCtrl =
        TextEditingController(text: product?.basePrice.toString() ?? '');
    final stockCtrl =
        TextEditingController(text: product?.stock.toString() ?? '');
    final descCtrl = TextEditingController(text: product?.description ?? '');
    final urlCtrl = TextEditingController(text: product?.imageUrl ?? '');

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(product == null ? 'NEW ITEM' : 'EDIT ITEM',
            style: GoogleFonts.pressStart2p(fontSize: 12, color: primaryPurple)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _formField('Product Name', nameCtrl),
              _formField('SKU (Unique ID)', skuCtrl),
              _formField('Category (e.g. Cookies)', catCtrl),
              _formField('Price (₱)', basePriceCtrl, isNumber: true),
              _formField('Stock', stockCtrl, isNumber: true),
              _formField('Description', descCtrl),
              _formField('Image URL', urlCtrl),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('CANCEL')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
                backgroundColor: primaryPurple,
                shape: const StadiumBorder()),
            onPressed: () async {
              final newProduct = Product(
                name: nameCtrl.text,
                sku: skuCtrl.text,
                category: catCtrl.text,
                basePrice: double.tryParse(basePriceCtrl.text) ?? 0.0,
                discountedPrice: double.tryParse(basePriceCtrl.text) ?? 0.0,
                stock: int.tryParse(stockCtrl.text) ?? 0,
                description: descCtrl.text,
                supplier: 'Random Bytes Internal',
                dateAdded: DateTime.now().toString().split(' ')[0],
                imageUrl: urlCtrl.text,
              );

              if (product == null) {
                await DatabaseService.addProduct(newProduct);
              } else {
                await DatabaseService.updateProduct(newProduct);
              }
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('SAVE', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Widget _formField(String label, TextEditingController ctrl,
      {bool isNumber = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: ctrl,
        keyboardType: isNumber ? TextInputType.number : TextInputType.text,
        style: GoogleFonts.poppins(fontSize: 14),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: GoogleFonts.poppins(fontSize: 12),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          filled: true,
          fillColor: Colors.grey[50],
        ),
      ),
    );
  }

  Future<void> _advanceStatus(AppOrder order, String next) async {
    final preview = OrderStatusDfa.validateOrderAdvance(
      currentState: order.orderStatus,
      nextState: next,
      paymentStatus: order.paymentStatus,
    );

    final error = await DatabaseService.updateOrderStatus(order.id, next);
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(error ?? preview.message),
        backgroundColor: error == null ? Colors.green : Colors.redAccent,
        duration: const Duration(seconds: 4),
      ),
    );
  }

  Future<void> _advancePayment(AppOrder order, String next) async {
    final preview = PaymentStatusDfa.validateTransition(
      currentState: order.paymentStatus,
      nextState: next,
    );
    final error = await DatabaseService.updatePaymentStatus(order.id, next);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(error ?? preview.message),
        backgroundColor: error == null ? Colors.green : Colors.redAccent,
        duration: const Duration(seconds: 4),
      ),
    );
  }

  Future<void> _demoInvalidOrder(AppOrder order) async {
    final message =
        await DatabaseService.attemptInvalidOrderTransition(order.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.redAccent,
        duration: const Duration(seconds: 5),
      ),
    );
  }

  Future<void> _demoInvalidPayment(AppOrder order) async {
    final message =
        await DatabaseService.attemptInvalidPaymentTransition(order.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.redAccent,
        duration: const Duration(seconds: 5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        title: Text('ADMIN PANEL',
            style: GoogleFonts.pressStart2p(fontSize: 12, color: Colors.white)),
        backgroundColor: primaryPurple,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.white),
            onPressed: () => Navigator.pushReplacementNamed(context, '/login'),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          indicatorWeight: 4,
          tabs: const [
            Tab(icon: Icon(Icons.shopping_bag), text: 'ORDERS'),
            Tab(icon: Icon(Icons.inventory), text: 'INVENTORY'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildOrdersTab(),
          _buildInventoryTab(),
        ],
      ),
      floatingActionButton: ListenableBuilder(
        listenable: _tabController,
        builder: (context, child) {
          return _tabController.index == 1
              ? FloatingActionButton.extended(
                  backgroundColor: primaryPurple,
                  onPressed: () => _showProductDialog(),
                  label: Text('ADD COOKIE',
                      style: GoogleFonts.pressStart2p(
                          fontSize: 8, color: Colors.white)),
                  icon: const Icon(Icons.add, color: Colors.white),
                )
              : const SizedBox.shrink();
        },
      ),
    );
  }

  Widget _buildOrdersTab() {
    return StreamBuilder<List<AppOrder>>(
      stream: DatabaseService.streamAllOrders(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final orders = snapshot.data ?? [];
        if (orders.isEmpty) {
          return const Center(child: Text('No orders yet. Keep baking!'));
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: orders.length,
          itemBuilder: (context, index) {
            final order = orders[index];
            final nextStates = OrderStatusDfa.allowedNext(order.orderStatus);
            final paymentNext =
                PaymentStatusDfa.allowedNext(order.paymentStatus);
            final invalidOrderTarget =
                OrderStatusDfa.demoInvalidTarget(order.orderStatus);
            final invalidPaymentTarget =
                PaymentStatusDfa.demoInvalidTarget(order.paymentStatus);

            return Card(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15)),
              margin: const EdgeInsets.only(bottom: 12),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            order.customer.isEmpty
                                ? 'Customer'
                                : order.customer,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                        Text(
                          order.total,
                          style: TextStyle(
                            color: primaryPurple,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text('Order #${order.id}',
                        style: GoogleFonts.poppins(
                            fontSize: 11, color: Colors.black45)),
                    const SizedBox(height: 6),
                    Text(order.items,
                        style: GoogleFonts.poppins(fontSize: 13)),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        StatusBadge(
                          label: order.orderStatus,
                          color: orderStatusColor(order.orderStatus),
                        ),
                        StatusBadge(
                          label: order.paymentStatus,
                          color: paymentStatusColor(order.paymentStatus),
                        ),
                        StatusBadge(
                          label: order.paymentMethod,
                          color: kPrimaryPurple,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (paymentNext.isNotEmpty) ...[
                      Text(
                        'Payment DFA',
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.black54,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: paymentNext.map((next) {
                          return ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.teal,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onPressed: () => _advancePayment(order, next),
                            child: Text(
                              next,
                              style: GoogleFonts.poppins(fontSize: 11),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 12),
                    ],
                    if (nextStates.isNotEmpty) ...[
                      Text(
                        'Order DFA transitions',
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.black54,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: nextStates.map((next) {
                          return ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: primaryPurple,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onPressed: () => _advanceStatus(order, next),
                            child: Text(
                              next,
                              style: GoogleFonts.poppins(fontSize: 11),
                            ),
                          );
                        }).toList(),
                      ),
                    ] else
                      Text(
                        'Terminal order state — no further DFA transitions.',
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          color: Colors.black45,
                        ),
                      ),
                    if (invalidOrderTarget != null ||
                        invalidPaymentTarget != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        'Automata demo (invalid)',
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.redAccent,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          if (invalidOrderTarget != null)
                            OutlinedButton(
                              onPressed: () => _demoInvalidOrder(order),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.redAccent,
                                side: const BorderSide(color: Colors.redAccent),
                              ),
                              child: Text(
                                'Try skip → $invalidOrderTarget',
                                style: GoogleFonts.poppins(fontSize: 11),
                              ),
                            ),
                          if (invalidPaymentTarget != null)
                            OutlinedButton(
                              onPressed: () => _demoInvalidPayment(order),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.redAccent,
                                side: const BorderSide(color: Colors.redAccent),
                              ),
                              child: Text(
                                'Bad payment → $invalidPaymentTarget',
                                style: GoogleFonts.poppins(fontSize: 11),
                              ),
                            ),
                        ],
                      ),
                    ],
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => OrderDetailsScreen(
                                orderId: order.id,
                                isAdminView: true,
                              ),
                            ),
                          );
                        },
                        child: Text(
                          'View details / timeline',
                          style: GoogleFonts.poppins(
                            color: primaryPurple,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildInventoryTab() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('products').snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final products = snapshot.data!.docs
            .map((doc) => Product.fromMap(doc.data() as Map<String, dynamic>))
            .toList();
        if (products.isEmpty) {
          return const Center(child: Text('Inventory is empty. Tap + to add!'));
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: products.length,
          itemBuilder: (context, index) {
            final product = products[index];
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                leading: const Icon(Icons.cookie,
                    color: Color(0xFFB8A2D6), size: 30),
                title: Text(product.name,
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle:
                    Text('SKU: ${product.sku} | Stock: ${product.stock}'),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.edit, color: Colors.blue),
                      onPressed: () => _showProductDialog(product: product),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete, color: Colors.red),
                      onPressed: () async {
                        await DatabaseService.deleteProduct(product.sku);
                      },
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

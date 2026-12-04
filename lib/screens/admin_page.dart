import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:random_bytes_app/automata/order_status_dfa.dart';
import 'package:random_bytes_app/automata/payment_status_dfa.dart';
import 'package:random_bytes_app/models/models.dart';
import 'package:random_bytes_app/screens/order_details_screen.dart';
import 'package:random_bytes_app/screens/order_status_widgets.dart';
import 'package:random_bytes_app/screens/reports_tab.dart';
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
    _tabController = TabController(length: 3, vsync: this);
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
        title: Text(
          product == null ? 'NEW COOKIE' : 'EDIT COOKIE',
          style: GoogleFonts.pressStart2p(fontSize: 12, color: primaryPurple),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _formField('Cookie Name', nameCtrl),
              _formField('SKU (Unique ID)', skuCtrl, enabled: product == null),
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
            child: const Text('CANCEL'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryPurple,
              shape: const StadiumBorder(),
            ),
            onPressed: () async {
              if (nameCtrl.text.trim().isEmpty || skuCtrl.text.trim().isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Name and SKU are required.')),
                );
                return;
              }
              final stock = int.tryParse(stockCtrl.text) ?? 0;
              final newProduct = Product(
                name: nameCtrl.text.trim(),
                sku: skuCtrl.text.trim(),
                category: catCtrl.text,
                basePrice: double.tryParse(basePriceCtrl.text) ?? 0.0,
                discountedPrice: double.tryParse(basePriceCtrl.text) ?? 0.0,
                stock: stock,
                description: descCtrl.text,
                supplier: 'Random Bytes Internal',
                dateAdded: DateTime.now().toString().split(' ')[0],
                imageUrl: urlCtrl.text,
                // New items start Available; edits keep the seller's choice.
                // An item with 0 stock is always Sold.
                isAvailable: stock > 0 && (product?.isAvailable ?? true),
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

  Widget _formField(
      String label,
      TextEditingController ctrl, {
        bool isNumber = false,
        bool enabled = true,
      }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: ctrl,
        enabled: enabled,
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
      backgroundColor: const Color(0xFFF9F7FC),
      appBar: AppBar(
        elevation: 0,
        title: Text(
          'ADMIN PANEL',
          style: GoogleFonts.pressStart2p(fontSize: 12, color: Colors.white),
        ),
        backgroundColor: primaryPurple,
        actions: [
          IconButton(
            tooltip: 'Log out',
            icon: const Icon(Icons.logout, color: Colors.white),
            onPressed: () async {
              await DatabaseService.logout();
              if (!context.mounted) return;
              Navigator.pushReplacementNamed(context, '/login');
            },
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          indicatorWeight: 4,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          labelStyle: GoogleFonts.poppins(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
          ),
          tabs: const [
            Tab(icon: Icon(Icons.shopping_bag), text: 'ORDERS'),
            Tab(icon: Icon(Icons.inventory_2), text: 'INVENTORY'),
            Tab(icon: Icon(Icons.bar_chart), text: 'REPORTS'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildOrdersTab(),
          _buildInventoryTab(),
          const ReportsTab(),
        ],
      ),
      floatingActionButton: ListenableBuilder(
        listenable: _tabController,
        builder: (context, child) {
          return _tabController.index == 1
              ? FloatingActionButton.extended(
            backgroundColor: primaryPurple,
            onPressed: () => _showProductDialog(),
            label: Text(
              'ADD COOKIE',
              style: GoogleFonts.pressStart2p(
                fontSize: 8,
                color: Colors.white,
              ),
            ),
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
          return Center(
            child: CircularProgressIndicator(color: primaryPurple),
          );
        }

        final orders = snapshot.data ?? [];
        if (orders.isEmpty) {
          return Center(
            child: Text(
              'No orders yet. Keep baking!',
              style: GoogleFonts.poppins(color: Colors.black54, fontSize: 14),
            ),
          );
        }

        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: ListView.builder(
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
                final customerName =
                order.customer.trim().isEmpty ? 'Customer' : order.customer;

                return Card(
                  elevation: 0,
                  color: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                    side: BorderSide(
                      color: primaryPurple.withValues(alpha: 0.25),
                    ),
                  ),
                  margin: const EdgeInsets.only(bottom: 14),
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    customerName,
                                    style: GoogleFonts.poppins(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.black87,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${order.queueLabel}  •  Order #${order.id}  •  ${order.date}',
                                    style: GoogleFonts.poppins(
                                      fontSize: 12,
                                      color: Colors.black45,
                                    ),
                                  ),
                                  if (order.course.isNotEmpty)
                                    Text(
                                      order.course,
                                      style: GoogleFonts.poppins(
                                        fontSize: 12,
                                        color: Colors.black45,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            Text(
                              order.total,
                              style: GoogleFonts.poppins(
                                fontSize: 16,
                                color: primaryPurple,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF9F7FC),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            order.items,
                            style: GoogleFonts.poppins(
                              fontSize: 13,
                              color: Colors.black87,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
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
                        if (order.referenceNumber.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Colors.orange.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: Colors.orange.withValues(alpha: 0.4),
                              ),
                            ),
                            child: SelectableText(
                              '${order.paymentMethod} Ref No.: ${order.referenceNumber}'
                                  '${order.paymentStatus == PaymentStatus.awaitingConfirmation ? '  — check your ${order.paymentMethod} app, then mark Paid' : ''}',
                              style: GoogleFonts.poppins(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                        if (paymentNext.isNotEmpty) ...[
                          const SizedBox(height: 14),
                          _sectionLabel(
                            order.paymentMethod == PaymentMethod.cash
                                ? 'Record Cash Payment'
                                : 'Verify E-wallet Payment',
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
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 10,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                onPressed: () => _advancePayment(order, next),
                                child: Text(
                                  next,
                                  style: GoogleFonts.poppins(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ],
                        const SizedBox(height: 14),
                        if (nextStates.isNotEmpty) ...[
                          _sectionLabel('Update Order Status'),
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
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 10,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                onPressed: () => _advanceStatus(order, next),
                                child: Text(
                                  next,
                                  style: GoogleFonts.poppins(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ] else
                          Text(
                            'Order is finalized — no further status changes.',
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              color: Colors.black45,
                            ),
                          ),
                        if (invalidOrderTarget != null ||
                            invalidPaymentTarget != null) ...[
                          const SizedBox(height: 14),
                          _sectionLabel(
                            'Test Invalid Actions',
                            color: Colors.redAccent,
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
                                    side: const BorderSide(
                                      color: Colors.redAccent,
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 9,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  child: Text(
                                    'Skip to $invalidOrderTarget',
                                    style: GoogleFonts.poppins(fontSize: 11),
                                  ),
                                ),
                              if (invalidPaymentTarget != null)
                                OutlinedButton(
                                  onPressed: () => _demoInvalidPayment(order),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: Colors.redAccent,
                                    side: const BorderSide(
                                      color: Colors.redAccent,
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 9,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  child: Text(
                                    'Invalid payment: $invalidPaymentTarget',
                                    style: GoogleFonts.poppins(fontSize: 11),
                                  ),
                                ),
                            ],
                          ),
                        ],
                        const SizedBox(height: 8),
                        const Divider(height: 16),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton.icon(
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
                            icon: Icon(
                              Icons.receipt_long_outlined,
                              size: 18,
                              color: primaryPurple,
                            ),
                            label: Text(
                              'View details & history',
                              style: GoogleFonts.poppins(
                                color: primaryPurple,
                                fontWeight: FontWeight.w600,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }

  Widget _sectionLabel(String text, {Color color = Colors.black54}) {
    return Text(
      text,
      style: GoogleFonts.poppins(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: color,
      ),
    );
  }

  Widget _buildInventoryTab() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('products').snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return Center(
            child: CircularProgressIndicator(color: primaryPurple),
          );
        }

        final products = snapshot.data!.docs
            .map((doc) => Product.fromMap(doc.data() as Map<String, dynamic>))
            .toList();
        if (products.isEmpty) {
          return Center(
            child: Text(
              'Inventory is empty. Tap + to add a cookie!',
              style: GoogleFonts.poppins(color: Colors.black54),
            ),
          );
        }

        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: products.length,
              itemBuilder: (context, index) {
                final product = products[index];
                return Card(
                  elevation: 0,
                  color: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                    side: BorderSide(
                      color: primaryPurple.withValues(alpha: 0.25),
                    ),
                  ),
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    leading: CircleAvatar(
                      backgroundColor: primaryPurple.withValues(alpha: 0.18),
                      child: Icon(Icons.cookie, color: primaryPurple),
                    ),
                    title: Text(
                      product.name,
                      style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      'SKU: ${product.sku} • Stock: ${product.stock} • '
                          '₱${product.price.toStringAsFixed(2)} • ${product.availabilityLabel}',
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: Colors.black54,
                      ),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          product.isAvailable ? 'Available' : 'Sold',
                          style: GoogleFonts.poppins(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: product.isAvailable
                                ? Colors.green
                                : Colors.redAccent,
                          ),
                        ),
                        Switch(
                          value: product.isAvailable,
                          activeThumbColor: Colors.green,
                          onChanged: (value) async {
                            if (value && product.stock <= 0) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                      'Add stock first (Edit) before marking Available.'),
                                ),
                              );
                              return;
                            }
                            await DatabaseService.setProductAvailability(
                                product.sku, value);
                          },
                        ),
                        IconButton(
                          tooltip: 'Edit cookie',
                          icon: const Icon(Icons.edit, color: Colors.blue),
                          onPressed: () => _showProductDialog(product: product),
                        ),
                        IconButton(
                          tooltip: 'Delete cookie',
                          icon: const Icon(Icons.delete, color: Colors.redAccent),
                          onPressed: () async {
                            final ok = await showDialog<bool>(
                              context: context,
                              builder: (ctx) => AlertDialog(
                                title: const Text('Delete item?'),
                                content: Text('Remove "${product.name}" from the menu?'),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(ctx, false),
                                    child: const Text('Cancel'),
                                  ),
                                  TextButton(
                                    onPressed: () => Navigator.pop(ctx, true),
                                    child: const Text('Delete',
                                        style: TextStyle(color: Colors.redAccent)),
                                  ),
                                ],
                              ),
                            );
                            if (ok == true) {
                              await DatabaseService.deleteProduct(product.sku);
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }
}
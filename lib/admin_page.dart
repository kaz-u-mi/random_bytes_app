import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'database_service.dart';
import 'models.dart';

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

  // dia product
  void _showProductDialog({Product? product}) {
    final nameCtrl = TextEditingController(text: product?.name ?? '');
    final skuCtrl = TextEditingController(text: product?.sku ?? '');
    final catCtrl = TextEditingController(text: product?.category ?? '');
    final basePriceCtrl = TextEditingController(text: product?.basePrice.toString() ?? '');
    final stockCtrl = TextEditingController(text: product?.stock.toString() ?? '');
    final descCtrl = TextEditingController(text: product?.description ?? '');
    final urlCtrl = TextEditingController(text: product?.imageUrl ?? '');

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(product == null ? "NEW ITEM" : "EDIT ITEM",
            style: GoogleFonts.pressStart2p(fontSize: 12, color: primaryPurple)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _formField("Product Name", nameCtrl),
              _formField("SKU (Unique ID)", skuCtrl),
              _formField("Category (e.g. Cookies)", catCtrl),
              _formField("Price (₱)", basePriceCtrl, isNumber: true),
              _formField("Stock", stockCtrl, isNumber: true),
              _formField("Description", descCtrl),
              _formField("Image URL", urlCtrl),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("CANCEL")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: primaryPurple, shape: StadiumBorder()),
            onPressed: () async {
              final newProduct = Product(
                name: nameCtrl.text,
                sku: skuCtrl.text,
                category: catCtrl.text,
                basePrice: double.tryParse(basePriceCtrl.text) ?? 0.0,
                discountedPrice: double.tryParse(basePriceCtrl.text) ?? 0.0,
                stock: int.tryParse(stockCtrl.text) ?? 0,
                description: descCtrl.text,
                supplier: "Random Bytes Internal",
                dateAdded: DateTime.now().toString().split(' ')[0],
                imageUrl: urlCtrl.text,
              );

              if (product == null) {
                await DatabaseService.addProduct(newProduct);
              } else {
                await DatabaseService.updateProduct(newProduct);
              }
              Navigator.pop(context);
            },
            child: const Text("SAVE", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Widget _formField(String label, TextEditingController ctrl, {bool isNumber = false}) {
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        title: Text("ADMIN PANEL", style: GoogleFonts.pressStart2p(fontSize: 12, color: Colors.white)),
        backgroundColor: primaryPurple,
        actions: [
          IconButton(
              icon: const Icon(Icons.logout, color: Colors.white),
              onPressed: () => Navigator.pushReplacementNamed(context, '/login')
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          indicatorWeight: 4,
          tabs: const [
            Tab(icon: Icon(Icons.shopping_bag), text: "ORDERS"),
            Tab(icon: Icon(Icons.inventory), text: "INVENTORY"),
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
            label: Text("ADD COOKIE", style: GoogleFonts.pressStart2p(fontSize: 8, color: Colors.white)),
            icon: const Icon(Icons.add, color: Colors.white),
          )
              : Container();
        },
      ),
    );
  }

  Widget _buildOrdersTab() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('orders').orderBy('date', descending: true).snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

        final docs = snapshot.data!.docs;
        if (docs.isEmpty) return const Center(child: Text("No orders yet. Keep baking!"));

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: docs.length,
          itemBuilder: (context, index) {
            var data = docs[index].data() as Map<String, dynamic>;
            return Card(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
              margin: const EdgeInsets.only(bottom: 12),
              child: ListTile(
                title: Text("${data['customerName']}", style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text("${data['items']}"),
                trailing: Text("₱${data['total']}", style: TextStyle(color: primaryPurple, fontWeight: FontWeight.bold)),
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
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

        final products = snapshot.data!.docs.map((doc) => Product.fromMap(doc.data() as Map<String, dynamic>)).toList();
        if (products.isEmpty) return const Center(child: Text("Inventory is empty. Tap + to add!"));

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: products.length,
          itemBuilder: (context, index) {
            final product = products[index];
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                leading: const Icon(Icons.cookie, color: Color(0xFFB8A2D6), size: 30),
                title: Text(product.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text("SKU: ${product.sku} | Stock: ${product.stock}"),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(icon: const Icon(Icons.edit, color: Colors.blue), onPressed: () => _showProductDialog(product: product)),
                    IconButton(icon: const Icon(Icons.delete, color: Colors.red), onPressed: () async {
                      await DatabaseService.deleteProduct(product.sku);
                    }),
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
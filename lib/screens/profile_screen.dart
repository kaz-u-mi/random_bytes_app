import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:random_bytes_app/models/models.dart';
import 'package:random_bytes_app/screens/my_orders_screen.dart';
import 'package:random_bytes_app/screens/order_details_screen.dart';
import 'package:random_bytes_app/screens/order_status_widgets.dart';
import 'package:random_bytes_app/services/database_service.dart';

class ProfileScreen extends StatefulWidget {
  final List<Map<String, String>> cart;
  final List<AppOrder> completedOrders;

  const ProfileScreen({
    super.key,
    required this.cart,
    this.completedOrders = const [],
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final Color softPink = const Color(0xFFFDE2E4);
  final Color primaryPurple = const Color(0xFFB8A2D6);

  void _showEditNameDialog(String currentName) {
    final nameController = TextEditingController(text: currentName);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('EDIT NAME',
            style: GoogleFonts.pressStart2p(fontSize: 10, color: primaryPurple)),
        content: TextField(
          controller: nameController,
          decoration: InputDecoration(
            hintText: 'Enter new name',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('CANCEL')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: primaryPurple),
            onPressed: () async {
              if (nameController.text.isNotEmpty) {
                await DatabaseService.updateProfile(nameController.text);
                if (mounted) Navigator.pop(context);
              }
            },
            child: const Text('SAVE', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 800),
            child: Column(
              children: [
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back_ios_new,
                            color: Color(0xFFB8A2D6), size: 22),
                        onPressed: () => Navigator.pop(context),
                      ),
                      const Spacer(),
                      Text(
                        'MY PROFILE',
                        style: GoogleFonts.pressStart2p(
                            fontSize: 14, color: primaryPurple),
                      ),
                      const Spacer(),
                      const SizedBox(width: 40),
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 30),
                    child: Column(
                      children: [
                        const SizedBox(height: 30),
                        _buildProfileHeader(),
                        const SizedBox(height: 40),
                        _buildOrderHistory(),
                        const SizedBox(height: 40),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProfileHeader() {
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(FirebaseAuth.instance.currentUser?.uid)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const CircularProgressIndicator();

        var userData = snapshot.data!.data() as Map<String, dynamic>?;
        String name = userData?['name'] ?? 'Sweet Tooth Guest';
        String email = userData?['email'] ?? 'guest@randombytes.com';

        return Column(
          children: [
            Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: 140,
                  height: 140,
                  decoration:
                      BoxDecoration(color: softPink, shape: BoxShape.circle),
                  child:
                      const Icon(Icons.person, size: 80, color: Colors.white),
                ),
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: GestureDetector(
                    onTap: () => _showEditNameDialog(name),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: const BoxDecoration(
                          color: Color(0xFFB8A2D6), shape: BoxShape.circle),
                      child: const Icon(Icons.edit,
                          color: Colors.white, size: 18),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Text(name,
                style: GoogleFonts.poppins(
                    fontSize: 22, fontWeight: FontWeight.bold)),
            Text(email,
                style: GoogleFonts.poppins(fontSize: 14, color: Colors.black38)),
          ],
        );
      },
    );
  }

  Widget _buildOrderHistory() {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.history, color: Color(0xFFB8A2D6)),
            const SizedBox(width: 10),
            Expanded(
              child: Text('Order History',
                  style: GoogleFonts.poppins(
                      fontSize: 18, fontWeight: FontWeight.bold)),
            ),
            TextButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const MyOrdersScreen()),
                );
              },
              child: Text(
                'See all',
                style: GoogleFonts.poppins(
                  color: primaryPurple,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 15),
        if (uid == null)
          Text('Please log in to see orders.', style: GoogleFonts.poppins())
        else
          StreamBuilder<List<AppOrder>>(
            stream: DatabaseService.streamUserOrders(uid),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child: CircularProgressIndicator(color: kPrimaryPurple),
                  ),
                );
              }

              final orders = snapshot.data ?? [];
              if (orders.isEmpty) {
                return Container(
                  padding: const EdgeInsets.all(40),
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.grey[50],
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    children: [
                      const Icon(Icons.shopping_bag_outlined,
                          size: 50, color: Colors.black12),
                      const SizedBox(height: 10),
                      Text('No orders placed yet.',
                          style: GoogleFonts.poppins(color: Colors.black26)),
                    ],
                  ),
                );
              }

              final preview = orders.take(5).toList();
              return ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: preview.length,
                itemBuilder: (context, index) {
                  final order = preview[index];
                  return Card(
                    elevation: 0,
                    margin: const EdgeInsets.only(bottom: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                      side: BorderSide(color: softPink.withAlpha(128)),
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.all(15),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                OrderDetailsScreen(orderId: order.id),
                          ),
                        );
                      },
                      title: Text(
                        order.items,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(
                            fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            Text(
                              'Order #${order.id} | ${order.date}',
                              style: GoogleFonts.poppins(fontSize: 11),
                            ),
                            StatusBadge(
                              label: order.orderStatus,
                              color: orderStatusColor(order.orderStatus),
                            ),
                            StatusBadge(
                              label: order.paymentStatus,
                              color: paymentStatusColor(order.paymentStatus),
                            ),
                          ],
                        ),
                      ),
                      trailing: Text(
                        order.total,
                        style: GoogleFonts.poppins(
                            fontWeight: FontWeight.bold, color: primaryPurple),
                      ),
                    ),
                  );
                },
              );
            },
          ),
      ],
    );
  }
}

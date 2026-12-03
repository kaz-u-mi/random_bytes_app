import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:random_bytes_app/models/models.dart';
import 'package:random_bytes_app/screens/order_details_screen.dart';
import 'package:random_bytes_app/screens/order_status_widgets.dart';
import 'package:random_bytes_app/services/database_service.dart';

class MyOrdersScreen extends StatelessWidget {
  const MyOrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: kPrimaryPurple),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'MY ORDERS',
          style: GoogleFonts.pressStart2p(fontSize: 13, color: kPrimaryPurple),
        ),
        centerTitle: true,
      ),
      body: uid == null
          ? Center(
              child: Text(
                'Please log in to view your orders.',
                style: GoogleFonts.poppins(),
              ),
            )
          : StreamBuilder<List<AppOrder>>(
              stream: DatabaseService.streamUserOrders(uid),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(color: kPrimaryPurple),
                  );
                }

                final orders = snapshot.data ?? [];
                if (orders.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.receipt_long_outlined,
                            size: 56, color: Colors.black26),
                        const SizedBox(height: 12),
                        Text(
                          'No orders yet.',
                          style: GoogleFonts.poppins(color: Colors.black45),
                        ),
                      ],
                    ),
                  );
                }

                return Center(
                  child: Container(
                    constraints: const BoxConstraints(maxWidth: 800),
                    child: ListView.builder(
                      padding: const EdgeInsets.all(20),
                      itemCount: orders.length,
                      itemBuilder: (context, index) {
                        final order = orders[index];
                        return _OrderCard(order: order);
                      },
                    ),
                  ),
                );
              },
            ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  final AppOrder order;

  const _OrderCard({required this.order});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 14),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: kSoftPink.withValues(alpha: 0.8)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => OrderDetailsScreen(orderId: order.id),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Order #${order.id}',
                      style: GoogleFonts.poppins(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                  ),
                  Text(
                    order.total,
                    style: GoogleFonts.poppins(
                      fontWeight: FontWeight.bold,
                      color: kPrimaryPurple,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                order.items,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.poppins(fontSize: 12, color: Colors.black54),
              ),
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
              const SizedBox(height: 8),
              Text(
                order.date,
                style: GoogleFonts.poppins(fontSize: 11, color: Colors.black38),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

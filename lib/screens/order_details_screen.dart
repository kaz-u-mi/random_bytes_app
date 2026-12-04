import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:random_bytes_app/models/models.dart';
import 'package:random_bytes_app/screens/order_status_widgets.dart';
import 'package:random_bytes_app/screens/order_ticket_screen.dart';
import 'package:random_bytes_app/services/database_service.dart';

class OrderDetailsScreen extends StatelessWidget {
  final String orderId;
  final bool isAdminView;

  const OrderDetailsScreen({
    super.key,
    required this.orderId,
    this.isAdminView = false,
  });

  @override
  Widget build(BuildContext context) {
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
          'ORDER DETAILS',
          style: GoogleFonts.pressStart2p(fontSize: 12, color: kPrimaryPurple),
        ),
        centerTitle: true,
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance
            .collection('orders')
            .doc(orderId)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: kPrimaryPurple),
            );
          }

          if (!snapshot.hasData || !snapshot.data!.exists) {
            return Center(
              child: Text('Order not found.', style: GoogleFonts.poppins()),
            );
          }

          final data = snapshot.data!.data() as Map<String, dynamic>;
          data['id'] = data['id'] ?? orderId;
          final order = AppOrder.fromMap(data);

          return Center(
            child: Container(
              constraints: const BoxConstraints(maxWidth: 800),
              child: ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Order #${order.id}',
                          style: GoogleFonts.poppins(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      Text(
                        order.total,
                        style: GoogleFonts.poppins(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: kPrimaryPurple,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Queue ${order.queueLabel}  •  Placed on ${order.date}',
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      color: Colors.black45,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      StatusBadge(
                        label: 'Order: ${order.orderStatus}',
                        color: orderStatusColor(order.orderStatus),
                      ),
                      StatusBadge(
                        label: 'Payment: ${order.paymentStatus}',
                        color: paymentStatusColor(order.paymentStatus),
                      ),
                      StatusBadge(
                        label: order.paymentMethod,
                        color: kPrimaryPurple,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton.icon(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => OrderTicketScreen(order: order),
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: kPrimaryPurple,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      icon: const Icon(Icons.confirmation_number_outlined),
                      label: Text(
                        'View Order Ticket & Receipt',
                        style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  OrderStatusTracker(currentStatus: order.orderStatus),
                  const SizedBox(height: 24),
                  Text(
                    'Items',
                    style: GoogleFonts.poppins(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (order.itemsList.isEmpty)
                    Text(order.items, style: GoogleFonts.poppins())
                  else
                    ...order.itemsList.map(
                          (item) => Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: kSoftPink.withValues(alpha: 0.35),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                item.name,
                                style: GoogleFonts.poppins(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            Text(
                              'x${item.quantity}',
                              style: GoogleFonts.poppins(color: Colors.black54),
                            ),
                            const SizedBox(width: 12),
                            Text(
                              '₱${item.lineTotal.toStringAsFixed(2)}',
                              style: GoogleFonts.poppins(
                                fontWeight: FontWeight.bold,
                                color: kPrimaryPurple,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: 16),
                  _detailRow('Customer', order.customer),
                  _detailRow('Course', order.course),
                  _detailRow('Payment Method', order.paymentMethod),
                  _detailRow('Reference No.', order.referenceNumber),
                  _detailRow('Payment Status', order.paymentStatus),
                  _detailRow('Order Status', order.orderStatus),
                  const SizedBox(height: 24),
                  TransitionTimeline(logs: order.transitionLog),
                  const SizedBox(height: 24),
                  if (!isAdminView &&
                      order.orderStatus == OrderStatus.orderPlaced)
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: OutlinedButton(
                        onPressed: () => _cancelOrder(context, order.id),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.redAccent,
                          side: const BorderSide(color: Colors.redAccent),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: Text(
                          'Cancel Order',
                          style: GoogleFonts.poppins(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    if (value.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(
              label,
              style: GoogleFonts.poppins(color: Colors.black45, fontSize: 13),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: GoogleFonts.poppins(
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _cancelOrder(BuildContext context, String id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'CANCEL ORDER?',
          style: GoogleFonts.pressStart2p(fontSize: 10),
        ),
        content: Text(
          'This will mark the order as Cancelled.',
          style: GoogleFonts.poppins(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep Order'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Cancel Order',
              style: TextStyle(color: Colors.redAccent),
            ),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    final error = await DatabaseService.cancelOrder(id);
    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(error ?? 'Order cancelled.'),
        backgroundColor: error == null ? Colors.green : Colors.redAccent,
      ),
    );
  }
}
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:random_bytes_app/models/models.dart';
import 'package:random_bytes_app/screens/order_status_widgets.dart';

/// Digital Order Ticket: queue number + itemized receipt.
/// The customer shows this to the seller to claim the order.
class OrderTicketScreen extends StatelessWidget {
  final AppOrder order;

  const OrderTicketScreen({super.key, required this.order});

  String _time(DateTime? d) {
    if (d == null) return '';
    final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
    final m = d.minute.toString().padLeft(2, '0');
    return '$h:$m ${d.hour < 12 ? 'AM' : 'PM'}';
  }

  @override
  Widget build(BuildContext context) {
    final isEWallet = PaymentMethod.isEWallet(order.paymentMethod);

    return Scaffold(
      backgroundColor: kSoftPink,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: kPrimaryPurple),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text('ORDER TICKET',
            style: GoogleFonts.pressStart2p(fontSize: 12, color: kPrimaryPurple)),
        centerTitle: true,
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(28),
                boxShadow: [
                  BoxShadow(
                      color: kPrimaryPurple.withValues(alpha: 0.25),
                      blurRadius: 20),
                ],
              ),
              child: Column(
                children: [
                  Text('RANDOM BYTES',
                      style: GoogleFonts.pressStart2p(
                          fontSize: 12, color: kPrimaryPurple)),
                  const SizedBox(height: 4),
                  Text('Digital Order Ticket',
                      style: GoogleFonts.poppins(
                          fontSize: 12, color: Colors.black45)),
                  const SizedBox(height: 20),
                  Text('QUEUE NUMBER',
                      style: GoogleFonts.poppins(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.black54,
                          letterSpacing: 2)),
                  const SizedBox(height: 6),
                  Text(order.queueLabel,
                      style: GoogleFonts.pressStart2p(
                          fontSize: 34, color: Colors.black87)),
                  const SizedBox(height: 10),
                  Text('Order #${order.id}',
                      style: GoogleFonts.poppins(
                          fontSize: 13, fontWeight: FontWeight.w600)),
                  Text('${order.date}  ${_time(order.createdAt)}',
                      style: GoogleFonts.poppins(
                          fontSize: 12, color: Colors.black45)),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: [
                      StatusBadge(
                          label: order.orderStatus,
                          color: orderStatusColor(order.orderStatus)),
                      StatusBadge(
                          label: order.paymentStatus,
                          color: paymentStatusColor(order.paymentStatus)),
                    ],
                  ),
                  _dashedDivider(),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text('RECEIPT',
                        style: GoogleFonts.poppins(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 2)),
                  ),
                  const SizedBox(height: 10),
                  ...order.itemsList.map((item) => Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                              '${item.quantity} × ${item.name}',
                              style: GoogleFonts.poppins(fontSize: 13)),
                        ),
                        Text('₱${item.lineTotal.toStringAsFixed(2)}',
                            style: GoogleFonts.poppins(
                                fontSize: 13,
                                fontWeight: FontWeight.w600)),
                      ],
                    ),
                  )),
                  const Divider(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: Text('TOTAL',
                            style: GoogleFonts.poppins(
                                fontSize: 16, fontWeight: FontWeight.bold)),
                      ),
                      Text('₱${order.totalAmount.toStringAsFixed(2)}',
                          style: GoogleFonts.poppins(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: kPrimaryPurple)),
                    ],
                  ),
                  _dashedDivider(),
                  _row('Customer', order.customer),
                  _row('Course & Year', order.course),
                  _row('Payment', order.paymentMethod),
                  if (isEWallet) _row('Reference No.', order.referenceNumber),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: kSoftPink.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      isEWallet
                          ? 'Show this ticket to the seller. Your reference number will be verified before your order is released.'
                          : 'Show this ticket to the seller and pay in cash upon pickup.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.poppins(fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _row(String label, String value) {
    if (value.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(label,
                style: GoogleFonts.poppins(fontSize: 12, color: Colors.black45)),
          ),
          Expanded(
            child: Text(value,
                style: GoogleFonts.poppins(
                    fontSize: 12, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }

  Widget _dashedDivider() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 18),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final count = (constraints.maxWidth / 10).floor();
          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(
              count,
                  (_) => Container(width: 5, height: 1.5, color: Colors.black26),
            ),
          );
        },
      ),
    );
  }
}
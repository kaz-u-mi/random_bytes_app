import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:random_bytes_app/models/models.dart';

const Color kSoftPink = Color(0xFFFDE2E4);
const Color kPrimaryPurple = Color(0xFFB8A2D6);

Color orderStatusColor(String status) {
  switch (status) {
    case OrderStatus.orderPlaced:
      return Colors.blueGrey;
    case OrderStatus.confirmed:
      return Colors.indigo;
    case OrderStatus.preparing:
      return Colors.orange;
    case OrderStatus.readyForPickup:
      return Colors.teal;
    case OrderStatus.completed:
      return Colors.green;
    case OrderStatus.cancelled:
      return Colors.redAccent;
    default:
      return kPrimaryPurple;
  }
}

Color paymentStatusColor(String status) {
  switch (status) {
    case PaymentStatus.paid:
      return Colors.green;
    case PaymentStatus.awaitingConfirmation:
      return Colors.orange;
    case PaymentStatus.unpaid:
    default:
      return Colors.redAccent;
  }
}

class StatusBadge extends StatelessWidget {
  final String label;
  final Color color;

  const StatusBadge({super.key, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Text(
        label,
        style: GoogleFonts.poppins(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}

class OrderStatusTracker extends StatelessWidget {
  final String currentStatus;

  const OrderStatusTracker({super.key, required this.currentStatus});

  @override
  Widget build(BuildContext context) {
    if (currentStatus == OrderStatus.cancelled) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.redAccent.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.redAccent.withValues(alpha: 0.4)),
        ),
        child: Row(
          children: [
            const Icon(Icons.cancel_outlined, color: Colors.redAccent),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Order Cancelled',
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.w600,
                  color: Colors.redAccent,
                ),
              ),
            ),
          ],
        ),
      );
    }

    const steps = OrderStatus.progressPath;
    final currentIndex = steps.indexOf(currentStatus);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Order Progress',
          style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 15),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: List.generate(steps.length, (index) {
            final isDone = currentIndex >= index && currentIndex != -1;
            final isCurrent = currentIndex == index;
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: isCurrent
                    ? kPrimaryPurple
                    : isDone
                    ? kPrimaryPurple.withValues(alpha: 0.16)
                    : Colors.grey.shade100,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                steps[index],
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  fontWeight: isCurrent || isDone
                      ? FontWeight.w600
                      : FontWeight.normal,
                  color: isCurrent
                      ? Colors.white
                      : isDone
                      ? kPrimaryPurple
                      : Colors.black45,
                ),
              ),
            );
          }),
        ),
      ],
    );
  }
}

class TransitionTimeline extends StatelessWidget {
  final List<StatusTransitionLog> logs;

  const TransitionTimeline({super.key, required this.logs});

  static String _machineLabel(String machine) {
    switch (machine) {
      case 'checkout':
        return 'Checkout';
      case 'payment':
        return 'Payment';
      default:
        return 'Order';
    }
  }

  @override
  Widget build(BuildContext context) {
    if (logs.isEmpty) {
      return Text(
        'No order history yet.',
        style: GoogleFonts.poppins(color: Colors.black45, fontSize: 13),
      );
    }

    final sorted = [...logs]..sort((a, b) => b.timestamp.compareTo(a.timestamp));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Order History',
          style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 15),
        ),
        const SizedBox(height: 8),
        Text(
          'Every DFA transition for this order (checkout, payment, order status).',
          style: GoogleFonts.poppins(fontSize: 11, color: Colors.black45),
        ),
        const SizedBox(height: 12),
        ...sorted.map((log) {
          final color = log.accepted ? Colors.green : Colors.redAccent;
          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: color.withValues(alpha: 0.3)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      log.accepted
                          ? Icons.check_circle_outline
                          : Icons.error_outline,
                      size: 16,
                      color: color,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        '${_machineLabel(log.machine)}: ${log.from} → ${log.to}',
                        style: GoogleFonts.poppins(
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                          color: color,
                        ),
                      ),
                    ),
                  ],
                ),
                if (log.message.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    log.message,
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      color: Colors.black87,
                    ),
                  ),
                ],
                if (log.timestamp.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    log.timestamp,
                    style: GoogleFonts.poppins(
                      fontSize: 10,
                      color: Colors.black45,
                    ),
                  ),
                ],
              ],
            ),
          );
        }),
      ],
    );
  }
}
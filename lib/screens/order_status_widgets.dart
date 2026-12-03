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

class TransitionTimeline extends StatelessWidget {
  final List<StatusTransitionLog> logs;

  const TransitionTimeline({super.key, required this.logs});

  @override
  Widget build(BuildContext context) {
    if (logs.isEmpty) {
      return Text(
        'No transition history yet.',
        style: GoogleFonts.poppins(color: Colors.black45, fontSize: 13),
      );
    }

    final sorted = [...logs]..sort((a, b) => b.timestamp.compareTo(a.timestamp));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Automata Transition Log',
          style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 15),
        ),
        const SizedBox(height: 8),
        Text(
          'Shows accepted and rejected δ(current, action) → next moves.',
          style: GoogleFonts.poppins(fontSize: 11, color: Colors.black45),
        ),
        const SizedBox(height: 12),
        ...sorted.map((log) {
          final color = log.accepted ? Colors.green : Colors.redAccent;
          return Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: color.withValues(alpha: 0.25)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    StatusBadge(
                      label: log.accepted ? 'ACCEPTED' : 'REJECTED',
                      color: color,
                    ),
                    const SizedBox(width: 8),
                    StatusBadge(
                      label: log.machine.toUpperCase(),
                      color: kPrimaryPurple,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  '${log.from}  →  ${log.to}',
                  style: GoogleFonts.poppins(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'action: ${log.action}',
                  style: GoogleFonts.poppins(fontSize: 11, color: Colors.black54),
                ),
                Text(
                  log.message,
                  style: GoogleFonts.poppins(fontSize: 11, color: Colors.black54),
                ),
                const SizedBox(height: 4),
                Text(
                  '${log.by} · ${log.timestamp}',
                  style: GoogleFonts.poppins(fontSize: 10, color: Colors.black38),
                ),
              ],
            ),
          );
        }),
      ],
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
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.redAccent.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            const Icon(Icons.cancel, color: Colors.redAccent),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Order Cancelled (terminal state)',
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

    final currentIndex = OrderStatus.progressPath.indexOf(currentStatus);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Order Progress',
          style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 15),
        ),
        const SizedBox(height: 14),
        ...List.generate(OrderStatus.progressPath.length, (index) {
          final step = OrderStatus.progressPath[index];
          final reached = currentIndex >= 0 && index <= currentIndex;
          final isCurrent = step == currentStatus;

          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(
                children: [
                  Container(
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: reached ? kPrimaryPurple : Colors.grey.shade300,
                      border: isCurrent
                          ? Border.all(color: kPrimaryPurple, width: 3)
                          : null,
                    ),
                  ),
                  if (index < OrderStatus.progressPath.length - 1)
                    Container(
                      width: 2,
                      height: 28,
                      color: reached ? kPrimaryPurple : Colors.grey.shade300,
                    ),
                ],
              ),
              const SizedBox(width: 12),
              Padding(
                padding: const EdgeInsets.only(bottom: 18),
                child: Text(
                  step,
                  style: GoogleFonts.poppins(
                    fontWeight: isCurrent ? FontWeight.bold : FontWeight.w500,
                    color: reached ? Colors.black87 : Colors.black38,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          );
        }),
      ],
    );
  }
}

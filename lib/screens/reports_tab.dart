import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:random_bytes_app/models/models.dart';
import 'package:random_bytes_app/screens/order_status_widgets.dart';
import 'package:random_bytes_app/services/database_service.dart';

/// Seller reports: daily summary, best-selling items, sales history.
/// Cancelled orders are not counted as sales.
class ReportsTab extends StatefulWidget {
  const ReportsTab({super.key});

  @override
  State<ReportsTab> createState() => _ReportsTabState();
}

class _ReportsTabState extends State<ReportsTab> {
  DateTime _day = _dateOnly(DateTime.now());

  static DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
  ];

  String _fmtDay(DateTime d) => '${_months[d.month - 1]} ${d.day}, ${d.year}';
  String _peso(double v) => '₱${v.toStringAsFixed(2)}';

  bool get _isToday => _day == _dateOnly(DateTime.now());

  Future<void> _pickDay() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _day,
      firstDate: DateTime(2024),
      lastDate: DateTime.now(),
    );
    if (picked != null) setState(() => _day = _dateOnly(picked));
  }

  /// Item name → (quantity sold, revenue), sorted best-selling first.
  List<MapEntry<String, _ItemStat>> _bestSellers(List<AppOrder> orders) {
    final stats = <String, _ItemStat>{};
    for (final o in orders) {
      for (final item in o.itemsList) {
        final s = stats.putIfAbsent(item.name, () => _ItemStat());
        s.quantity += item.quantity;
        s.revenue += item.lineTotal;
      }
    }
    final list = stats.entries.toList()
      ..sort((a, b) => b.value.quantity.compareTo(a.value.quantity));
    return list;
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<AppOrder>>(
      stream: DatabaseService.streamAllOrders(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(
              child: CircularProgressIndicator(color: kPrimaryPurple));
        }

        final sales = snapshot.data!
            .where((o) =>
        o.orderStatus != OrderStatus.cancelled && o.createdAt != null)
            .toList();

        final dayOrders = sales
            .where((o) => _dateOnly(o.createdAt!.toLocal()) == _day)
            .toList()
          ..sort((a, b) => a.queueNumber.compareTo(b.queueNumber));

        final dayTotal = dayOrders.fold(0.0, (s, o) => s + o.totalAmount);
        final dayCollected = dayOrders
            .where((o) => o.paymentStatus == PaymentStatus.paid)
            .fold(0.0, (s, o) => s + o.totalAmount);
        final dayItems = dayOrders.fold(
            0, (s, o) => s + o.itemsList.fold(0, (t, i) => t + i.quantity));

        final byMethod = <String, double>{};
        for (final o in dayOrders) {
          byMethod[o.paymentMethod] =
              (byMethod[o.paymentMethod] ?? 0) + o.totalAmount;
        }

        // Sales history grouped by day (newest first).
        final history = <DateTime, List<AppOrder>>{};
        for (final o in sales) {
          history.putIfAbsent(_dateOnly(o.createdAt!.toLocal()), () => []).add(o);
        }
        final historyDays = history.keys.toList()..sort((a, b) => b.compareTo(a));

        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _dayPicker(),
                const SizedBox(height: 12),
                _title(_isToday ? "Today's Summary" : 'Daily Summary'),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    _statTile('Total Sales', _peso(dayTotal), Icons.payments),
                    _statTile('Orders', '${dayOrders.length}',
                        Icons.receipt_long),
                    _statTile('Items Sold', '$dayItems', Icons.cookie),
                    _statTile('Collected (Paid)', _peso(dayCollected),
                        Icons.check_circle_outline),
                    _statTile('To Collect', _peso(dayTotal - dayCollected),
                        Icons.hourglass_bottom),
                  ],
                ),
                if (byMethod.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  _card(Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _subtitle('By payment method'),
                      ...byMethod.entries
                          .map((e) => _line(e.key, _peso(e.value))),
                    ],
                  )),
                ],
                const SizedBox(height: 20),
                _title('Best-Selling Items'),
                _card(_bestSellerList(
                    _bestSellers(dayOrders),
                    emptyText: 'No sales on ${_fmtDay(_day)}.',
                    header: _fmtDay(_day))),
                const SizedBox(height: 10),
                _card(_bestSellerList(_bestSellers(sales),
                    emptyText: 'No sales yet.', header: 'All time')),
                const SizedBox(height: 20),
                _title('Orders on ${_fmtDay(_day)}'),
                _card(dayOrders.isEmpty
                    ? Text('No orders.', style: GoogleFonts.poppins())
                    : Column(
                  children: dayOrders
                      .map((o) => _orderRow(o))
                      .toList(),
                )),
                const SizedBox(height: 20),
                _title('Sales History'),
                _card(historyDays.isEmpty
                    ? Text('No sales yet.', style: GoogleFonts.poppins())
                    : Column(
                  children: historyDays.map((d) {
                    final list = history[d]!;
                    final total =
                    list.fold(0.0, (s, o) => s + o.totalAmount);
                    final selected = d == _day;
                    return ListTile(
                      dense: true,
                      selected: selected,
                      selectedColor: kPrimaryPurple,
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.calendar_today, size: 18),
                      title: Text(_fmtDay(d),
                          style: GoogleFonts.poppins(
                              fontWeight: FontWeight.w600)),
                      subtitle: Text('${list.length} orders',
                          style: GoogleFonts.poppins(fontSize: 11)),
                      trailing: Text(_peso(total),
                          style: GoogleFonts.poppins(
                              fontWeight: FontWeight.bold)),
                      onTap: () => setState(() => _day = d),
                    );
                  }).toList(),
                )),
                const SizedBox(height: 30),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _dayPicker() {
    return Row(
      children: [
        IconButton(
          icon: const Icon(Icons.chevron_left),
          onPressed: () => setState(
                  () => _day = _day.subtract(const Duration(days: 1))),
        ),
        Expanded(
          child: TextButton.icon(
            onPressed: _pickDay,
            icon: const Icon(Icons.event, color: kPrimaryPurple),
            label: Text(
              _isToday ? 'Today • ${_fmtDay(_day)}' : _fmtDay(_day),
              style: GoogleFonts.poppins(
                  fontWeight: FontWeight.w600, color: Colors.black87),
            ),
          ),
        ),
        IconButton(
          icon: const Icon(Icons.chevron_right),
          onPressed: _isToday
              ? null
              : () =>
              setState(() => _day = _day.add(const Duration(days: 1))),
        ),
      ],
    );
  }

  Widget _bestSellerList(List<MapEntry<String, _ItemStat>> list,
      {required String emptyText, required String header}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _subtitle(header),
        if (list.isEmpty)
          Text(emptyText, style: GoogleFonts.poppins(fontSize: 13))
        else
          ...list.take(5).toList().asMap().entries.map((e) {
            final rank = e.key + 1;
            final item = e.value;
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 12,
                    backgroundColor: rank == 1
                        ? Colors.amber
                        : kPrimaryPurple.withValues(alpha: 0.2),
                    child: Text('$rank',
                        style: const TextStyle(
                            fontSize: 11, fontWeight: FontWeight.bold)),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                      child: Text(item.key,
                          style: GoogleFonts.poppins(fontSize: 13))),
                  Text('${item.value.quantity} sold  •  ${_peso(item.value.revenue)}',
                      style: GoogleFonts.poppins(
                          fontSize: 12, fontWeight: FontWeight.w600)),
                ],
              ),
            );
          }),
      ],
    );
  }

  Widget _orderRow(AppOrder o) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          SizedBox(
            width: 60,
            child: Text(o.queueLabel,
                style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
          ),
          Expanded(
            child: Text(
              '${o.customer.isEmpty ? 'Customer' : o.customer} — ${o.items}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.poppins(fontSize: 12),
            ),
          ),
          const SizedBox(width: 8),
          StatusBadge(
              label: o.paymentStatus,
              color: paymentStatusColor(o.paymentStatus)),
          const SizedBox(width: 8),
          Text(_peso(o.totalAmount),
              style: GoogleFonts.poppins(
                  fontSize: 12, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _title(String t) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(t,
        style:
        GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.bold)),
  );

  Widget _subtitle(String t) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(t,
        style: GoogleFonts.poppins(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: Colors.black45)),
  );

  Widget _line(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 2),
    child: Row(
      children: [
        Expanded(
            child: Text(label, style: GoogleFonts.poppins(fontSize: 13))),
        Text(value,
            style: GoogleFonts.poppins(
                fontSize: 13, fontWeight: FontWeight.w600)),
      ],
    ),
  );

  Widget _card(Widget child) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: kPrimaryPurple.withValues(alpha: 0.25)),
    ),
    child: child,
  );

  Widget _statTile(String label, String value, IconData icon) {
    return Container(
      width: 165,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: kPrimaryPurple.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: kPrimaryPurple, size: 20),
          const SizedBox(height: 8),
          Text(value,
              style: GoogleFonts.poppins(
                  fontSize: 18, fontWeight: FontWeight.bold)),
          Text(label,
              style: GoogleFonts.poppins(fontSize: 11, color: Colors.black54)),
        ],
      ),
    );
  }
}

class _ItemStat {
  int quantity = 0;
  double revenue = 0;
}
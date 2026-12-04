class Product {
  final String name;
  final String sku;
  final String category;
  final double basePrice;
  final double discountedPrice;
  int stock;
  final String description;
  final String supplier;
  final String dateAdded;
  final String imageUrl;

  /// Seller's manual switch: true = "Available", false = "Sold".
  final bool isAvailable;

  Product({
    required this.name,
    required this.sku,
    required this.category,
    required this.basePrice,
    required this.discountedPrice,
    required this.stock,
    required this.description,
    required this.supplier,
    required this.dateAdded,
    required this.imageUrl,
    this.isAvailable = true,
  });

  /// Can be ordered: the seller marked it Available AND there is stock left.
  bool get canOrder => isAvailable && stock > 0;

  /// Label shown to users: "Available" or "Sold".
  String get availabilityLabel => canOrder ? 'Available' : 'Sold';

  /// Price actually charged (discounted price if set, else base price).
  double get price => discountedPrice > 0 ? discountedPrice : basePrice;

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'sku': sku,
      'category': category,
      'basePrice': basePrice,
      'discountedPrice': discountedPrice,
      'stock': stock,
      'description': description,
      'supplier': supplier,
      'dateAdded': dateAdded,
      'imageUrl': imageUrl,
      'isAvailable': isAvailable,
    };
  }

  factory Product.fromMap(Map<String, dynamic> map) {
    return Product(
      name: (map['name'] ?? '').toString(),
      sku: (map['sku'] ?? '').toString(),
      category: (map['category'] ?? '').toString(),
      basePrice: ((map['basePrice'] ?? 0) as num).toDouble(),
      discountedPrice: ((map['discountedPrice'] ?? 0) as num).toDouble(),
      stock: ((map['stock'] ?? 0) as num).toInt(),
      description: (map['description'] ?? '').toString(),
      supplier: (map['supplier'] ?? '').toString(),
      dateAdded: (map['dateAdded'] ?? '').toString(),
      imageUrl: (map['imageUrl'] ?? '').toString(),
      isAvailable: map['isAvailable'] != false,
    );
  }
}

/// One line in the shopping cart.
class CartItem {
  final String sku;
  final String name;
  final double unitPrice;
  int quantity;

  CartItem({
    required this.sku,
    required this.name,
    required this.unitPrice,
    this.quantity = 1,
  });

  double get lineTotal => unitPrice * quantity;

  factory CartItem.fromProduct(Product p) =>
      CartItem(sku: p.sku, name: p.name, unitPrice: p.price);
}

/// The shared cart. Adding the same product twice increases its quantity.
class Cart {
  final List<CartItem> items = [];

  bool get isEmpty => items.isEmpty;
  bool get isNotEmpty => items.isNotEmpty;
  int get totalQuantity => items.fold(0, (sum, i) => sum + i.quantity);
  double get total => items.fold(0.0, (sum, i) => sum + i.lineTotal);

  int quantityOf(String sku) {
    for (final i in items) {
      if (i.sku == sku) return i.quantity;
    }
    return 0;
  }

  void add(Product p) {
    for (final i in items) {
      if (i.sku == p.sku) {
        i.quantity++;
        return;
      }
    }
    items.add(CartItem.fromProduct(p));
  }

  void decrease(String sku) {
    final index = items.indexWhere((i) => i.sku == sku);
    if (index == -1) return;
    if (items[index].quantity > 1) {
      items[index].quantity--;
    } else {
      items.removeAt(index);
    }
  }

  void remove(String sku) => items.removeWhere((i) => i.sku == sku);

  void clear() => items.clear();
}

/// Order status states for the DFA tracker.
class OrderStatus {
  static const String orderPlaced = 'Order Placed';
  static const String confirmed = 'Confirmed';
  static const String preparing = 'Preparing';
  static const String readyForPickup = 'Ready for Pickup';
  static const String completed = 'Completed';
  static const String cancelled = 'Cancelled';

  static const List<String> progressPath = [
    orderPlaced,
    confirmed,
    preparing,
    readyForPickup,
    completed,
  ];

  static const List<String> all = [
    orderPlaced,
    confirmed,
    preparing,
    readyForPickup,
    completed,
    cancelled,
  ];
}

class PaymentMethod {
  static const String cash = 'Cash';
  static const String gcash = 'GCash';
  static const String maya = 'Maya';

  /// Old value kept only so older orders still display correctly.
  static const String qrPh = 'QR Ph';

  static const List<String> all = [cash, gcash, maya];

  /// E-wallets need a manual reference number (verified by the seller).
  static bool isEWallet(String method) => method == gcash || method == maya;
}

class PaymentStatus {
  static const String unpaid = 'Unpaid';
  static const String awaitingConfirmation = 'Awaiting Confirmation';
  static const String paid = 'Paid';

  static const List<String> all = [unpaid, awaitingConfirmation, paid];
}

/// One entry in the order's Automata transition timeline.
class StatusTransitionLog {
  final String machine; // 'checkout' | 'order' | 'payment'
  final String from;
  final String to;
  final String action;
  final String by;
  final String timestamp;
  final bool accepted;
  final String message;

  StatusTransitionLog({
    required this.machine,
    required this.from,
    required this.to,
    required this.action,
    required this.by,
    required this.timestamp,
    required this.accepted,
    required this.message,
  });

  Map<String, dynamic> toMap() {
    return {
      'machine': machine,
      'from': from,
      'to': to,
      'action': action,
      'by': by,
      'timestamp': timestamp,
      'accepted': accepted,
      'message': message,
    };
  }

  factory StatusTransitionLog.fromMap(Map<String, dynamic> map) {
    return StatusTransitionLog(
      machine: (map['machine'] ?? 'order').toString(),
      from: (map['from'] ?? '').toString(),
      to: (map['to'] ?? '').toString(),
      action: (map['action'] ?? '').toString(),
      by: (map['by'] ?? '').toString(),
      timestamp: (map['timestamp'] ?? '').toString(),
      accepted: map['accepted'] == true,
      message: (map['message'] ?? '').toString(),
    );
  }
}

class OrderItem {
  final String name;
  final int quantity;
  final double unitPrice;
  final String sku;

  OrderItem({
    required this.name,
    required this.quantity,
    required this.unitPrice,
    this.sku = '',
  });

  double get lineTotal => unitPrice * quantity;

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'quantity': quantity,
      'unitPrice': unitPrice,
      'sku': sku,
    };
  }

  factory OrderItem.fromMap(Map<String, dynamic> map) {
    return OrderItem(
      name: (map['name'] ?? '').toString(),
      quantity: ((map['quantity'] ?? 1) as num).toInt(),
      unitPrice: ((map['unitPrice'] ?? 0) as num).toDouble(),
      sku: (map['sku'] ?? '').toString(),
    );
  }
}

class AppOrder {
  final String id;
  final String items;
  final String total;
  final String date;
  final String customer;
  final String course;
  final String userId;
  final List<OrderItem> itemsList;
  final String paymentMethod;
  String paymentStatus;
  String orderStatus;
  final DateTime? createdAt;
  final double totalAmount;
  final List<StatusTransitionLog> transitionLog;

  /// Manual e-wallet reference number (GCash / Maya). Empty for cash.
  final String referenceNumber;

  /// Daily queue number shown on the Digital Order Ticket (resets every day).
  final int queueNumber;

  /// Legacy alias for older call sites.
  String get status => orderStatus;
  set status(String value) => orderStatus = value;

  /// Queue number formatted for display, e.g. "Q-007".
  String get queueLabel =>
      queueNumber > 0 ? 'Q-${queueNumber.toString().padLeft(3, '0')}' : '—';

  AppOrder({
    required this.id,
    required this.items,
    required this.total,
    required this.date,
    required this.customer,
    required this.course,
    this.userId = '',
    this.itemsList = const [],
    this.paymentMethod = PaymentMethod.cash,
    this.paymentStatus = PaymentStatus.unpaid,
    this.orderStatus = OrderStatus.orderPlaced,
    this.createdAt,
    this.totalAmount = 0,
    this.transitionLog = const [],
    this.referenceNumber = '',
    this.queueNumber = 0,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'items': items,
      'orderItems': itemsList.map((e) => e.toMap()).toList(),
      'total': total,
      'totalAmount': totalAmount,
      'date': date,
      'customer': customer,
      'customerName': customer,
      'course': course,
      'paymentMethod': paymentMethod,
      'paymentStatus': paymentStatus,
      'referenceNumber': referenceNumber,
      'queueNumber': queueNumber,
      'orderStatus': orderStatus,
      'status': orderStatus,
      'createdAt':
      createdAt?.toIso8601String() ?? DateTime.now().toIso8601String(),
      'transitionLog': transitionLog.map((e) => e.toMap()).toList(),
    };
  }

  factory AppOrder.fromMap(Map<String, dynamic> map) {
    final rawItems = map['orderItems'];
    List<OrderItem> parsedItems = [];
    if (rawItems is List) {
      parsedItems = rawItems
          .whereType<Map>()
          .map((e) => OrderItem.fromMap(Map<String, dynamic>.from(e)))
          .toList();
    }

    final itemsString = (map['items'] ?? '').toString();
    if (parsedItems.isEmpty && itemsString.isNotEmpty) {
      parsedItems = [
        OrderItem(
          name: itemsString,
          quantity: 1,
          unitPrice: _parseMoney(map['total'] ?? map['totalAmount'] ?? 0),
        ),
      ];
    }

    final legacyStatus =
    (map['orderStatus'] ?? map['status'] ?? OrderStatus.orderPlaced)
        .toString();
    final normalizedStatus = _normalizeOrderStatus(legacyStatus);

    final customer = (map['customer'] ?? map['customerName'] ?? '').toString();
    final totalDisplay = map['total']?.toString() ?? '';
    final amount = map['totalAmount'] is num
        ? (map['totalAmount'] as num).toDouble()
        : _parseMoney(totalDisplay);

    DateTime? createdAt;
    final rawCreated = map['createdAt'];
    if (rawCreated is DateTime) {
      createdAt = rawCreated;
    } else if (rawCreated != null) {
      createdAt = DateTime.tryParse(rawCreated.toString());
    }

    final rawLog = map['transitionLog'];
    List<StatusTransitionLog> logs = [];
    if (rawLog is List) {
      logs = rawLog
          .whereType<Map>()
          .map((e) => StatusTransitionLog.fromMap(Map<String, dynamic>.from(e)))
          .toList();
    }

    return AppOrder(
      id: (map['id'] ?? '').toString(),
      items: itemsString.isNotEmpty
          ? itemsString
          : parsedItems.map((e) => '${e.name} x${e.quantity}').join(', '),
      total: totalDisplay.isNotEmpty
          ? (totalDisplay.startsWith('₱') ? totalDisplay : '₱$totalDisplay')
          : '₱${amount.toStringAsFixed(2)}',
      date: (map['date'] ?? '').toString(),
      customer: customer,
      course: (map['course'] ?? '').toString(),
      userId: (map['userId'] ?? '').toString(),
      itemsList: parsedItems,
      paymentMethod: (map['paymentMethod'] ?? PaymentMethod.cash).toString(),
      paymentStatus: (map['paymentStatus'] ?? PaymentStatus.unpaid).toString(),
      orderStatus: normalizedStatus,
      createdAt: createdAt,
      totalAmount: amount,
      transitionLog: logs,
      referenceNumber: (map['referenceNumber'] ?? '').toString(),
      queueNumber: map['queueNumber'] is num
          ? (map['queueNumber'] as num).toInt()
          : 0,
    );
  }

  static String _normalizeOrderStatus(String raw) {
    switch (raw) {
      case 'Pending':
      case 'pending':
        return OrderStatus.orderPlaced;
      default:
        if (OrderStatus.all.contains(raw)) return raw;
        return OrderStatus.orderPlaced;
    }
  }

  static double _parseMoney(dynamic value) {
    if (value is num) return value.toDouble();
    final cleaned =
    value.toString().replaceAll('₱', '').replaceAll(',', '').trim();
    return double.tryParse(cleaned) ?? 0;
  }
}
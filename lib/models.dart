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
  });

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
    };
  }

  factory Product.fromMap(Map<String, dynamic> map) {
    return Product(
      name: map['name'] ?? '',
      sku: map['sku'] ?? '',
      category: map['category'] ?? '',
      basePrice: (map['basePrice'] ?? 0.0).toDouble(),
      discountedPrice: (map['discountedPrice'] ?? 0.0).toDouble(),
      stock: map['stock'] ?? 0,
      description: map['description'] ?? '',
      supplier: map['supplier'] ?? '',
      dateAdded: map['dateAdded'] ?? '',
      imageUrl: map['imageUrl'] ?? '',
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
  String status;

  AppOrder({
    required this.id,
    required this.items,
    required this.total,
    required this.date,
    required this.customer,
    required this.course,
    this.status = 'Pending',
  });
}
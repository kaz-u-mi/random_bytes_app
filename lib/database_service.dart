import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'models.dart';

class DatabaseService {
  static final FirebaseFirestore _db = FirebaseFirestore.instance;
  static final FirebaseAuth _auth = FirebaseAuth.instance;

  static List<Product> products = [];
  static List<AppOrder> orders = [];

  // --- AUTH ---

  static Future<String?> login(String email, String password) async {
    try {
      await _auth.signInWithEmailAndPassword(
          email: email.trim(),
          password: password.trim()
      );
      return null;
    } catch (e) {
      print("DEBUG: Login Error: $e");
      return e.toString();
    }
  }

  static Future<String?> register(String name, String email, String password) async {
    try {
      UserCredential result = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password.trim(),
      );

      await _db.collection('users').doc(result.user!.uid).set({
        'name': name,
        'email': email.trim(),
        'role': 'consumer',
      });

      return null;
    } catch (e) {
      print("DEBUG: Register Error: $e");
      return e.toString();
    }
  }

  static Future<String?> resetPassword(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  static Future<void> logout() async {
    await _auth.signOut();
  }

  // --- PRODUCTS (INVENTORY) ---

  static Future<void> fetchProducts() async {
    try {
      final snapshot = await _db.collection('products').get();
      products = snapshot.docs.map((doc) => Product.fromMap(doc.data())).toList();
    } catch (e) {
      print("Error fetching products: $e");
    }
  }

  static Future<void> addProduct(Product product) async {
    try {
      await _db.collection('products').doc(product.sku).set(product.toMap());
    } catch (e) {
      print("Error adding product: $e");
    }
  }

  static Future<void> reduceStock(String sku, int quantityOrdered) async {
    try {
      final docRef = _db.collection('products').doc(sku);

      await _db.runTransaction((transaction) async {
        final snapshot = await transaction.get(docRef);

        if (snapshot.exists) {
          int currentStock = snapshot.data()?['stock'] ?? 0;
          int newStock = currentStock - quantityOrdered;

          if (newStock >= 0) {
            transaction.update(docRef, {'stock': newStock});
          } else {
            throw Exception("Out of stock!");
          }
        }
      });
    } catch (e) {
      print("Error updating stock: $e");
    }
  }

  static Future<void> updateProduct(Product product) async {
    try {
      await _db.collection('products').doc(product.sku).update(product.toMap());
    } catch (e) {
      print("Error updating product: $e");
    }
  }

  static Future<void> deleteProduct(String sku) async {
    try {
      await _db.collection('products').doc(sku).delete();
    } catch (e) {
      print("Error deleting product: $e");
    }
  }

  // --- ORDERS ---

  // Para sa Admin Page: Kinukuha lahat ng orders
  static Future<void> fetchOrders() async {
    try {
      final snapshot = await _db.collection('orders').get();
      orders = snapshot.docs.map((doc) {
        final data = doc.data();
        return AppOrder(
          id: data['id'] ?? '',
          items: data['items'] ?? '',
          total: data['total'] ?? '',
          date: data['date'] ?? '',
          customer: data['customer'] ?? '',
          course: data['course'] ?? '',
          status: data['status'] ?? 'Pending',
        );
      }).toList();
    } catch (e) {
      print("Error fetching orders: $e");
    }
  }

  // Para sa Checkout: Sine-save ang order sa Firestore
  static Future<void> placeOrder(AppOrder order) async {
    try {
      String? uid = _auth.currentUser?.uid;

      await _db.collection('orders').doc(order.id).set({
        'id': order.id,
        'userId': uid, // Ito ang kailangan ng Profile screen
        'items': order.items,
        'total': order.total,
        'date': order.date,
        'customer': order.customer,
        'course': order.course,
        'status': order.status,
      });
      print("Order successfully placed in Firestore!");
    } catch (e) {
      print("Error placing order: $e");
      throw e;
    }
  }

  // --- PROFILE ---

  static Future<void> updateProfile(String name) async {
    try {
      String uid = _auth.currentUser!.uid;
      await _db.collection('users').doc(uid).update({
        'name': name,
      });
      print("Profile Updated!");
    } catch (e) {
      print("Error updating profile: $e");
    }
  }
}









// i wanna sleeepppppp -z
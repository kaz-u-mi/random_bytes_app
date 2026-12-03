import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:random_bytes_app/automata/order_status_dfa.dart';
import 'package:random_bytes_app/automata/payment_status_dfa.dart';
import 'package:random_bytes_app/models/models.dart';

class DatabaseService {
  static final FirebaseFirestore _db = FirebaseFirestore.instance;
  static final FirebaseAuth _auth = FirebaseAuth.instance;

  static List<Product> products = [];
  static List<AppOrder> orders = [];

  static String _mapAuthError(FirebaseAuthException e) {
    switch (e.code) {
      case 'email-already-in-use':
        return 'The email address is already in use by another account.';
      case 'invalid-email':
        return 'The email address is not valid.';
      case 'weak-password':
        return 'Password is too weak (use at least 6 characters).';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Invalid email or password.';
      default:
        return e.message ?? e.code;
    }
  }

  // --- AUTH ---

  static Future<String?> login(String email, String password) async {
    try {
      await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password.trim(),
      );
      return null;
    } on FirebaseAuthException catch (e) {
      print("DEBUG: Login Auth Error: ${e.code} - ${e.message}");
      return _mapAuthError(e);
    } on FirebaseException catch (e) {
      print("DEBUG: Login Firestore Error: ${e.code} - ${e.message}");
      return e.message ?? e.code;
    } catch (e) {
      print("DEBUG: Login Error: $e");
      return e.toString();
    }
  }

  static Future<String?> register({
    required String name,
    required String email,
    required String address,
    required String password,
  }) async {
    User? createdUser;
    try {
      final UserCredential credential =
      await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      createdUser = credential.user;

      if (createdUser == null) {
        return 'Failed to initialize user account.';
      }

      await createdUser.updateDisplayName(name.trim());

      await _db.collection('users').doc(createdUser.uid).set({
        'uid': createdUser.uid,
        'name': name.trim(),
        'email': email.trim(),
        'address': address.trim(),
        'role': 'consumer',
        'createdAt': FieldValue.serverTimestamp(),
      });

      return null;
    } on FirebaseAuthException catch (e) {
      print("DEBUG: Register Auth Error: ${e.code} - ${e.message}");
      return _mapAuthError(e);
    } on FirebaseException catch (e) {
      print("DEBUG: Register Firestore Error: ${e.code} - ${e.message}");
      // Roll back the Auth user if saving the profile document fails
      if (createdUser != null) {
        try {
          await createdUser.delete();
        } catch (deleteError) {
          print("DEBUG: Failed to rollback Auth user: $deleteError");
        }
      }
      return e.message ?? e.code;
    } catch (e) {
      print("DEBUG: Register Error: $e");
      if (createdUser != null) {
        try {
          await createdUser.delete();
        } catch (_) {}
      }
      return e.toString();
    }
  }

  static Future<String?> resetPassword(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
      return null;
    } on FirebaseAuthException catch (e) {
      return _mapAuthError(e);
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
      products =
          snapshot.docs.map((doc) => Product.fromMap(doc.data())).toList();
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

  static AppOrder _orderFromDoc(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    final map = Map<String, dynamic>.from(data);
    map['id'] = map['id'] ?? doc.id;
    return AppOrder.fromMap(map);
  }

  static Future<void> fetchOrders() async {
    try {
      final snapshot = await _db.collection('orders').get();
      orders = snapshot.docs.map(_orderFromDoc).toList();
    } catch (e) {
      print("Error fetching orders: $e");
    }
  }

  static Stream<List<AppOrder>> streamAllOrders() {
    return _db.collection('orders').snapshots().map((snapshot) {
      final list = snapshot.docs.map(_orderFromDoc).toList();
      list.sort((a, b) {
        final aDate = a.createdAt ?? DateTime(1970);
        final bDate = b.createdAt ?? DateTime(1970);
        return bDate.compareTo(aDate);
      });
      return list;
    });
  }

  static Stream<List<AppOrder>> streamUserOrders(String uid) {
    return _db
        .collection('orders')
        .where('userId', isEqualTo: uid)
        .snapshots()
        .map((snapshot) {
      final list = snapshot.docs.map(_orderFromDoc).toList();
      list.sort((a, b) {
        final aDate = a.createdAt ?? DateTime(1970);
        final bDate = b.createdAt ?? DateTime(1970);
        return bDate.compareTo(aDate);
      });
      return list;
    });
  }

  static Future<List<AppOrder>> fetchUserOrders(String uid) async {
    try {
      final snapshot =
      await _db.collection('orders').where('userId', isEqualTo: uid).get();
      final list = snapshot.docs.map(_orderFromDoc).toList();
      list.sort((a, b) {
        final aDate = a.createdAt ?? DateTime(1970);
        final bDate = b.createdAt ?? DateTime(1970);
        return bDate.compareTo(aDate);
      });
      return list;
    } catch (e) {
      print("Error fetching user orders: $e");
      return [];
    }
  }

  static Future<AppOrder?> getOrder(String orderId) async {
    try {
      final doc = await _db.collection('orders').doc(orderId).get();
      if (!doc.exists) return null;
      return _orderFromDoc(doc);
    } catch (e) {
      print("Error getting order: $e");
      return null;
    }
  }

  static String _actorLabel() {
    final user = _auth.currentUser;
    if (user == null) return 'system';
    return user.email ?? user.uid;
  }

  static StatusTransitionLog _buildLog({
    required String machine,
    required TransitionResult result,
    required String by,
  }) {
    return StatusTransitionLog(
      machine: machine,
      from: result.currentState,
      to: result.nextState,
      action: result.inputAction,
      by: by,
      timestamp: DateTime.now().toIso8601String(),
      accepted: result.isValid,
      message: result.message,
    );
  }

  static Future<void> _appendTransitionLog(
      DocumentReference docRef,
      StatusTransitionLog log,
      ) async {
    await docRef.update({
      'transitionLog': FieldValue.arrayUnion([log.toMap()]),
    });
  }

  static Future<void> placeOrder(AppOrder order) async {
    try {
      String? uid = _auth.currentUser?.uid;
      final actor = _actorLabel();
      final now = DateTime.now().toIso8601String();

      final seedLogs = <StatusTransitionLog>[
        StatusTransitionLog(
          machine: 'order',
          from: '-',
          to: OrderStatus.orderPlaced,
          action: 'place_order',
          by: actor,
          timestamp: now,
          accepted: true,
          message: 'Order created in state ${OrderStatus.orderPlaced}.',
        ),
        StatusTransitionLog(
          machine: 'payment',
          from: '-',
          to: order.paymentStatus,
          action: 'set_initial_payment',
          by: actor,
          timestamp: now,
          accepted: true,
          message:
          'Initial payment status set to ${order.paymentStatus} via ${order.paymentMethod}.',
        ),
      ];

      final payload = order.toMap();
      payload['userId'] = uid ?? order.userId;
      payload['transitionLog'] = seedLogs.map((e) => e.toMap()).toList();

      await _db.collection('orders').doc(order.id).set(payload);
      print("Order successfully placed in Firestore!");
    } catch (e) {
      print("Error placing order: $e");
      rethrow;
    }
  }

  /// DFA-enforced order status update. Returns null on success, error message on failure.
  static Future<String?> updateOrderStatus(
      String orderId,
      String nextStatus, {
        String? action,
        bool logRejected = true,
      }) async {
    try {
      final docRef = _db.collection('orders').doc(orderId);
      final snapshot = await docRef.get();
      if (!snapshot.exists) return 'Order not found.';

      final order = _orderFromDoc(snapshot);
      final result = OrderStatusDfa.validateOrderAdvance(
        currentState: order.orderStatus,
        nextState: nextStatus,
        paymentStatus: order.paymentStatus,
        action: action,
      );

      final log = _buildLog(machine: 'order', result: result, by: _actorLabel());

      if (!result.isValid) {
        if (logRejected) {
          await _appendTransitionLog(docRef, log);
        }
        return result.message;
      }

      await docRef.update({
        'orderStatus': nextStatus,
        'status': nextStatus,
        'transitionLog': FieldValue.arrayUnion([log.toMap()]),
      });
      return null;
    } catch (e) {
      print("Error updating order status: $e");
      return e.toString();
    }
  }

  /// Payment DFA-enforced update. Returns null on success, error message on failure.
  static Future<String?> updatePaymentStatus(
      String orderId,
      String nextPaymentStatus, {
        String? action,
        bool logRejected = true,
      }) async {
    try {
      final docRef = _db.collection('orders').doc(orderId);
      final snapshot = await docRef.get();
      if (!snapshot.exists) return 'Order not found.';

      final order = _orderFromDoc(snapshot);
      final result = PaymentStatusDfa.validateTransition(
        currentState: order.paymentStatus,
        nextState: nextPaymentStatus,
        action: action,
      );

      final log =
      _buildLog(machine: 'payment', result: result, by: _actorLabel());

      if (!result.isValid) {
        if (logRejected) {
          await _appendTransitionLog(docRef, log);
        }
        return result.message;
      }

      await docRef.update({
        'paymentStatus': nextPaymentStatus,
        'transitionLog': FieldValue.arrayUnion([log.toMap()]),
      });
      return null;
    } catch (e) {
      print("Error updating payment status: $e");
      return e.toString();
    }
  }

  /// Tries an illegal order transition on purpose for Automata demos.
  static Future<String> attemptInvalidOrderTransition(String orderId) async {
    final order = await getOrder(orderId);
    if (order == null) return 'Order not found.';

    final target = OrderStatusDfa.demoInvalidTarget(order.orderStatus);
    if (target == null) {
      return 'No invalid order target available from "${order.orderStatus}".';
    }

    final error = await updateOrderStatus(
      orderId,
      target,
      action: 'demo_invalid_skip_to_$target',
      logRejected: true,
    );
    return error ?? 'Unexpected: invalid demo transition was accepted.';
  }

  /// Tries an illegal payment transition on purpose for Automata demos.
  static Future<String> attemptInvalidPaymentTransition(String orderId) async {
    final order = await getOrder(orderId);
    if (order == null) return 'Order not found.';

    final target = PaymentStatusDfa.demoInvalidTarget(order.paymentStatus);
    if (target == null) {
      return 'No invalid payment target available from "${order.paymentStatus}".';
    }

    final error = await updatePaymentStatus(
      orderId,
      target,
      action: 'demo_invalid_payment_to_$target',
      logRejected: true,
    );
    return error ?? 'Unexpected: invalid payment demo transition was accepted.';
  }

  /// Customer/admin cancel — only if DFA allows Cancelled from current state.
  static Future<String?> cancelOrder(String orderId) async {
    return updateOrderStatus(
      orderId,
      OrderStatus.cancelled,
      action: 'cancel_order',
    );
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
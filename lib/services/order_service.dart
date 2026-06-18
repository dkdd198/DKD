import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import '../features/order/models/order_model.dart';
import '../core/constants/app_constants.dart';

/// A server-computed fare quote (from the /api/quote backend endpoint).
class FareQuote {
  final double fare;
  final double distanceKm;

  const FareQuote({required this.fare, required this.distanceKm});
}

class OrderService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseDatabase _rtdb = FirebaseDatabase.instance;
  final Dio _dio = Dio(BaseOptions(
    baseUrl: AppConstants.backendBaseUrl,
    connectTimeout: const Duration(seconds: 15),
    receiveTimeout: const Duration(seconds: 15),
  ));

  /// Attaches the signed-in user's Firebase ID token; the backend verifies it
  /// and uses the uid as the customer.
  Future<Options> _authedOptions() async {
    final token = await FirebaseAuth.instance.currentUser?.getIdToken();
    if (token == null) {
      throw Exception('You must be signed in.');
    }
    return Options(headers: {'Authorization': 'Bearer $token'});
  }

  /// Surfaces the backend's error message (it returns { error: { message } }).
  Never _rethrow(DioException e) {
    final data = e.response?.data;
    if (data is Map && data['error'] is Map && data['error']['message'] != null) {
      throw Exception(data['error']['message'] as String);
    }
    throw Exception('Network error — please try again.');
  }

  /// Creates an order via the backend. The fare is computed server-side from the
  /// coordinates — Firestore rules deny direct client writes to orders.
  Future<OrderModel> createOrder({
    required OrderLocation pickup,
    required OrderLocation dropoff,
    required String packageSize,
    required String deliveryType,
    String? packageDescription,
    String? notes,
  }) async {
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        '/api/orders',
        data: {
          'pickup': pickup.toMap(),
          'dropoff': dropoff.toMap(),
          'packageSize': packageSize,
          'deliveryType': deliveryType,
          if (packageDescription != null) 'packageDescription': packageDescription,
          if (notes != null) 'notes': notes,
        },
        options: await _authedOptions(),
      );
      final orderId = res.data!['orderId'] as String;
      final doc = await _firestore
          .collection(AppConstants.ordersCollection)
          .doc(orderId)
          .get();
      return OrderModel.fromFirestore(doc);
    } on DioException catch (e) {
      _rethrow(e);
    }
  }

  /// Server-side fare quote for the wizard's estimate step.
  Future<FareQuote> quoteFare({
    required LatLng pickup,
    required LatLng dropoff,
    required String packageSize,
    required String deliveryType,
  }) async {
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        '/api/quote',
        data: {
          'pickup': pickup.toMap(),
          'dropoff': dropoff.toMap(),
          'packageSize': packageSize,
          'deliveryType': deliveryType,
        },
        options: await _authedOptions(),
      );
      return FareQuote(
        fare: (res.data!['fare'] as num).toDouble(),
        distanceKm: (res.data!['distanceKm'] as num).toDouble(),
      );
    } on DioException catch (e) {
      _rethrow(e);
    }
  }

  Stream<List<OrderModel>> watchActiveOrders(String customerId) {
    return _firestore
        .collection(AppConstants.ordersCollection)
        .where('customerId', isEqualTo: customerId)
        .where('status', whereIn: [
          AppConstants.orderPending,
          AppConstants.orderAccepted,
          AppConstants.orderPickedUp,
          AppConstants.orderInTransit,
        ])
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(OrderModel.fromFirestore).toList());
  }

  Stream<List<OrderModel>> watchPastOrders(String customerId) {
    // Show ALL orders for this user (pending, active, delivered, cancelled)
    return _firestore
        .collection(AppConstants.ordersCollection)
        .where('customerId', isEqualTo: customerId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(OrderModel.fromFirestore).toList());
  }

  Stream<OrderModel?> watchOrder(String orderId) {
    return _firestore
        .collection(AppConstants.ordersCollection)
        .doc(orderId)
        .snapshots()
        .map((doc) => doc.exists ? OrderModel.fromFirestore(doc) : null);
  }

  /// Real-time driver location from Firebase Realtime Database
  Stream<LatLng?> watchDriverLocation(String orderId) {
    return _rtdb
        .ref('${AppConstants.driverLocationPath}/$orderId')
        .onValue
        .map((event) {
      final data = event.snapshot.value;
      if (data == null) return null;
      final map = Map<String, dynamic>.from(data as Map);
      return LatLng.fromMap(map);
    });
  }

  Future<void> cancelOrder(String orderId) async {
    // Allowed by firestore.rules only for the order's owner while the order
    // is still pending/accepted.
    await _firestore
        .collection(AppConstants.ordersCollection)
        .doc(orderId)
        .update({'status': AppConstants.orderCancelled});
  }
}

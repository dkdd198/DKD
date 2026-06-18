import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../services/order_service.dart';
import '../models/order_model.dart';
import '../../auth/providers/auth_provider.dart';

final orderServiceProvider = Provider<OrderService>((ref) => OrderService());

final activeOrdersProvider = StreamProvider<List<OrderModel>>((ref) {
  final user = ref.watch(authStateProvider).value;
  if (user == null) return const Stream.empty();
  return ref.read(orderServiceProvider).watchActiveOrders(user.uid);
});

final pastOrdersProvider = StreamProvider<List<OrderModel>>((ref) {
  final user = ref.watch(authStateProvider).value;
  if (user == null) return const Stream.empty();
  return ref.read(orderServiceProvider).watchPastOrders(user.uid);
});

final orderDetailProvider =
    StreamProvider.family<OrderModel?, String>((ref, orderId) {
  return ref.read(orderServiceProvider).watchOrder(orderId);
});

final driverLocationProvider =
    StreamProvider.family<LatLng?, String>((ref, orderId) {
  return ref.read(orderServiceProvider).watchDriverLocation(orderId);
});

class NewOrderNotifier extends StateNotifier<AsyncValue<OrderModel?>> {
  final OrderService _service;

  NewOrderNotifier(this._service) : super(const AsyncValue.data(null));

  /// The fare is computed server-side; the createOrder Cloud Function uses
  /// the signed-in user as the customer.
  Future<OrderModel?> placeOrder({
    required OrderLocation pickup,
    required OrderLocation dropoff,
    required String packageSize,
    required String deliveryType,
    String? packageDescription,
    String? notes,
  }) async {
    state = const AsyncValue.loading();
    try {
      final order = await _service.createOrder(
        pickup: pickup,
        dropoff: dropoff,
        packageSize: packageSize,
        deliveryType: deliveryType,
        packageDescription: packageDescription,
        notes: notes,
      );
      state = AsyncValue.data(order);
      return order;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      return null;
    }
  }
}

final newOrderProvider =
    StateNotifierProvider<NewOrderNotifier, AsyncValue<OrderModel?>>((ref) {
  return NewOrderNotifier(ref.watch(orderServiceProvider));
});

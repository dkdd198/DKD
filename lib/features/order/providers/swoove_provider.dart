import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../services/swoove_service.dart';
import '../models/order_model.dart';

/// Replace with your real Swoove app key from the Business Dashboard
const _swooveAppKey = 'YOUR_SWOOVE_APP_KEY';
const _swooveSandbox = true; // set false for production

final swooveServiceProvider = Provider<SwooveService>((ref) {
  return SwooveService(appKey: _swooveAppKey, sandbox: _swooveSandbox);
});

// ─── Estimate state ────────────────────────────────────────────────────────

class EstimateState {
  final bool loading;
  final List<SwooveEstimate> estimates;
  final SwooveEstimate? selected;
  final String? error;

  const EstimateState({
    this.loading = false,
    this.estimates = const [],
    this.selected,
    this.error,
  });

  EstimateState copyWith({
    bool? loading,
    List<SwooveEstimate>? estimates,
    SwooveEstimate? selected,
    String? error,
  }) =>
      EstimateState(
        loading: loading ?? this.loading,
        estimates: estimates ?? this.estimates,
        selected: selected ?? this.selected,
        error: error,
      );
}

class EstimateNotifier extends StateNotifier<EstimateState> {
  final SwooveService _swoove;

  EstimateNotifier(this._swoove) : super(const EstimateState());

  Future<void> fetchEstimates({
    required LatLng pickup,
    required String pickupAddress,
    required String pickupPhone,
    required LatLng dropoff,
    required String dropoffAddress,
    required String dropoffPhone,
  }) async {
    state = state.copyWith(loading: true, error: null);
    try {
      final estimates = await _swoove.getEstimates(
        pickup: pickup,
        pickupAddress: pickupAddress,
        pickupPhone: pickupPhone,
        dropoff: dropoff,
        dropoffAddress: dropoffAddress,
        dropoffPhone: dropoffPhone,
      );
      state = state.copyWith(
        loading: false,
        estimates: estimates,
        selected: estimates.isNotEmpty ? estimates.first : null,
      );
    } on SwooveException catch (e) {
      state = state.copyWith(loading: false, error: e.message);
    } catch (e) {
      state = state.copyWith(loading: false, error: e.toString());
    }
  }

  void selectEstimate(SwooveEstimate estimate) {
    state = state.copyWith(selected: estimate);
  }

  void clear() => state = const EstimateState();
}

final estimateProvider =
    StateNotifierProvider<EstimateNotifier, EstimateState>((ref) {
  return EstimateNotifier(ref.watch(swooveServiceProvider));
});

// ─── Create delivery state ─────────────────────────────────────────────────

class CreateDeliveryNotifier
    extends StateNotifier<AsyncValue<SwooveDelivery?>> {
  final SwooveService _swoove;

  CreateDeliveryNotifier(this._swoove)
      : super(const AsyncValue.data(null));

  Future<SwooveDelivery?> createDelivery({
    required String estimateId,
    required String pickupPhone,
    required String dropoffPhone,
    String? reference,
  }) async {
    state = const AsyncValue.loading();
    try {
      final delivery = await _swoove.createDelivery(
        estimateId: estimateId,
        pickupPhone: pickupPhone,
        dropoffPhone: dropoffPhone,
        reference: reference,
      );
      state = AsyncValue.data(delivery);
      return delivery;
    } on SwooveException catch (e) {
      state = AsyncValue.error(e, StackTrace.current);
      return null;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      return null;
    }
  }
}

final createDeliveryProvider =
    StateNotifierProvider<CreateDeliveryNotifier, AsyncValue<SwooveDelivery?>>(
        (ref) {
  return CreateDeliveryNotifier(ref.watch(swooveServiceProvider));
});

/// SwiftDrop Integration SDK
///
/// Embed the delivery widget into any Flutter app:
///
/// ```dart
/// import 'package:delivery_app/sdk/swiftdrop_sdk.dart';
///
/// SwiftDropSdk.initialize(apiKey: 'YOUR_API_KEY');
///
/// // Show delivery widget
/// SwiftDropWidget(
///   customerId: 'user-123',
///   onOrderPlaced: (orderId) => print('Order: $orderId'),
/// )
/// ```

library swiftdrop_sdk;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../features/order/models/order_model.dart';
import '../services/order_service.dart';

class SwiftDropSdk {
  static String? _apiKey;
  static String? _baseUrl;

  static void initialize({
    required String apiKey,
    String baseUrl = 'https://api.swiftdrop.app/v1',
  }) {
    _apiKey = apiKey;
    _baseUrl = baseUrl;
  }

  static bool get isInitialized => _apiKey != null;

  static String? get apiKey => _apiKey;
  static String? get baseUrl => _baseUrl;
}

/// Embeddable delivery widget for partner apps
class SwiftDropWidget extends StatelessWidget {
  final String customerId;
  final void Function(String orderId)? onOrderPlaced;
  final void Function(String orderId, String status)? onStatusChanged;
  final Color? primaryColor;

  const SwiftDropWidget({
    super.key,
    required this.customerId,
    this.onOrderPlaced,
    this.onStatusChanged,
    this.primaryColor,
  });

  @override
  Widget build(BuildContext context) {
    assert(SwiftDropSdk.isInitialized,
        'Call SwiftDropSdk.initialize() before using SwiftDropWidget');

    return ProviderScope(
      child: _SwiftDropWidgetBody(
        customerId: customerId,
        onOrderPlaced: onOrderPlaced,
        onStatusChanged: onStatusChanged,
        primaryColor: primaryColor,
      ),
    );
  }
}

class _SwiftDropWidgetBody extends ConsumerStatefulWidget {
  final String customerId;
  final void Function(String orderId)? onOrderPlaced;
  final void Function(String orderId, String status)? onStatusChanged;
  final Color? primaryColor;

  const _SwiftDropWidgetBody({
    required this.customerId,
    this.onOrderPlaced,
    this.onStatusChanged,
    this.primaryColor,
  });

  @override
  ConsumerState<_SwiftDropWidgetBody> createState() =>
      _SwiftDropWidgetBodyState();
}

class _SwiftDropWidgetBodyState extends ConsumerState<_SwiftDropWidgetBody> {
  final _pickupCtrl = TextEditingController();
  final _dropoffCtrl = TextEditingController();

  @override
  void dispose() {
    _pickupCtrl.dispose();
    _dropoffCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.primaryColor ?? const Color(0xFF6C63FF);

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.delivery_dining, color: color),
                const SizedBox(width: 8),
                Text(
                  'Pounds Logistics Delivery',
                  style: TextStyle(
                      fontWeight: FontWeight.w700, color: color, fontSize: 16),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _pickupCtrl,
              decoration: const InputDecoration(
                labelText: 'Pickup address',
                prefixIcon: Icon(Icons.radio_button_checked, size: 18),
                isDense: true,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _dropoffCtrl,
              decoration: const InputDecoration(
                labelText: 'Drop-off address',
                prefixIcon: Icon(Icons.location_on, size: 18),
                isDense: true,
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => _requestDelivery(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: color,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
                child: const Text('Request Delivery'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _requestDelivery(BuildContext context) async {
    if (_pickupCtrl.text.isEmpty || _dropoffCtrl.text.isEmpty) return;

    final service = OrderService();
    final order = await service.createOrder(
      pickup: OrderLocation(
        address: _pickupCtrl.text,
        coordinates: const LatLng(lat: 0, lng: 0),
      ),
      dropoff: OrderLocation(
        address: _dropoffCtrl.text,
        coordinates: const LatLng(lat: 0, lng: 0),
      ),
      packageSize: 'small',
      deliveryType: 'standard',
    );
    widget.onOrderPlaced?.call(order.id);
  }
}

import 'package:dio/dio.dart';
import '../features/order/models/order_model.dart';

/// Swoove360 API integration
/// Docs: https://live.swooveapi.com/v1.0/docs
class SwooveService {
  static const _sandboxBase = 'https://test.swooveapi.com';
  static const _productionBase = 'https://live.swooveapi.com';

  final String appKey;
  final bool sandbox;
  late final Dio _dio;

  SwooveService({required this.appKey, this.sandbox = true}) {
    _dio = Dio(BaseOptions(
      baseUrl: sandbox ? _sandboxBase : _productionBase,
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(seconds: 30),
    ));
  }

  Map<String, dynamic> get _authParam => {'app_key': appKey};

  // ─── Estimates ───────────────────────────────────────────────────────────

  Future<List<SwooveEstimate>> getEstimates({
    required LatLng pickup,
    required String pickupAddress,
    required String pickupPhone,
    required LatLng dropoff,
    required String dropoffAddress,
    required String dropoffPhone,
    List<SwooveItem> items = const [],
  }) async {
    final response = await _dio.post(
      '/estimates/create-estimate',
      queryParameters: _authParam,
      data: {
        'pickup': {
          'type': 'LATLNG',
          'lat': pickup.lat,
          'lng': pickup.lng,
          'location': pickupAddress,
          'contact': {'mobile': pickupPhone},
        },
        'dropoff': {
          'type': 'LATLNG',
          'lat': dropoff.lat,
          'lng': dropoff.lng,
          'location': dropoffAddress,
          'contact': {'mobile': dropoffPhone},
        },
        'items': items.isEmpty
            ? [
                {
                  'itemName': 'Package',
                  'itemQuantity': 1,
                  'itemCost': 0,
                  'itemWeight': 1,
                }
              ]
            : items.map((i) => i.toMap()).toList(),
      },
    );

    _checkResponse(response);
    final list = response.data['responses'] as List;
    return list.map((e) => SwooveEstimate.fromMap(e)).toList();
  }

  // ─── Deliveries ──────────────────────────────────────────────────────────

  Future<SwooveDelivery> createDelivery({
    required String estimateId,
    required String pickupPhone,
    required String dropoffPhone,
    String? reference,
    String? callbackUrl,
  }) async {
    final response = await _dio.post(
      '/delivery/create-delivery',
      queryParameters: _authParam,
      data: {
        'estimate_id': estimateId,
        'pickup': {
          'contact': {'mobile': pickupPhone},
        },
        'dropoff': {
          'contact': {'mobile': dropoffPhone},
        },
        if (reference != null) 'reference': reference,
        if (callbackUrl != null) 'callback_url': callbackUrl,
      },
    );

    _checkResponse(response);
    return SwooveDelivery.fromMap(response.data['responses']);
  }

  Future<SwooveDelivery> getDelivery(String deliveryCode) async {
    final response = await _dio.get(
      '/delivery/get-delivery/$deliveryCode',
      queryParameters: _authParam,
    );
    _checkResponse(response);
    return SwooveDelivery.fromMap(response.data['responses']);
  }

  Future<List<SwooveTimeline>> getDeliveryTimeline(
      String deliveryCode) async {
    final response = await _dio.get(
      '/delivery/get-delivery-timeline/$deliveryCode',
      queryParameters: _authParam,
    );
    _checkResponse(response);
    final list = response.data['responses'] as List;
    return list.map((e) => SwooveTimeline.fromMap(e)).toList();
  }

  Future<List<SwooveDelivery>> getDeliveries({
    int page = 0,
    int limit = 10,
    String? status,
    DateTime? fromDate,
    DateTime? toDate,
  }) async {
    final response = await _dio.get(
      '/delivery/get-deliveries',
      queryParameters: {
        ..._authParam,
        'pagenumber': page,
        'limits': limit,
        if (status != null) 'status': status,
        if (fromDate != null)
          'from_date': fromDate.millisecondsSinceEpoch,
        if (toDate != null) 'to_date': toDate.millisecondsSinceEpoch,
      },
    );
    _checkResponse(response);
    final list = response.data['responses'] as List;
    return list.map((e) => SwooveDelivery.fromMap(e)).toList();
  }

  Future<void> cancelDelivery(String deliveryCode) async {
    final response = await _dio.put(
      '/delivery/cancel-delivery',
      queryParameters: _authParam,
      data: {'delivery_code': deliveryCode},
    );
    _checkResponse(response);
  }

  Future<void> rateDelivery({
    required String deliveryCode,
    required int rating,
    String? review,
  }) async {
    final response = await _dio.post(
      '/delivery/rate-delivery',
      queryParameters: _authParam,
      data: {
        'delivery_code': deliveryCode,
        'rating': rating,
        if (review != null) 'review': review,
      },
    );
    _checkResponse(response);
  }

  // ─── Service Zones ───────────────────────────────────────────────────────

  Future<bool> isLocationInServiceZone(LatLng location) async {
    try {
      final response = await _dio.post(
        '/service-zone/check-zone/',
        queryParameters: _authParam,
        data: {'latitude': location.lat, 'longitude': location.lng},
      );
      return response.data['success'] == true;
    } catch (_) {
      return false;
    }
  }

  // ─── Helpers ─────────────────────────────────────────────────────────────

  void _checkResponse(Response response) {
    if (response.data['success'] != true) {
      throw SwooveException(
        response.data['message'] as String? ?? 'API error',
        response.data['code'] as int? ?? 0,
      );
    }
  }
}

class SwooveException implements Exception {
  final String message;
  final int code;
  const SwooveException(this.message, this.code);
  @override
  String toString() => 'SwooveException($code): $message';
}

// ─── Models ────────────────────────────────────────────────────────────────

class SwooveEstimate {
  final String estimateId;
  final double fullPrice;
  final String currency;
  final String timeString;
  final String vehicleType;

  const SwooveEstimate({
    required this.estimateId,
    required this.fullPrice,
    required this.currency,
    required this.timeString,
    required this.vehicleType,
  });

  factory SwooveEstimate.fromMap(Map<String, dynamic> map) => SwooveEstimate(
        estimateId: map['estimate_id'] as String? ?? '',
        fullPrice: (map['full_price']?['value'] as num?)?.toDouble() ?? 0,
        currency: map['full_price']?['currency_symbol'] as String? ?? '',
        timeString: map['time_string'] as String? ?? '',
        vehicleType: map['vehicle_type'] as String? ?? '',
      );

  String get formattedPrice => '$currency${fullPrice.toStringAsFixed(2)}';
}

class SwooveDelivery {
  final String deliveryCode;
  final String? secretCode;
  final String status;
  final double? fullPrice;
  final String? currency;
  final String? agentName;
  final String? agentPhone;
  final double? agentLat;
  final double? agentLng;

  const SwooveDelivery({
    required this.deliveryCode,
    this.secretCode,
    required this.status,
    this.fullPrice,
    this.currency,
    this.agentName,
    this.agentPhone,
    this.agentLat,
    this.agentLng,
  });

  factory SwooveDelivery.fromMap(Map<String, dynamic> map) => SwooveDelivery(
        deliveryCode: map['delivery_code'] as String? ?? '',
        secretCode: map['secret_code'] as String?,
        status: map['status'] as String? ?? '',
        fullPrice: (map['full_price']?['value'] as num?)?.toDouble(),
        currency: map['full_price']?['currency_symbol'] as String?,
        agentName: map['agent']?['name'] as String?,
        agentPhone: map['agent']?['mobile'] as String?,
        agentLat: (map['agent']?['lat'] as num?)?.toDouble(),
        agentLng: (map['agent']?['lng'] as num?)?.toDouble(),
      );

  /// Maps Swoove status to our internal app status
  String get appStatus => switch (status) {
        'PENDING' || 'GROUPED' || 'AGENCY_ASSIGNED' => 'pending',
        'ASSIGNED' || 'ONHOLD' => 'accepted',
        'PICKUP' => 'accepted',
        'PICKEDUP' => 'picked_up',
        'DROPOFF' => 'in_transit',
        'DROPEDOFF' || 'ENDED' || 'DELIVERY_PAID_FOR' => 'delivered',
        'CANCELLED' => 'cancelled',
        _ => 'pending',
      };
}

class SwooveTimeline {
  final String status;
  final String description;
  final DateTime timestamp;

  const SwooveTimeline({
    required this.status,
    required this.description,
    required this.timestamp,
  });

  factory SwooveTimeline.fromMap(Map<String, dynamic> map) => SwooveTimeline(
        status: map['status'] as String? ?? '',
        description: map['action_description'] as String? ?? '',
        timestamp: map['created_at'] != null
            ? DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int)
            : DateTime.now(),
      );
}

class SwooveItem {
  final String name;
  final int quantity;
  final double cost;
  final double weight;
  final String? description;

  const SwooveItem({
    required this.name,
    required this.quantity,
    required this.cost,
    required this.weight,
    this.description,
  });

  Map<String, dynamic> toMap() => {
        'itemName': name,
        'itemQuantity': quantity,
        'itemCost': cost,
        'itemWeight': weight,
        if (description != null) 'description': description,
      };
}

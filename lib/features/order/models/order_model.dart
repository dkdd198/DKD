import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

class LatLng extends Equatable {
  final double lat;
  final double lng;

  const LatLng({required this.lat, required this.lng});

  factory LatLng.fromMap(Map<String, dynamic> map) =>
      LatLng(lat: (map['lat'] as num).toDouble(), lng: (map['lng'] as num).toDouble());

  Map<String, dynamic> toMap() => {'lat': lat, 'lng': lng};

  @override
  List<Object?> get props => [lat, lng];
}

class OrderLocation extends Equatable {
  final String address;
  final String? landmark;
  final LatLng coordinates;

  /// Contact person at this location (sender at pickup, recipient at dropoff).
  final String? contactName;
  final String? contactPhone;

  const OrderLocation({
    required this.address,
    this.landmark,
    required this.coordinates,
    this.contactName,
    this.contactPhone,
  });

  factory OrderLocation.fromMap(Map<String, dynamic> map) => OrderLocation(
        address: map['address'] as String,
        landmark: map['landmark'] as String?,
        coordinates: LatLng.fromMap(map['coordinates'] as Map<String, dynamic>),
        contactName: map['contactName'] as String?,
        contactPhone: map['contactPhone'] as String?,
      );

  Map<String, dynamic> toMap() => {
        'address': address,
        if (landmark != null) 'landmark': landmark,
        'coordinates': coordinates.toMap(),
        if (contactName != null) 'contactName': contactName,
        if (contactPhone != null) 'contactPhone': contactPhone,
      };

  @override
  List<Object?> get props =>
      [address, landmark, coordinates, contactName, contactPhone];
}

class OrderModel extends Equatable {
  final String id;
  final String customerId;
  final OrderLocation pickup;
  final OrderLocation dropoff;
  final String status;
  final double estimatedFare;
  final double? actualFare;
  final String? driverId;
  final String? driverName;
  final String? driverPhone;
  final String? vehicleInfo;
  final DateTime createdAt;
  final DateTime? acceptedAt;
  final DateTime? deliveredAt;
  final String? packageDescription;
  final String? notes;

  const OrderModel({
    required this.id,
    required this.customerId,
    required this.pickup,
    required this.dropoff,
    required this.status,
    required this.estimatedFare,
    this.actualFare,
    this.driverId,
    this.driverName,
    this.driverPhone,
    this.vehicleInfo,
    required this.createdAt,
    this.acceptedAt,
    this.deliveredAt,
    this.packageDescription,
    this.notes,
  });

  factory OrderModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return OrderModel(
      id: doc.id,
      customerId: data['customerId'] as String,
      pickup: OrderLocation.fromMap(data['pickup'] as Map<String, dynamic>),
      dropoff: OrderLocation.fromMap(data['dropoff'] as Map<String, dynamic>),
      status: data['status'] as String,
      estimatedFare: (data['estimatedFare'] as num).toDouble(),
      actualFare: (data['actualFare'] as num?)?.toDouble(),
      driverId: data['driverId'] as String?,
      driverName: data['driverName'] as String?,
      driverPhone: data['driverPhone'] as String?,
      vehicleInfo: data['vehicleInfo'] as String?,
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      acceptedAt: (data['acceptedAt'] as Timestamp?)?.toDate(),
      deliveredAt: (data['deliveredAt'] as Timestamp?)?.toDate(),
      packageDescription: data['packageDescription'] as String?,
      notes: data['notes'] as String?,
    );
  }

  Map<String, dynamic> toFirestore() => {
        'customerId': customerId,
        'pickup': pickup.toMap(),
        'dropoff': dropoff.toMap(),
        'status': status,
        'estimatedFare': estimatedFare,
        if (actualFare != null) 'actualFare': actualFare,
        if (driverId != null) 'driverId': driverId,
        if (driverName != null) 'driverName': driverName,
        if (driverPhone != null) 'driverPhone': driverPhone,
        if (vehicleInfo != null) 'vehicleInfo': vehicleInfo,
        'createdAt': Timestamp.fromDate(createdAt),
        if (acceptedAt != null) 'acceptedAt': Timestamp.fromDate(acceptedAt!),
        if (deliveredAt != null) 'deliveredAt': Timestamp.fromDate(deliveredAt!),
        if (packageDescription != null) 'packageDescription': packageDescription,
        if (notes != null) 'notes': notes,
      };

  bool get isActive => ![
        'delivered',
        'cancelled',
      ].contains(status);

  @override
  List<Object?> get props => [id, status, driverId];
}

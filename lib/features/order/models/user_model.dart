import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

class UserModel extends Equatable {
  final String uid;
  final String? email;
  final String? phoneNumber;
  final String displayName;
  final String? photoUrl;
  final DateTime createdAt;
  final List<String> savedAddresses;
  final String? defaultLocation;

  /// Saved spots keyed by label: 'Home' / 'Office' / 'Airport' → address.
  final Map<String, String> savedLocations;

  const UserModel({
    required this.uid,
    this.email,
    this.phoneNumber,
    required this.displayName,
    this.photoUrl,
    required this.createdAt,
    this.savedAddresses = const [],
    this.defaultLocation,
    this.savedLocations = const {},
  });

  factory UserModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return UserModel(
      uid: doc.id,
      email: data['email'] as String?,
      phoneNumber: data['phoneNumber'] as String?,
      displayName: data['displayName'] as String? ?? 'User',
      photoUrl: data['photoUrl'] as String?,
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      savedAddresses:
          List<String>.from(data['savedAddresses'] as List? ?? []),
      defaultLocation: data['defaultLocation'] as String?,
      savedLocations:
          Map<String, String>.from(data['savedLocations'] as Map? ?? {}),
    );
  }

  Map<String, dynamic> toFirestore() => {
        if (email != null) 'email': email,
        if (phoneNumber != null) 'phoneNumber': phoneNumber,
        'displayName': displayName,
        if (photoUrl != null) 'photoUrl': photoUrl,
        'createdAt': Timestamp.fromDate(createdAt),
        'savedAddresses': savedAddresses,
        if (defaultLocation != null) 'defaultLocation': defaultLocation,
        'savedLocations': savedLocations,
      };

  UserModel copyWith({
    String? displayName,
    String? photoUrl,
    String? email,
    String? phoneNumber,
    List<String>? savedAddresses,
    String? defaultLocation,
    Map<String, String>? savedLocations,
    bool clearDefaultLocation = false,
  }) =>
      UserModel(
        uid: uid,
        email: email ?? this.email,
        phoneNumber: phoneNumber ?? this.phoneNumber,
        displayName: displayName ?? this.displayName,
        photoUrl: photoUrl ?? this.photoUrl,
        createdAt: createdAt,
        savedAddresses: savedAddresses ?? this.savedAddresses,
        defaultLocation: clearDefaultLocation
            ? null
            : defaultLocation ?? this.defaultLocation,
        savedLocations: savedLocations ?? this.savedLocations,
      );

  @override
  List<Object?> get props => [
        uid,
        displayName,
        email,
        phoneNumber,
        photoUrl,
        defaultLocation,
        savedLocations,
      ];
}

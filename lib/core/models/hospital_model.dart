class HospitalModel {
  final String id;
  final String name;
  final String address;
  final double latitude;
  final double longitude;
  final String contactNumber;
  final bool isVerified;
  final Map<String, int> bloodStock; // e.g. {'A+': 5, 'O-': 2}

  HospitalModel({
    required this.id,
    required this.name,
    required this.address,
    required this.latitude,
    required this.longitude,
    required this.contactNumber,
    required this.isVerified,
    required this.bloodStock,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'address': address,
      'latitude': latitude,
      'longitude': longitude,
      'contactNumber': contactNumber,
      'isVerified': isVerified,
      'bloodStock': bloodStock,
    };
  }

  factory HospitalModel.fromMap(Map<String, dynamic> map) {
    return HospitalModel(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      address: map['address'] ?? '',
      latitude: (map['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (map['longitude'] as num?)?.toDouble() ?? 0.0,
      contactNumber: map['contactNumber'] ?? '',
      isVerified: map['isVerified'] ?? false,
      bloodStock: Map<String, int>.from(map['bloodStock'] ?? {}),
    );
  }
}

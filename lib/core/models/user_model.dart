import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String uid;
  final String name;
  final String email;
  final String bloodGroup;
  final int age;
  final String gender;
  final String city;
  final double latitude;
  final double longitude;
  final String contactNumber;
  final DateTime? lastDonationDate;
  final bool isAvailable;
  final bool medicalEligible;
  final String role; // 'user', 'donor', 'admin'
  final List<String> savedHospitals;

  UserModel({
    required this.uid,
    required this.name,
    required this.email,
    required this.bloodGroup,
    required this.age,
    required this.gender,
    required this.city,
    required this.latitude,
    required this.longitude,
    required this.contactNumber,
    this.lastDonationDate,
    required this.isAvailable,
    required this.medicalEligible,
    required this.role,
    this.savedHospitals = const [],
  });

  DateTime get upcomingEligibilityDate {
    if (lastDonationDate == null) return DateTime.now();
    return lastDonationDate!.add(const Duration(days: 90));
  }

  bool get isEligible {
    if (!medicalEligible) return false;
    if (lastDonationDate == null) return true;
    return DateTime.now().isAfter(upcomingEligibilityDate);
  }

  int get daysUntilEligible {
    if (isEligible) return 0;
    return upcomingEligibilityDate.difference(DateTime.now()).inDays;
  }

  UserModel copyWith({
    String? name,
    String? email,
    String? bloodGroup,
    int? age,
    String? gender,
    String? city,
    double? latitude,
    double? longitude,
    String? contactNumber,
    DateTime? lastDonationDate,
    bool? isAvailable,
    bool? medicalEligible,
    String? role,
    List<String>? savedHospitals,
  }) {
    return UserModel(
      uid: uid,
      name: name ?? this.name,
      email: email ?? this.email,
      bloodGroup: bloodGroup ?? this.bloodGroup,
      age: age ?? this.age,
      gender: gender ?? this.gender,
      city: city ?? this.city,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      contactNumber: contactNumber ?? this.contactNumber,
      lastDonationDate: lastDonationDate ?? this.lastDonationDate,
      isAvailable: isAvailable ?? this.isAvailable,
      medicalEligible: medicalEligible ?? this.medicalEligible,
      role: role ?? this.role,
      savedHospitals: savedHospitals ?? this.savedHospitals,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'name': name,
      'email': email,
      'bloodGroup': bloodGroup,
      'age': age,
      'gender': gender,
      'city': city,
      'latitude': latitude,
      'longitude': longitude,
      'contactNumber': contactNumber,
      'lastDonationDate': lastDonationDate != null ? Timestamp.fromDate(lastDonationDate!) : null,
      'isAvailable': isAvailable,
      'medicalEligible': medicalEligible,
      'role': role,
      'savedHospitals': savedHospitals,
    };
  }

  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      uid: map['uid'] ?? '',
      name: map['name'] ?? '',
      email: map['email'] ?? '',
      bloodGroup: map['bloodGroup'] ?? 'A+',
      age: map['age'] ?? 18,
      gender: map['gender'] ?? 'Male',
      city: map['city'] ?? '',
      latitude: (map['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (map['longitude'] as num?)?.toDouble() ?? 0.0,
      contactNumber: map['contactNumber'] ?? '',
      lastDonationDate: map['lastDonationDate'] != null 
          ? (map['lastDonationDate'] as Timestamp).toDate() 
          : null,
      isAvailable: map['isAvailable'] ?? false,
      medicalEligible: map['medicalEligible'] ?? true,
      role: map['role'] ?? 'user',
      savedHospitals: List<String>.from(map['savedHospitals'] ?? []),
    );
  }
}

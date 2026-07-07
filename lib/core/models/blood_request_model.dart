import 'package:cloud_firestore/cloud_firestore.dart';

class BloodRequestModel {
  final String id;
  final String requesterUid;
  final String requesterName;
  final String bloodGroup;
  final int unitsRequired;
  final String hospitalName;
  final String hospitalAddress;
  final double latitude;
  final double longitude;
  final String notes;
  final DateTime createdAt;
  final String status; // 'active', 'accepted', 'completed', 'cancelled'
  final String? acceptedByUid;
  final String? acceptedByName;

  BloodRequestModel({
    required this.id,
    required this.requesterUid,
    required this.requesterName,
    required this.bloodGroup,
    required this.unitsRequired,
    required this.hospitalName,
    required this.hospitalAddress,
    required this.latitude,
    required this.longitude,
    required this.notes,
    required this.createdAt,
    required this.status,
    this.acceptedByUid,
    this.acceptedByName,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'requesterUid': requesterUid,
      'requesterName': requesterName,
      'bloodGroup': bloodGroup,
      'unitsRequired': unitsRequired,
      'hospitalName': hospitalName,
      'hospitalAddress': hospitalAddress,
      'latitude': latitude,
      'longitude': longitude,
      'notes': notes,
      'createdAt': Timestamp.fromDate(createdAt),
      'status': status,
      'acceptedByUid': acceptedByUid,
      'acceptedByName': acceptedByName,
    };
  }

  factory BloodRequestModel.fromMap(Map<String, dynamic> map) {
    return BloodRequestModel(
      id: map['id'] ?? '',
      requesterUid: map['requesterUid'] ?? '',
      requesterName: map['requesterName'] ?? '',
      bloodGroup: map['bloodGroup'] ?? 'A+',
      unitsRequired: map['unitsRequired'] ?? 1,
      hospitalName: map['hospitalName'] ?? '',
      hospitalAddress: map['hospitalAddress'] ?? '',
      latitude: (map['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (map['longitude'] as num?)?.toDouble() ?? 0.0,
      notes: map['notes'] ?? '',
      createdAt: map['createdAt'] != null 
          ? (map['createdAt'] as Timestamp).toDate() 
          : DateTime.now(),
      status: map['status'] ?? 'active',
      acceptedByUid: map['acceptedByUid'],
      acceptedByName: map['acceptedByName'],
    );
  }
}

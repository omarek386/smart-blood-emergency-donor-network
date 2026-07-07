import 'package:cloud_firestore/cloud_firestore.dart';

class DonationModel {
  final String id;
  final String donorUid;
  final String recipientName;
  final String hospitalName;
  final DateTime date;
  final int units;
  final String status; // 'completed'

  DonationModel({
    required this.id,
    required this.donorUid,
    required this.recipientName,
    required this.hospitalName,
    required this.date,
    required this.units,
    required this.status,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'donorUid': donorUid,
      'recipientName': recipientName,
      'hospitalName': hospitalName,
      'date': Timestamp.fromDate(date),
      'units': units,
      'status': status,
    };
  }

  factory DonationModel.fromMap(Map<String, dynamic> map) {
    return DonationModel(
      id: map['id'] ?? '',
      donorUid: map['donorUid'] ?? '',
      recipientName: map['recipientName'] ?? '',
      hospitalName: map['hospitalName'] ?? '',
      date: map['date'] != null 
          ? (map['date'] as Timestamp).toDate() 
          : DateTime.now(),
      units: map['units'] ?? 1,
      status: map['status'] ?? 'completed',
    );
  }
}

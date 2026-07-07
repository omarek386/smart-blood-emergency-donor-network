import 'dart:async';
import 'package:flutter/material.dart';
import '../../../../core/models/hospital_model.dart';
import '../../../../core/services/database_service.dart';

class DirectoryProvider extends ChangeNotifier {
  final DatabaseService _dbService = DatabaseService();
  List<HospitalModel> _hospitals = [];
  StreamSubscription? _hospitalsSubscription;
  bool _isLoading = false;

  List<HospitalModel> get hospitals => _hospitals;
  bool get isLoading => _isLoading;

  DirectoryProvider() {
    _initHospitalsStream();
  }

  void _initHospitalsStream() {
    _isLoading = true;
    notifyListeners();
    _hospitalsSubscription = _dbService.getHospitalsStream().listen((list) {
      _hospitals = list;
      _isLoading = false;
      notifyListeners();
    });
  }

  Future<void> addHospital({
    required String name,
    required String address,
    required double latitude,
    required double longitude,
    required String contactNumber,
    required bool isVerified,
    required Map<String, int> bloodStock,
  }) async {
    final id = 'hosp_${DateTime.now().millisecondsSinceEpoch}';
    final hospital = HospitalModel(
      id: id,
      name: name,
      address: address,
      latitude: latitude,
      longitude: longitude,
      contactNumber: contactNumber,
      isVerified: isVerified,
      bloodStock: bloodStock,
    );
    await _dbService.updateHospital(hospital);
  }

  Future<void> updateHospitalStock(String id, Map<String, int> stock) async {
    final idx = _hospitals.indexWhere((h) => h.id == id);
    if (idx != -1) {
      final h = _hospitals[idx];
      final updated = HospitalModel(
        id: h.id,
        name: h.name,
        address: h.address,
        latitude: h.latitude,
        longitude: h.longitude,
        contactNumber: h.contactNumber,
        isVerified: h.isVerified,
        bloodStock: stock,
      );
      await _dbService.updateHospital(updated);
    }
  }

  @override
  void dispose() {
    _hospitalsSubscription?.cancel();
    super.dispose();
  }
}

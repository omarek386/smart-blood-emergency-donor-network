import 'dart:async';
import 'package:flutter/material.dart';
import '../../../../core/models/blood_request_model.dart';
import '../../../../core/services/database_service.dart';

class RequestsProvider extends ChangeNotifier {
  final DatabaseService _dbService = DatabaseService();
  List<BloodRequestModel> _requests = [];
  StreamSubscription? _requestsSubscription;
  bool _isLoading = false;

  List<BloodRequestModel> get requests => _requests;
  List<BloodRequestModel> get activeRequests => _requests.where((r) => r.status == 'active').toList();
  bool get isLoading => _isLoading;

  RequestsProvider() {
    _initRequestsStream();
  }

  void _initRequestsStream() {
    _isLoading = true;
    notifyListeners();
    _requestsSubscription = _dbService.getRequestsStream().listen((list) {
      _requests = list;
      _isLoading = false;
      notifyListeners();
    });
  }

  Future<void> createRequest({
    required String requesterUid,
    required String requesterName,
    required String bloodGroup,
    required int unitsRequired,
    required String hospitalName,
    required String hospitalAddress,
    required double latitude,
    required double longitude,
    required String notes,
  }) async {
    final newId = 'req_${DateTime.now().millisecondsSinceEpoch}';
    final request = BloodRequestModel(
      id: newId,
      requesterUid: requesterUid,
      requesterName: requesterName,
      bloodGroup: bloodGroup,
      unitsRequired: unitsRequired,
      hospitalName: hospitalName,
      hospitalAddress: hospitalAddress,
      latitude: latitude,
      longitude: longitude,
      notes: notes,
      createdAt: DateTime.now(),
      status: 'active',
    );
    await _dbService.createRequest(request);
  }

  Future<void> acceptRequest(String requestId, String donorUid, String donorName) async {
    final idx = _requests.indexWhere((r) => r.id == requestId);
    if (idx != -1) {
      final req = _requests[idx];
      final updated = BloodRequestModel(
        id: req.id,
        requesterUid: req.requesterUid,
        requesterName: req.requesterName,
        bloodGroup: req.bloodGroup,
        unitsRequired: req.unitsRequired,
        hospitalName: req.hospitalName,
        hospitalAddress: req.hospitalAddress,
        latitude: req.latitude,
        longitude: req.longitude,
        notes: req.notes,
        createdAt: req.createdAt,
        status: 'accepted',
        acceptedByUid: donorUid,
        acceptedByName: donorName,
      );
      await _dbService.updateRequest(updated);
    }
  }

  Future<void> completeRequest(String requestId) async {
    final idx = _requests.indexWhere((r) => r.id == requestId);
    if (idx != -1) {
      final req = _requests[idx];
      final updated = BloodRequestModel(
        id: req.id,
        requesterUid: req.requesterUid,
        requesterName: req.requesterName,
        bloodGroup: req.bloodGroup,
        unitsRequired: req.unitsRequired,
        hospitalName: req.hospitalName,
        hospitalAddress: req.hospitalAddress,
        latitude: req.latitude,
        longitude: req.longitude,
        notes: req.notes,
        createdAt: req.createdAt,
        status: 'completed',
        acceptedByUid: req.acceptedByUid,
        acceptedByName: req.acceptedByName,
      );
      await _dbService.updateRequest(updated);
    }
  }

  Future<void> cancelRequest(String requestId) async {
    final idx = _requests.indexWhere((r) => r.id == requestId);
    if (idx != -1) {
      final req = _requests[idx];
      final updated = BloodRequestModel(
        id: req.id,
        requesterUid: req.requesterUid,
        requesterName: req.requesterName,
        bloodGroup: req.bloodGroup,
        unitsRequired: req.unitsRequired,
        hospitalName: req.hospitalName,
        hospitalAddress: req.hospitalAddress,
        latitude: req.latitude,
        longitude: req.longitude,
        notes: req.notes,
        createdAt: req.createdAt,
        status: 'cancelled',
        acceptedByUid: req.acceptedByUid,
        acceptedByName: req.acceptedByName,
      );
      await _dbService.updateRequest(updated);
    }
  }

  @override
  void dispose() {
    _requestsSubscription?.cancel();
    super.dispose();
  }
}

import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';
import '../models/blood_request_model.dart';
import '../models/hospital_model.dart';
import '../models/donation_model.dart';
import '../models/announcement_model.dart';
import '../utils/mock_data_service.dart';

class DatabaseService extends ChangeNotifier {
  static final DatabaseService _instance = DatabaseService._internal();
  factory DatabaseService() => _instance;

  DatabaseService._internal() {
    _loadMode();
  }

  bool _useMock =
      true; // Default to mock for easy runtime on all platforms without configuration
  bool get useMock => _useMock;

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final MockDataService _mockDb = MockDataService();

  // Controllers for streams when using Mock Mode to allow real-time UI updates
  final _donorsController = StreamController<List<UserModel>>.broadcast();
  final _requestsController =
      StreamController<List<BloodRequestModel>>.broadcast();
  final _hospitalsController =
      StreamController<List<HospitalModel>>.broadcast();
  final _announcementsController =
      StreamController<List<AnnouncementModel>>.broadcast();

  Future<void> _loadMode() async {
    final prefs = await SharedPreferences.getInstance();
    _useMock = prefs.getBool('use_mock_db') ?? true;
    notifyListeners();
    _refreshMockStreams();
  }

  Future<void> setUseMock(bool value) async {
    _useMock = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('use_mock_db', value);
    notifyListeners();
    _refreshMockStreams();
  }

  void _refreshMockStreams() {
    if (_useMock) {
      _donorsController.add(_getMockDonors());
      _requestsController.add(_getMockRequests());
      _hospitalsController.add(_getMockHospitals());
      _announcementsController.add(_getMockAnnouncements());
    }
  }

  List<UserModel> _getMockDonors() {
    return _mockDb.users
        .map(
          (u) => UserModel(
            uid: u.uid,
            name: u.name,
            email: u.email,
            bloodGroup: u.bloodGroup,
            age: u.age,
            gender: u.gender,
            city: u.city,
            latitude: u.location.latitude,
            longitude: u.location.longitude,
            contactNumber: u.contactNumber,
            lastDonationDate: u.lastDonationDate,
            isAvailable: u.isAvailable,
            medicalEligible: u.medicalEligible,
            role: u.role,
            savedHospitals: u.savedHospitals,
          ),
        )
        .toList();
  }

  List<BloodRequestModel> _getMockRequests() {
    return _mockDb.requests
        .map(
          (r) => BloodRequestModel(
            id: r.id,
            requesterUid: r.requesterUid,
            requesterName: r.requesterName,
            bloodGroup: r.bloodGroup,
            unitsRequired: r.unitsRequired,
            hospitalName: r.hospitalName,
            hospitalAddress: r.hospitalAddress,
            latitude: r.hospitalLocation.latitude,
            longitude: r.hospitalLocation.longitude,
            notes: r.notes,
            createdAt: r.createdAt,
            status: r.status,
            acceptedByUid: r.acceptedByUid,
            acceptedByName: r.acceptedByName,
          ),
        )
        .toList();
  }

  List<HospitalModel> _getMockHospitals() {
    return _mockDb.hospitals
        .map(
          (h) => HospitalModel(
            id: h.id,
            name: h.name,
            address: h.address,
            latitude: h.location.latitude,
            longitude: h.location.longitude,
            contactNumber: h.contactNumber,
            isVerified: h.isVerified,
            bloodStock: h.bloodStock,
          ),
        )
        .toList();
  }

  List<AnnouncementModel> _getMockAnnouncements() {
    return _mockDb.announcements
        .map(
          (a) => AnnouncementModel(
            id: a.id,
            title: a.title,
            content: a.content,
            createdAt: a.createdAt,
            urgency: a.urgency,
          ),
        )
        .toList();
  }

  // --- USER OPERATIONS ---

  Future<UserModel?> getUser(String uid) async {
    if (_useMock) {
      final matches = _mockDb.users.where((u) => u.uid == uid);
      if (matches.isEmpty) return null;
      final u = matches.first;
      return UserModel(
        uid: u.uid,
        name: u.name,
        email: u.email,
        bloodGroup: u.bloodGroup,
        age: u.age,
        gender: u.gender,
        city: u.city,
        latitude: u.location.latitude,
        longitude: u.location.longitude,
        contactNumber: u.contactNumber,
        lastDonationDate: u.lastDonationDate,
        isAvailable: u.isAvailable,
        medicalEligible: u.medicalEligible,
        role: u.role,
        savedHospitals: u.savedHospitals,
      );
    } else {
      final doc = await _firestore.collection('users').doc(uid).get();
      if (!doc.exists) return null;
      return UserModel.fromMap(doc.data()!);
    }
  }

  Future<void> createUser(UserModel user) async {
    if (_useMock) {
      // Remove duplicate if exists
      _mockDb.users.removeWhere((u) => u.uid == user.uid);
      _mockDb.users.add(
        MockUser(
          uid: user.uid,
          name: user.name,
          email: user.email,
          bloodGroup: user.bloodGroup,
          age: user.age,
          gender: user.gender,
          city: user.city,
          location: LatLng(user.latitude, user.longitude),
          contactNumber: user.contactNumber,
          lastDonationDate: user.lastDonationDate,
          isAvailable: user.isAvailable,
          medicalEligible: user.medicalEligible,
          role: user.role,
          savedHospitals: user.savedHospitals,
        ),
      );
      _refreshMockStreams();
    } else {
      await _firestore.collection('users').doc(user.uid).set(user.toMap());
    }
  }

  Future<void> updateUser(UserModel user) async {
    await createUser(user); // Same logic for update
  }

  Stream<List<UserModel>> getDonorsStream() {
    if (_useMock) {
      return _donorsController.stream;
    } else {
      return _firestore
          .collection('users')
          .where('role', isEqualTo: 'donor')
          .snapshots()
          .map(
            (snapshot) => snapshot.docs
                .map((doc) => UserModel.fromMap(doc.data()))
                .toList(),
          );
    }
  }

  Future<List<UserModel>> getAllUsers() async {
    if (_useMock) {
      return _getMockDonors();
    } else {
      final snap = await _firestore.collection('users').get();
      return snap.docs.map((d) => UserModel.fromMap(d.data())).toList();
    }
  }

  Future<void> deleteUser(String uid) async {
    if (_useMock) {
      _mockDb.users.removeWhere((u) => u.uid == uid);
      _refreshMockStreams();
    } else {
      await _firestore.collection('users').doc(uid).delete();
    }
  }

  // --- BLOOD REQUEST OPERATIONS ---

  Stream<List<BloodRequestModel>> getRequestsStream() {
    if (_useMock) {
      return _requestsController.stream;
    } else {
      return _firestore
          .collection('requests')
          .orderBy('createdAt', descending: true)
          .snapshots()
          .map(
            (snapshot) => snapshot.docs
                .map((doc) => BloodRequestModel.fromMap(doc.data()))
                .toList(),
          );
    }
  }

  Future<void> createRequest(BloodRequestModel request) async {
    if (_useMock) {
      _mockDb.requests.add(
        MockBloodRequest(
          id: request.id,
          requesterUid: request.requesterUid,
          requesterName: request.requesterName,
          bloodGroup: request.bloodGroup,
          unitsRequired: request.unitsRequired,
          hospitalName: request.hospitalName,
          hospitalAddress: request.hospitalAddress,
          hospitalLocation: LatLng(request.latitude, request.longitude),
          notes: request.notes,
          createdAt: request.createdAt,
          status: request.status,
        ),
      );
      _refreshMockStreams();
    } else {
      await _firestore
          .collection('requests')
          .doc(request.id)
          .set(request.toMap());
    }
  }

  Future<void> updateRequest(BloodRequestModel request) async {
    if (_useMock) {
      final idx = _mockDb.requests.indexWhere((r) => r.id == request.id);
      if (idx != -1) {
        _mockDb.requests[idx] = MockBloodRequest(
          id: request.id,
          requesterUid: request.requesterUid,
          requesterName: request.requesterName,
          bloodGroup: request.bloodGroup,
          unitsRequired: request.unitsRequired,
          hospitalName: request.hospitalName,
          hospitalAddress: request.hospitalAddress,
          hospitalLocation: LatLng(request.latitude, request.longitude),
          notes: request.notes,
          createdAt: request.createdAt,
          status: request.status,
          acceptedByUid: request.acceptedByUid,
          acceptedByName: request.acceptedByName,
        );
        _refreshMockStreams();
      }
    } else {
      await _firestore
          .collection('requests')
          .doc(request.id)
          .update(request.toMap());
    }
  }

  Future<void> deleteRequest(String requestId) async {
    if (_useMock) {
      _mockDb.requests.removeWhere((r) => r.id == requestId);
      _refreshMockStreams();
    } else {
      await _firestore.collection('requests').doc(requestId).delete();
    }
  }

  // --- HOSPITAL OPERATIONS ---

  Stream<List<HospitalModel>> getHospitalsStream() {
    if (_useMock) {
      return _hospitalsController.stream;
    } else {
      return _firestore
          .collection('hospitals')
          .snapshots()
          .map(
            (snapshot) => snapshot.docs
                .map((doc) => HospitalModel.fromMap(doc.data()))
                .toList(),
          );
    }
  }

  Future<void> updateHospital(HospitalModel hospital) async {
    if (_useMock) {
      _mockDb.hospitals.removeWhere((h) => h.id == hospital.id);
      _mockDb.hospitals.add(
        MockHospital(
          id: hospital.id,
          name: hospital.name,
          address: hospital.address,
          location: LatLng(hospital.latitude, hospital.longitude),
          contactNumber: hospital.contactNumber,
          isVerified: hospital.isVerified,
          bloodStock: hospital.bloodStock,
        ),
      );
      _refreshMockStreams();
    } else {
      await _firestore
          .collection('hospitals')
          .doc(hospital.id)
          .set(hospital.toMap());
    }
  }

  // --- DONATION HISTORY OPERATIONS ---

  Stream<List<DonationModel>> getDonationHistory(String uid) {
    if (_useMock) {
      final list = _mockDb.donations
          .where((d) => d.donorUid == uid)
          .map(
            (d) => DonationModel(
              id: d.id,
              donorUid: d.donorUid,
              recipientName: d.recipientName,
              hospitalName: d.hospitalName,
              date: d.date,
              units: d.units,
              status: d.status,
            ),
          )
          .toList();
      return Stream.value(list);
    } else {
      return _firestore
          .collection('donations')
          .where('donorUid', isEqualTo: uid)
          .orderBy('date', descending: true)
          .snapshots()
          .map(
            (snapshot) => snapshot.docs
                .map((doc) => DonationModel.fromMap(doc.data()))
                .toList(),
          );
    }
  }

  Future<void> addDonation(DonationModel donation) async {
    if (_useMock) {
      _mockDb.donations.add(
        MockDonation(
          id: donation.id,
          donorUid: donation.donorUid,
          recipientName: donation.recipientName,
          hospitalName: donation.hospitalName,
          date: donation.date,
          units: donation.units,
          status: donation.status,
        ),
      );
      // Also update user's last donation date
      final idx = _mockDb.users.indexWhere((u) => u.uid == donation.donorUid);
      if (idx != -1) {
        _mockDb.users[idx].lastDonationDate = donation.date;
      }
      _refreshMockStreams();
    } else {
      await _firestore
          .collection('donations')
          .doc(donation.id)
          .set(donation.toMap());
      await _firestore.collection('users').doc(donation.donorUid).update({
        'lastDonationDate': Timestamp.fromDate(donation.date),
      });
    }
  }

  // --- ANNOUNCEMENT OPERATIONS ---

  Stream<List<AnnouncementModel>> getAnnouncementsStream() {
    if (_useMock) {
      return _announcementsController.stream;
    } else {
      return _firestore
          .collection('announcements')
          .orderBy('createdAt', descending: true)
          .snapshots()
          .map(
            (snapshot) => snapshot.docs
                .map((doc) => AnnouncementModel.fromMap(doc.data()))
                .toList(),
          );
    }
  }

  Future<void> createAnnouncement(AnnouncementModel announcement) async {
    if (_useMock) {
      _mockDb.announcements.add(
        MockAnnouncement(
          id: announcement.id,
          title: announcement.title,
          content: announcement.content,
          createdAt: announcement.createdAt,
          urgency: announcement.urgency,
        ),
      );
      _refreshMockStreams();
    } else {
      await _firestore
          .collection('announcements')
          .doc(announcement.id)
          .set(announcement.toMap());
    }
  }
}

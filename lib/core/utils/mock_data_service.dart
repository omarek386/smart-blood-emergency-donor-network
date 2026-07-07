import 'package:latlong2/latlong.dart';

class MockUser {
  String uid;
  String name;
  String email;
  String bloodGroup;
  int age;
  String gender;
  String city;
  LatLng location;
  String contactNumber;
  DateTime? lastDonationDate;
  bool isAvailable;
  bool medicalEligible;
  String role; // 'user', 'donor', 'admin'
  List<String> savedHospitals; // IDs

  MockUser({
    required this.uid,
    required this.name,
    required this.email,
    required this.bloodGroup,
    required this.age,
    required this.gender,
    required this.city,
    required this.location,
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
}

class MockBloodRequest {
  String id;
  String requesterUid;
  String requesterName;
  String bloodGroup;
  int unitsRequired;
  String hospitalName;
  String hospitalAddress;
  LatLng hospitalLocation;
  String notes;
  DateTime createdAt;
  String status; // 'active', 'accepted', 'completed', 'cancelled'
  String? acceptedByUid;
  String? acceptedByName;

  MockBloodRequest({
    required this.id,
    required this.requesterUid,
    required this.requesterName,
    required this.bloodGroup,
    required this.unitsRequired,
    required this.hospitalName,
    required this.hospitalAddress,
    required this.hospitalLocation,
    required this.notes,
    required this.createdAt,
    required this.status,
    this.acceptedByUid,
    this.acceptedByName,
  });
}

class MockHospital {
  String id;
  String name;
  String address;
  LatLng location;
  String contactNumber;
  bool isVerified;
  Map<String, int> bloodStock; // e.g. {'A+': 5, 'O-': 2}

  MockHospital({
    required this.id,
    required this.name,
    required this.address,
    required this.location,
    required this.contactNumber,
    required this.isVerified,
    required this.bloodStock,
  });
}

class MockDonation {
  String id;
  String donorUid;
  String recipientName;
  String hospitalName;
  DateTime date;
  int units;
  String status; // 'completed'

  MockDonation({
    required this.id,
    required this.donorUid,
    required this.recipientName,
    required this.hospitalName,
    required this.date,
    required this.units,
    required this.status,
  });
}

class MockAnnouncement {
  String id;
  String title;
  String content;
  DateTime createdAt;
  String urgency; // 'normal', 'high', 'critical'

  MockAnnouncement({
    required this.id,
    required this.title,
    required this.content,
    required this.createdAt,
    required this.urgency,
  });
}

class MockNotification {
  String id;
  String title;
  String message;
  DateTime createdAt;
  bool isRead;

  MockNotification({
    required this.id,
    required this.title,
    required this.message,
    required this.createdAt,
    this.isRead = false,
  });
}

class MockDataService {
  static final MockDataService _instance = MockDataService._internal();
  factory MockDataService() => _instance;

  MockDataService._internal() {
    _initData();
  }

  final List<MockUser> users = [];
  final List<MockBloodRequest> requests = [];
  final List<MockHospital> hospitals = [];
  final List<MockDonation> donations = [];
  final List<MockAnnouncement> announcements = [];
  final List<MockNotification> notifications = [];

  void _initData() {
    // 1. Initialize Users
    users.addAll([
      MockUser(
        uid: 'user_1',
        name: 'Ahmad Rafiq',
        email: 'ahmad@example.com',
        bloodGroup: 'A+',
        age: 26,
        gender: 'Male',
        city: 'Amman',
        location: LatLng(31.9539, 35.9106),
        contactNumber: '+962 79 123 4567',
        lastDonationDate: DateTime.now().subtract(const Duration(days: 45)),
        isAvailable: true,
        medicalEligible: true,
        role: 'donor',
      ),
      MockUser(
        uid: 'user_2',
        name: 'Sarah Dawoud',
        email: 'sarah@example.com',
        bloodGroup: 'O-',
        age: 24,
        gender: 'Female',
        city: 'Zarqa',
        location: LatLng(32.0608, 36.0942),
        contactNumber: '+962 78 987 6543',
        lastDonationDate: DateTime.now().subtract(const Duration(days: 120)),
        isAvailable: true,
        medicalEligible: true,
        role: 'donor',
        savedHospitals: ['hosp_1'],
      ),
      MockUser(
        uid: 'user_3',
        name: 'Omar Khateeb',
        email: 'omar@example.com',
        bloodGroup: 'B+',
        age: 31,
        gender: 'Male',
        city: 'Amman',
        location: LatLng(31.9862, 35.8376),
        contactNumber: '+962 77 555 4433',
        lastDonationDate: null,
        isAvailable: false,
        medicalEligible: true,
        role: 'user',
      ),
      MockUser(
        uid: 'admin_1',
        name: 'Teyzix Administrator',
        email: 'admin@teyzix.com',
        bloodGroup: 'AB+',
        age: 35,
        gender: 'Male',
        city: 'Amman',
        location: LatLng(31.9631, 35.9303),
        contactNumber: '+962 79 000 0000',
        lastDonationDate: DateTime.now().subtract(const Duration(days: 10)),
        isAvailable: true,
        medicalEligible: true,
        role: 'admin',
      ),
    ]);

    // 2. Initialize Hospitals
    hospitals.addAll([
      MockHospital(
        id: 'hosp_1',
        name: 'Jordan University Hospital',
        address: 'Queen Rania St, Amman',
        location: LatLng(32.0152, 35.8741),
        contactNumber: '+962 6 535 3555',
        isVerified: true,
        bloodStock: {
          'A+': 12,
          'A-': 4,
          'B+': 8,
          'B-': 2,
          'O+': 20,
          'O-': 8,
          'AB+': 5,
          'AB-': 1,
        },
      ),
      MockHospital(
        id: 'hosp_2',
        name: 'Al-Khalidi Medical Center',
        address: 'Ibn Khaldoun St, Amman',
        location: LatLng(31.9610, 35.9080),
        contactNumber: '+962 6 464 4281',
        isVerified: true,
        bloodStock: {'A+': 5, 'A-': 1, 'B+': 3, 'O+': 15, 'O-': 3},
      ),
      MockHospital(
        id: 'hosp_3',
        name: 'Zarqa Specialty Hospital',
        address: 'Army St, Zarqa',
        location: LatLng(32.0620, 36.1010),
        contactNumber: '+962 5 393 2111',
        isVerified: false,
        bloodStock: {'B+': 4, 'O+': 10, 'A+': 6},
      ),
    ]);

    // 3. Initialize Emergency Blood Requests
    requests.addAll([
      MockBloodRequest(
        id: 'req_1',
        requesterUid: 'user_3',
        requesterName: 'Omar Khateeb',
        bloodGroup: 'O-',
        unitsRequired: 3,
        hospitalName: 'Al-Khalidi Medical Center',
        hospitalAddress: 'Ibn Khaldoun St, Amman',
        hospitalLocation: LatLng(31.9610, 35.9080),
        notes: 'Urgent bypass surgery. Patient is in critical condition.',
        createdAt: DateTime.now().subtract(const Duration(hours: 4)),
        status: 'active',
      ),
      MockBloodRequest(
        id: 'req_2',
        requesterUid: 'user_1',
        requesterName: 'Ahmad Rafiq',
        bloodGroup: 'A+',
        unitsRequired: 2,
        hospitalName: 'Jordan University Hospital',
        hospitalAddress: 'Queen Rania St, Amman',
        hospitalLocation: LatLng(32.0152, 35.8741),
        notes: 'Thalassemia patient regular transfusion required by tomorrow.',
        createdAt: DateTime.now().subtract(const Duration(days: 1)),
        status: 'completed',
        acceptedByUid: 'user_2',
        acceptedByName: 'Sarah Dawoud',
      ),
    ]);

    // 4. Initialize Donations
    donations.addAll([
      MockDonation(
        id: 'don_1',
        donorUid: 'user_1',
        recipientName: 'Ali Jaber',
        hospitalName: 'Jordan University Hospital',
        date: DateTime.now().subtract(const Duration(days: 45)),
        units: 1,
        status: 'completed',
      ),
      MockDonation(
        id: 'don_2',
        donorUid: 'user_2',
        recipientName: 'Lina Masri',
        hospitalName: 'Al-Khalidi Medical Center',
        date: DateTime.now().subtract(const Duration(days: 120)),
        units: 1,
        status: 'completed',
      ),
    ]);

    // 5. Initialize Announcements
    announcements.addAll([
      MockAnnouncement(
        id: 'ann_1',
        title: 'Urgent Call for O- Donors',
        content:
            'There is an acute shortage of O- blood type across major hospitals in Amman. Please donate if you are eligible.',
        createdAt: DateTime.now().subtract(const Duration(hours: 8)),
        urgency: 'critical',
      ),
      MockAnnouncement(
        id: 'ann_2',
        title: 'World Blood Donor Day Campaign',
        content:
            'Join us this Saturday at the Amman Municipality grounds for our annual blood donation camp. Special gifts for contributors!',
        createdAt: DateTime.now().subtract(const Duration(days: 3)),
        urgency: 'normal',
      ),
    ]);

    // 6. Initialize Notifications
    notifications.addAll([
      MockNotification(
        id: 'not_1',
        title: 'Urgent Request Nearby',
        message: 'A patient at Al-Khalidi Medical Center needs O- blood.',
        createdAt: DateTime.now().subtract(const Duration(hours: 4)),
      ),
      MockNotification(
        id: 'not_2',
        title: 'Donation Successful',
        message: 'Thank you for your donation at Jordan University Hospital.',
        createdAt: DateTime.now().subtract(const Duration(days: 45)),
        isRead: true,
      ),
    ]);
  }
}

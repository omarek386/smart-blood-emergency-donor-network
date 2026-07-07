import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/models/user_model.dart';
import '../../../../core/services/database_service.dart';

enum AuthStatus { uninitialized, authenticated, authenticating, unauthenticated }

class AuthProvider extends ChangeNotifier {
  UserModel? _currentUser;
  AuthStatus _status = AuthStatus.uninitialized;
  String? _errorMessage;

  UserModel? get currentUser => _currentUser;
  AuthStatus get status => _status;
  String? get errorMessage => _errorMessage;

  final FirebaseAuth? _firebaseAuth = FirebaseAuth.instance;
  final DatabaseService _dbService = DatabaseService();

  AuthProvider() {
    _initAuth();
  }

  Future<void> _initAuth() async {
    final prefs = await SharedPreferences.getInstance();
    final useMock = prefs.getBool('use_mock_db') ?? true;

    if (useMock) {
      final savedUid = prefs.getString('saved_uid');
      if (savedUid != null) {
        _currentUser = await _dbService.getUser(savedUid);
        if (_currentUser != null) {
          _status = AuthStatus.authenticated;
        } else {
          _status = AuthStatus.unauthenticated;
        }
      } else {
        _status = AuthStatus.unauthenticated;
      }
    } else {
      _firebaseAuth?.authStateChanges().listen((User? firebaseUser) async {
        if (firebaseUser == null) {
          _currentUser = null;
          _status = AuthStatus.unauthenticated;
        } else {
          _currentUser = await _dbService.getUser(firebaseUser.uid);
          if (_currentUser == null) {
            // Document might not exist yet, create default user
            _currentUser = UserModel(
              uid: firebaseUser.uid,
              name: firebaseUser.displayName ?? 'New User',
              email: firebaseUser.email ?? '',
              bloodGroup: 'O+',
              age: 25,
              gender: 'Male',
              city: 'Amman',
              latitude: 31.9539,
              longitude: 35.9106,
              contactNumber: '',
              isAvailable: false,
              medicalEligible: true,
              role: 'user',
            );
            await _dbService.createUser(_currentUser!);
          }
          _status = AuthStatus.authenticated;
        }
        notifyListeners();
      });
      return;
    }
    notifyListeners();
  }

  Future<bool> signIn(String email, String password) async {
    _status = AuthStatus.authenticating;
    _errorMessage = null;
    notifyListeners();

    try {
      if (_dbService.useMock) {
        // Simple mock authentication
        final allUsers = await _dbService.getAllUsers();
        final matches = allUsers.where((u) => u.email.toLowerCase() == email.trim().toLowerCase());
        
        if (matches.isEmpty) {
          throw Exception('User not found. Try ahmad@example.com or sarah@example.com');
        }
        
        _currentUser = matches.first;
        _status = AuthStatus.authenticated;
        
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('saved_uid', _currentUser!.uid);
        
        notifyListeners();
        return true;
      } else {
        final result = await _firebaseAuth?.signInWithEmailAndPassword(
          email: email.trim(),
          password: password,
        );
        return result != null;
      }
    } catch (e) {
      _status = AuthStatus.unauthenticated;
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  Future<bool> register({
    required String name,
    required String email,
    required String password,
    required String bloodGroup,
    required int age,
    required String gender,
    required String city,
    required double latitude,
    required double longitude,
    required String contactNumber,
    required bool isDonor,
  }) async {
    _status = AuthStatus.authenticating;
    _errorMessage = null;
    notifyListeners();

    try {
      if (_dbService.useMock) {
        final allUsers = await _dbService.getAllUsers();
        if (allUsers.any((u) => u.email.toLowerCase() == email.trim().toLowerCase())) {
          throw Exception('Email already in use.');
        }

        final newUid = 'user_${DateTime.now().millisecondsSinceEpoch}';
        _currentUser = UserModel(
          uid: newUid,
          name: name.trim(),
          email: email.trim().toLowerCase(),
          bloodGroup: bloodGroup,
          age: age,
          gender: gender,
          city: city,
          latitude: latitude,
          longitude: longitude,
          contactNumber: contactNumber,
          isAvailable: isDonor,
          medicalEligible: true,
          role: isDonor ? 'donor' : 'user',
        );

        await _dbService.createUser(_currentUser!);
        
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('saved_uid', newUid);
        
        _status = AuthStatus.authenticated;
        notifyListeners();
        return true;
      } else {
        final credential = await _firebaseAuth?.createUserWithEmailAndPassword(
          email: email.trim(),
          password: password,
        );
        
        if (credential != null && credential.user != null) {
          _currentUser = UserModel(
            uid: credential.user!.uid,
            name: name.trim(),
            email: email.trim().toLowerCase(),
            bloodGroup: bloodGroup,
            age: age,
            gender: gender,
            city: city,
            latitude: latitude,
            longitude: longitude,
            contactNumber: contactNumber,
            isAvailable: isDonor,
            medicalEligible: true,
            role: isDonor ? 'donor' : 'user',
          );
          await _dbService.createUser(_currentUser!);
          _status = AuthStatus.authenticated;
          notifyListeners();
          return true;
        }
        return false;
      }
    } catch (e) {
      _status = AuthStatus.unauthenticated;
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  Future<void> signOut() async {
    _status = AuthStatus.authenticating;
    notifyListeners();

    if (_dbService.useMock) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('saved_uid');
      _currentUser = null;
      _status = AuthStatus.unauthenticated;
    } else {
      await _firebaseAuth?.signOut();
    }
    notifyListeners();
  }

  Future<bool> resetPassword(String email) async {
    _errorMessage = null;
    try {
      if (_dbService.useMock) {
        final allUsers = await _dbService.getAllUsers();
        if (!allUsers.any((u) => u.email.toLowerCase() == email.trim().toLowerCase())) {
          throw Exception('No account registered with this email.');
        }
        return true; // Simulate success
      } else {
        await _firebaseAuth?.sendPasswordResetEmail(email: email.trim());
        return true;
      }
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  Future<void> updateProfile(UserModel updatedUser) async {
    _currentUser = updatedUser;
    await _dbService.updateUser(updatedUser);
    notifyListeners();
  }

  Future<void> updateAvailability(bool isAvailable) async {
    if (_currentUser == null) return;
    _currentUser = _currentUser!.copyWith(
      isAvailable: isAvailable,
      role: isAvailable ? 'donor' : 'user',
    );
    await _dbService.updateUser(_currentUser!);
    notifyListeners();
  }

  Future<void> toggleSavedHospital(String hospitalId) async {
    if (_currentUser == null) return;
    List<String> list = List.from(_currentUser!.savedHospitals);
    if (list.contains(hospitalId)) {
      list.remove(hospitalId);
    } else {
      list.add(hospitalId);
    }
    _currentUser = _currentUser!.copyWith(savedHospitals: list);
    await _dbService.updateUser(_currentUser!);
    notifyListeners();
  }
}

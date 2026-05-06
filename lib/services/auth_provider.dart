import 'dart:io';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/doctor_model.dart';
import '../models/patient_model.dart';
import '../services/auth_service.dart';
import '../utils/app_theme.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();

  User? _user;
  String? _role;
  DoctorModel? _doctorProfile;
  PatientModel? _patientProfile;
  bool _isLoading = false;
  String? _error;

  User? get user => _user;
  String? get role => _role;
  DoctorModel? get doctorProfile => _doctorProfile;
  PatientModel? get patientProfile => _patientProfile;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isLoggedIn => _user != null;
  bool get isDoctor => _role == AppConstants.roleDoctor;
  bool get isPatient => _role == AppConstants.rolePatient;

  String get displayName {
    if (isDoctor) return _doctorProfile?.name ?? _user?.email ?? 'Doctor';
    return _patientProfile?.name ?? _user?.email ?? 'Patient';
  }

  String? get photoUrl {
    if (isDoctor) return _doctorProfile?.photoUrl;
    return _patientProfile?.photoUrl;
  }

  AuthProvider() {
    _init();
  }

  void _init() {
    _authService.authStateChanges.listen((user) async {
      _user = user;
      if (user != null) {
        await _loadUserProfile(user.uid);
      } else {
        _role = null;
        _doctorProfile = null;
        _patientProfile = null;
      }
      notifyListeners();
    });
  }

  Future<void> _loadUserProfile(String uid) async {
    _role = await _authService.getUserRole(uid);
    if (_role == AppConstants.roleDoctor) {
      _doctorProfile = await _authService.getDoctorProfile(uid);
    } else {
      _patientProfile = await _authService.getPatientProfile(uid);
    }
    notifyListeners();
  }

  Future<bool> registerDoctor({
    required String email,
    required String password,
    required String name,
    required String specialization,
    String? phone,
    String? hospital,
    int yearsExperience = 0,
    double consultationFee = 500.0,
  }) async {
    _setLoading(true);
    try {
      await _authService.registerDoctor(
        email: email,
        password: password,
        name: name,
        specialization: specialization,
        phone: phone,
        hospital: hospital,
        yearsExperience: yearsExperience,
        consultationFee: consultationFee,
      );
      _error = null;
      return true;
    } on FirebaseAuthException catch (e) {
      _error = _getErrorMessage(e.code);
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> registerPatient({
    required String email,
    required String password,
    required String name,
    String? phone,
    int? age,
    String? gender,
    String? bloodGroup,
  }) async {
    _setLoading(true);
    try {
      await _authService.registerPatient(
        email: email,
        password: password,
        name: name,
        phone: phone,
        age: age,
        gender: gender,
        bloodGroup: bloodGroup,
      );
      _error = null;
      return true;
    } on FirebaseAuthException catch (e) {
      _error = _getErrorMessage(e.code);
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> signIn({
    required String email,
    required String password,
  }) async {
    _setLoading(true);
    try {
      final userCredential = await _authService.signIn(email: email, password: password);
      if (userCredential.user != null) {
        await _loadUserProfile(userCredential.user!.uid);
      }
      _error = null;
      return true;
    } on FirebaseAuthException catch (e) {
      _error = _getErrorMessage(e.code);
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> signInWithGoogle({required String role}) async {
    _setLoading(true);
    try {
      final result = await _authService.signInWithGoogle(role: role);
      if (result != null && result.user != null) {
        await _loadUserProfile(result.user!.uid);
      }
      _error = null;
      return result != null;
    } catch (e) {
      _error = 'Google sign in failed. Please try again.';
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> signOut() async {
    await _authService.signOut();
    _user = null;
    _role = null;
    _doctorProfile = null;
    _patientProfile = null;
    notifyListeners();
  }

  Future<bool> uploadProfilePhoto(File imageFile) async {
    if (_user == null) return false;
    _setLoading(true);
    try {
      final url = await _authService.uploadProfilePhoto(_user!.uid, imageFile);
      if (url != null) {
        await _loadUserProfile(_user!.uid);
        return true;
      }
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> updateDoctorProfile(DoctorModel doctor) async {
    _setLoading(true);
    try {
      await _authService.updateDoctorProfile(doctor);
      _doctorProfile = doctor;
      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Failed to update profile';
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> updatePatientProfile(PatientModel patient) async {
    _setLoading(true);
    try {
      await _authService.updatePatientProfile(patient);
      _patientProfile = patient;
      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Failed to update profile';
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> resetPassword(String email) async {
    _setLoading(true);
    try {
      await _authService.resetPassword(email);
      return true;
    } catch (e) {
      _error = 'Failed to send reset email';
      return false;
    } finally {
      _setLoading(false);
    }
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  String _getErrorMessage(String code) {
    switch (code) {
      case 'user-not-found':
        return 'No user found with this email address.';
      case 'wrong-password':
        return 'Incorrect password. Please try again.';
      case 'email-already-in-use':
        return 'This email address is already registered.';
      case 'weak-password':
        return 'Password must be at least 6 characters.';
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'too-many-requests':
        return 'Too many failed attempts. Please try again later.';
      default:
        return 'An error occurred. Please try again.';
    }
  }
}

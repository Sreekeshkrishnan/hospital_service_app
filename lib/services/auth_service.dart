import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../models/doctor_model.dart';
import '../models/patient_model.dart';
import '../utils/app_theme.dart';
import 'cloudinary_service.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn();

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // ─── Get current user role ────────────────────────────────────────────────
  Future<String?> getUserRole(String uid) async {
    try {
      final doc = await _db
          .collection(AppConstants.usersCollection)
          .doc(uid)
          .get();
      if (doc.exists) {
        return doc.data()?['role'] as String?;
      }
      return null;
    } catch (e) {
      debugPrint('getUserRole error: $e');
      return null;
    }
  }

  // ─── Get Doctor Profile ───────────────────────────────────────────────────
  Future<DoctorModel?> getDoctorProfile(String uid) async {
    try {
      final doc = await _db
          .collection(AppConstants.doctorsCollection)
          .doc(uid)
          .get();
      if (doc.exists) return DoctorModel.fromMap(doc.data()!);
      return null;
    } catch (e) {
      debugPrint('getDoctorProfile error: $e');
      return null;
    }
  }

  // ─── Get Patient Profile ──────────────────────────────────────────────────
  Future<PatientModel?> getPatientProfile(String uid) async {
    try {
      final doc = await _db
          .collection(AppConstants.patientsCollection)
          .doc(uid)
          .get();
      if (doc.exists) return PatientModel.fromMap(doc.data()!);
      return null;
    } catch (e) {
      debugPrint('getPatientProfile error: $e');
      return null;
    }
  }

  // ─── Email Sign In ────────────────────────────────────────────────────────
  Future<UserCredential> signIn({
    required String email,
    required String password,
  }) {
    return _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
  }

  // ─── Register Doctor ──────────────────────────────────────────────────────
  Future<void> registerDoctor({
    required String email,
    required String password,
    required String name,
    required String specialization,
    String? phone,
    String? hospital,
    int yearsExperience = 0,
    double consultationFee = 500.0,
  }) async {
    final UserCredential result = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    final User? user = result.user;

    if (user != null) {
      debugPrint('Doctor registered: ${user.uid}');

      final DoctorModel doctor = DoctorModel(
        uid: user.uid,
        email: email,
        name: name,
        specialization: specialization,
        phone: phone,
        hospital: hospital,
        yearsExperience: yearsExperience,
        consultationFee: consultationFee,
        availableDays: ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday'],
        availableSlots: {
          'Monday':    ['09:00 AM', '10:00 AM', '11:00 AM', '02:00 PM', '03:00 PM', '04:00 PM'],
          'Tuesday':   ['09:00 AM', '10:00 AM', '11:00 AM', '02:00 PM', '03:00 PM', '04:00 PM'],
          'Wednesday': ['09:00 AM', '10:00 AM', '11:00 AM', '02:00 PM', '03:00 PM', '04:00 PM'],
          'Thursday':  ['09:00 AM', '10:00 AM', '11:00 AM', '02:00 PM', '03:00 PM', '04:00 PM'],
          'Friday':    ['09:00 AM', '10:00 AM', '11:00 AM', '02:00 PM', '03:00 PM'],
        },
        createdAt: DateTime.now(),
      );

      await _db.collection(AppConstants.usersCollection).doc(user.uid).set({
        'uid': user.uid,
        'email': email,
        'role': AppConstants.roleDoctor,
      });
      debugPrint('Doctor user doc saved');

      await _db
          .collection(AppConstants.doctorsCollection)
          .doc(user.uid)
          .set(doctor.toMap());
      debugPrint('Doctor profile saved');
    }
  }

  // ─── Register Patient ─────────────────────────────────────────────────────
  Future<void> registerPatient({
    required String email,
    required String password,
    required String name,
    String? phone,
    int? age,
    String? gender,
    String? bloodGroup,
  }) async {
    final UserCredential result = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    final User? user = result.user;

    if (user != null) {
      debugPrint('Patient registered: ${user.uid}');

      final PatientModel patient = PatientModel(
        uid: user.uid,
        email: email,
        name: name,
        phone: phone,
        age: age,
        gender: gender,
        bloodGroup: bloodGroup,
        createdAt: DateTime.now(),
      );

      await _db.collection(AppConstants.usersCollection).doc(user.uid).set({
        'uid': user.uid,
        'email': email,
        'role': AppConstants.rolePatient,
      });
      debugPrint('Patient user doc saved');

      await _db
          .collection(AppConstants.patientsCollection)
          .doc(user.uid)
          .set(patient.toMap());
      debugPrint('Patient profile saved');
    }
  }

  // ─── Google Sign In ───────────────────────────────────────────────────────
  Future<UserCredential?> signInWithGoogle({required String role}) async {
    try {
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) return null;

      final GoogleSignInAuthentication googleAuth =
      await googleUser.authentication;

      final AuthCredential oauthCredential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      final UserCredential userCredential =
      await _auth.signInWithCredential(oauthCredential);
      final User? user = userCredential.user;

      if (user != null &&
          (userCredential.additionalUserInfo?.isNewUser ?? false)) {
        await _db.collection(AppConstants.usersCollection).doc(user.uid).set({
          'uid': user.uid,
          'email': user.email,
          'role': role,
        });

        if (role == AppConstants.roleDoctor) {
          final DoctorModel doctor = DoctorModel(
            uid: user.uid,
            email: user.email ?? '',
            name: user.displayName ?? '',
            specialization: 'General Physician',
            photoUrl: user.photoURL,
            availableDays: ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday'],
            availableSlots: {
              'Monday':    ['09:00 AM', '10:00 AM', '11:00 AM', '02:00 PM', '03:00 PM', '04:00 PM'],
              'Tuesday':   ['09:00 AM', '10:00 AM', '11:00 AM', '02:00 PM', '03:00 PM', '04:00 PM'],
              'Wednesday': ['09:00 AM', '10:00 AM', '11:00 AM', '02:00 PM', '03:00 PM', '04:00 PM'],
              'Thursday':  ['09:00 AM', '10:00 AM', '11:00 AM', '02:00 PM', '03:00 PM', '04:00 PM'],
              'Friday':    ['09:00 AM', '10:00 AM', '11:00 AM', '02:00 PM', '03:00 PM'],
            },
            createdAt: DateTime.now(),
          );
          await _db
              .collection(AppConstants.doctorsCollection)
              .doc(user.uid)
              .set(doctor.toMap());
        } else {
          final PatientModel patient = PatientModel(
            uid: user.uid,
            email: user.email ?? '',
            name: user.displayName ?? '',
            photoUrl: user.photoURL,
            createdAt: DateTime.now(),
          );
          await _db
              .collection(AppConstants.patientsCollection)
              .doc(user.uid)
              .set(patient.toMap());
        }
      }

      return userCredential;
    } catch (e) {
      debugPrint('signInWithGoogle error: $e');
      return null;
    }
  }

  // ─── Sign Out ─────────────────────────────────────────────────────────────
  Future<void> signOut() async {
    try {
      await _googleSignIn.signOut();
    } catch (_) {}
    await _auth.signOut();
  }

  // ─── Upload Profile Photo (Cloudinary) ───────────────────────────────────
  Future<String?> uploadProfilePhoto(String uid, File imageFile) async {
    try {
      // Upload to Cloudinary
      final String? url = await CloudinaryService.uploadImage(
        imageFile,
        'profile_photos',
      );

      if (url == null) {
        debugPrint('Cloudinary upload returned null');
        return null;
      }

      debugPrint('Photo uploaded to Cloudinary: $url');

      // Save URL to Firestore
      final String? role = await getUserRole(uid);
      if (role == AppConstants.roleDoctor) {
        await _db
            .collection(AppConstants.doctorsCollection)
            .doc(uid)
            .update({'photoUrl': url});
      } else if (role == AppConstants.rolePatient) {
        await _db
            .collection(AppConstants.patientsCollection)
            .doc(uid)
            .update({'photoUrl': url});
      }

      debugPrint('Photo URL saved to Firestore');
      return url;
    } catch (e) {
      debugPrint('uploadProfilePhoto error: $e');
      return null;
    }
  }

  // ─── Update Doctor Profile ────────────────────────────────────────────────
  Future<void> updateDoctorProfile(DoctorModel doctor) async {
    try {
      await _db
          .collection(AppConstants.doctorsCollection)
          .doc(doctor.uid)
          .update(doctor.toMap());
    } catch (e) {
      debugPrint('updateDoctorProfile error: $e');
      rethrow;
    }
  }

  // ─── Update Patient Profile ───────────────────────────────────────────────
  Future<void> updatePatientProfile(PatientModel patient) async {
    try {
      await _db
          .collection(AppConstants.patientsCollection)
          .doc(patient.uid)
          .update(patient.toMap());
    } catch (e) {
      debugPrint('updatePatientProfile error: $e');
      rethrow;
    }
  }

  // ─── Reset Password ───────────────────────────────────────────────────────
  Future<void> resetPassword(String email) {
    return _auth.sendPasswordResetEmail(email: email);
  }
}
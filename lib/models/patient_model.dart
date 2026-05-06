import 'package:cloud_firestore/cloud_firestore.dart';

class PatientModel {
  final String uid;
  final String email;
  final String name;
  final String? photoUrl;
  final String? phone;
  final String? bloodGroup;
  final int? age;
  final String? gender;
  final String? address;
  final List<String> medicalHistory;
  final List<String> allergies;
  final DateTime? createdAt;

  PatientModel({
    required this.uid,
    required this.email,
    required this.name,
    this.photoUrl,
    this.phone,
    this.bloodGroup,
    this.age,
    this.gender,
    this.address,
    this.medicalHistory = const [],
    this.allergies = const [],
    this.createdAt,
  });

  factory PatientModel.fromMap(Map<String, dynamic> map) {
    return PatientModel(
      uid: map['uid'] ?? '',
      email: map['email'] ?? '',
      name: map['name'] ?? '',
      photoUrl: map['photoUrl'],
      phone: map['phone'],
      bloodGroup: map['bloodGroup'],
      age: map['age'],
      gender: map['gender'],
      address: map['address'],
      medicalHistory: List<String>.from(map['medicalHistory'] ?? []),
      allergies: List<String>.from(map['allergies'] ?? []),
      createdAt: map['createdAt'] != null
          ? (map['createdAt'] as Timestamp).toDate()
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'email': email,
      'name': name,
      'photoUrl': photoUrl,
      'phone': phone,
      'bloodGroup': bloodGroup,
      'age': age,
      'gender': gender,
      'address': address,
      'medicalHistory': medicalHistory,
      'allergies': allergies,
      'role': 'patient',
      'createdAt': createdAt != null
          ? Timestamp.fromDate(createdAt!)
          : FieldValue.serverTimestamp(),
    };
  }

  PatientModel copyWith({
    String? uid,
    String? email,
    String? name,
    String? photoUrl,
    String? phone,
    String? bloodGroup,
    int? age,
    String? gender,
    String? address,
    List<String>? medicalHistory,
    List<String>? allergies,
    DateTime? createdAt,
  }) {
    return PatientModel(
      uid: uid ?? this.uid,
      email: email ?? this.email,
      name: name ?? this.name,
      photoUrl: photoUrl ?? this.photoUrl,
      phone: phone ?? this.phone,
      bloodGroup: bloodGroup ?? this.bloodGroup,
      age: age ?? this.age,
      gender: gender ?? this.gender,
      address: address ?? this.address,
      medicalHistory: medicalHistory ?? this.medicalHistory,
      allergies: allergies ?? this.allergies,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

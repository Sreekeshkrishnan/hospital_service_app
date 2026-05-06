import 'package:cloud_firestore/cloud_firestore.dart';

class DoctorModel {
  final String uid;
  final String email;
  final String name;
  final String specialization;
  final String? photoUrl;
  final String? phone;
  final String? bio;
  final double rating;
  final int totalPatients;
  final int yearsExperience;
  final String? hospital;
  final double consultationFee;
  final List<String> availableDays;
  final Map<String, List<String>> availableSlots; // day -> list of time slots
  final bool isAvailable;
  final DateTime? createdAt;

  DoctorModel({
    required this.uid,
    required this.email,
    required this.name,
    required this.specialization,
    this.photoUrl,
    this.phone,
    this.bio,
    this.rating = 0.0,
    this.totalPatients = 0,
    this.yearsExperience = 0,
    this.hospital,
    this.consultationFee = 500.0,
    this.availableDays = const [],
    this.availableSlots = const {},
    this.isAvailable = true,
    this.createdAt,
  });

  factory DoctorModel.fromMap(Map<String, dynamic> map) {
    return DoctorModel(
      uid: map['uid'] ?? '',
      email: map['email'] ?? '',
      name: map['name'] ?? '',
      specialization: map['specialization'] ?? '',
      photoUrl: map['photoUrl'],
      phone: map['phone'],
      bio: map['bio'],
      rating: (map['rating'] ?? 0.0).toDouble(),
      totalPatients: map['totalPatients'] ?? 0,
      yearsExperience: map['yearsExperience'] ?? 0,
      hospital: map['hospital'],
      consultationFee: (map['consultationFee'] ?? 500.0).toDouble(),
      availableDays: List<String>.from(map['availableDays'] ?? []),
      availableSlots: Map<String, List<String>>.from(
        (map['availableSlots'] ?? {}).map(
          (key, value) => MapEntry(key, List<String>.from(value)),
        ),
      ),
      isAvailable: map['isAvailable'] ?? true,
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
      'specialization': specialization,
      'photoUrl': photoUrl,
      'phone': phone,
      'bio': bio,
      'rating': rating,
      'totalPatients': totalPatients,
      'yearsExperience': yearsExperience,
      'hospital': hospital,
      'consultationFee': consultationFee,
      'availableDays': availableDays,
      'availableSlots': availableSlots,
      'isAvailable': isAvailable,
      'role': 'doctor',
      'createdAt': createdAt != null
          ? Timestamp.fromDate(createdAt!)
          : FieldValue.serverTimestamp(),
    };
  }

  DoctorModel copyWith({
    String? uid,
    String? email,
    String? name,
    String? specialization,
    String? photoUrl,
    String? phone,
    String? bio,
    double? rating,
    int? totalPatients,
    int? yearsExperience,
    String? hospital,
    double? consultationFee,
    List<String>? availableDays,
    Map<String, List<String>>? availableSlots,
    bool? isAvailable,
    DateTime? createdAt,
  }) {
    return DoctorModel(
      uid: uid ?? this.uid,
      email: email ?? this.email,
      name: name ?? this.name,
      specialization: specialization ?? this.specialization,
      photoUrl: photoUrl ?? this.photoUrl,
      phone: phone ?? this.phone,
      bio: bio ?? this.bio,
      rating: rating ?? this.rating,
      totalPatients: totalPatients ?? this.totalPatients,
      yearsExperience: yearsExperience ?? this.yearsExperience,
      hospital: hospital ?? this.hospital,
      consultationFee: consultationFee ?? this.consultationFee,
      availableDays: availableDays ?? this.availableDays,
      availableSlots: availableSlots ?? this.availableSlots,
      isAvailable: isAvailable ?? this.isAvailable,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

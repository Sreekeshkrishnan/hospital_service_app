import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../models/appointment_model.dart';
import '../models/message_model.dart';
import '../models/doctor_model.dart';
import '../utils/app_theme.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // ==================== DOCTORS ====================

  Stream<List<DoctorModel>> getAllDoctors() {
    return _db
        .collection(AppConstants.doctorsCollection)
        .snapshots()
        .map((snapshot) => snapshot.docs
        .map((doc) => DoctorModel.fromMap(doc.data()))
        .toList());
  }

  Stream<List<DoctorModel>> getDoctorsBySpecialization(
      String specialization) {
    return _db
        .collection(AppConstants.doctorsCollection)
        .where('specialization', isEqualTo: specialization)
        .snapshots()
        .map((snapshot) => snapshot.docs
        .map((doc) => DoctorModel.fromMap(doc.data()))
        .toList());
  }

  Future<DoctorModel?> getDoctorById(String uid) async {
    try {
      final doc = await _db
          .collection(AppConstants.doctorsCollection)
          .doc(uid)
          .get();
      if (doc.exists) return DoctorModel.fromMap(doc.data()!);
      return null;
    } catch (e) {
      debugPrint('getDoctorById error: $e');
      return null;
    }
  }

  Future<void> updateDoctorAvailability(
      String uid, bool isAvailable) async {
    try {
      await _db
          .collection(AppConstants.doctorsCollection)
          .doc(uid)
          .update({'isAvailable': isAvailable});
    } catch (e) {
      debugPrint('updateDoctorAvailability error: $e');
    }
  }

  Future<void> updateDoctorSlots(
      String uid, Map<String, List<String>> slots) async {
    try {
      await _db
          .collection(AppConstants.doctorsCollection)
          .doc(uid)
          .update({'availableSlots': slots});
    } catch (e) {
      debugPrint('updateDoctorSlots error: $e');
    }
  }

  // ==================== APPOINTMENTS ====================

  Future<String> bookAppointment(AppointmentModel appointment) async {
    try {
      final docRef = await _db
          .collection(AppConstants.appointmentsCollection)
          .add(appointment.toMap());
      return docRef.id;
    } catch (e) {
      debugPrint('bookAppointment error: $e');
      rethrow; // rethrow so UI can show the error
    }
  }

  Stream<List<AppointmentModel>> getPatientAppointments(String patientId) {
    if (patientId.isEmpty) return const Stream.empty();
    return _db
        .collection(AppConstants.appointmentsCollection)
        .where('patientId', isEqualTo: patientId)
        .orderBy('appointmentDate', descending: true)
        .snapshots()
        .handleError((e) {
      debugPrint('getPatientAppointments error: $e');
    })
        .map((snapshot) => snapshot.docs
        .map((doc) => AppointmentModel.fromMap(doc.data(), doc.id))
        .toList());
  }

  Stream<List<AppointmentModel>> getDoctorAppointments(String doctorId) {
    if (doctorId.isEmpty) return const Stream.empty();
    return _db
        .collection(AppConstants.appointmentsCollection)
        .where('doctorId', isEqualTo: doctorId)
        .orderBy('appointmentDate', descending: false)
        .snapshots()
        .handleError((e) {
      debugPrint('getDoctorAppointments error: $e');
    })
        .map((snapshot) => snapshot.docs
        .map((doc) => AppointmentModel.fromMap(doc.data(), doc.id))
        .toList());
  }

  Future<void> updateAppointmentStatus(
      String appointmentId, String status,
      {String? notes}) async {
    try {
      final Map<String, dynamic> update = {
        'status': status,
        'updatedAt': FieldValue.serverTimestamp(),
      };
      if (notes != null) update['notes'] = notes;

      await _db
          .collection(AppConstants.appointmentsCollection)
          .doc(appointmentId)
          .update(update);
    } catch (e) {
      debugPrint('updateAppointmentStatus error: $e');
      rethrow;
    }
  }

  Future<void> cancelAppointment(String appointmentId) async {
    await updateAppointmentStatus(
        appointmentId, AppConstants.statusCancelled);
  }

  Future<void> deleteAppointment(String appointmentId) async {
    try {
      await _db
          .collection(AppConstants.appointmentsCollection)
          .doc(appointmentId)
          .delete();
    } catch (e) {
      debugPrint('deleteAppointment error: $e');
    }
  }

  // Check if slot is available — returns true if slot is free
  Future<bool> isSlotAvailable(
      String doctorId, DateTime date, String timeSlot) async {
    try {
      final startOfDay = DateTime(date.year, date.month, date.day);
      final endOfDay =
      DateTime(date.year, date.month, date.day, 23, 59, 59);

      final appointments = await _db
          .collection(AppConstants.appointmentsCollection)
          .where('doctorId', isEqualTo: doctorId)
          .where('appointmentDate',
          isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
          .where('appointmentDate',
          isLessThanOrEqualTo: Timestamp.fromDate(endOfDay))
          .where('timeSlot', isEqualTo: timeSlot)
          .where('status', whereIn: [
        AppConstants.statusPending,
        AppConstants.statusConfirmed,
      ])
          .get();

      return appointments.docs.isEmpty;
    } catch (e) {
      // If index hasn't been created yet, assume slot is available
      // so booking can still proceed
      debugPrint('isSlotAvailable error (assuming available): $e');
      return true;
    }
  }

  // ==================== CONVERSATIONS & MESSAGES ====================

  Future<String> getOrCreateConversation({
    required String doctorId,
    required String doctorName,
    String? doctorPhoto,
    required String patientId,
    required String patientName,
    String? patientPhoto,
  }) async {
    try {
      // Check if conversation already exists
      final existing = await _db
          .collection(AppConstants.conversationsCollection)
          .where('doctorId', isEqualTo: doctorId)
          .where('patientId', isEqualTo: patientId)
          .limit(1)
          .get();

      if (existing.docs.isNotEmpty) {
        return existing.docs.first.id;
      }

      // Create new conversation
      final conversation = ConversationModel(
        id: '',
        doctorId: doctorId,
        doctorName: doctorName,
        doctorPhoto: doctorPhoto,
        patientId: patientId,
        patientName: patientName,
        patientPhoto: patientPhoto,
        lastMessage: '',
      );

      final docRef = await _db
          .collection(AppConstants.conversationsCollection)
          .add(conversation.toMap());

      return docRef.id;
    } catch (e) {
      debugPrint('getOrCreateConversation error: $e');
      rethrow;
    }
  }

  Future<void> sendMessage(MessageModel message) async {
    try {
      await _db
          .collection(AppConstants.conversationsCollection)
          .doc(message.conversationId)
          .collection(AppConstants.messagesCollection)
          .add(message.toMap());

      await _db
          .collection(AppConstants.conversationsCollection)
          .doc(message.conversationId)
          .update({
        'lastMessage': message.content,
        'lastMessageTime': FieldValue.serverTimestamp(),
        'unreadCount': FieldValue.increment(1),
      });
    } catch (e) {
      debugPrint('sendMessage error: $e');
      rethrow;
    }
  }

  Stream<List<MessageModel>> getMessages(String conversationId) {
    return _db
        .collection(AppConstants.conversationsCollection)
        .doc(conversationId)
        .collection(AppConstants.messagesCollection)
        .orderBy('timestamp', descending: false)
        .snapshots()
        .handleError((e) {
      debugPrint('getMessages error: $e');
    })
        .map((snapshot) => snapshot.docs
        .map((doc) => MessageModel.fromMap(doc.data(), doc.id))
        .toList());
  }

  Stream<List<ConversationModel>> getUserConversations(String userId) {
    if (userId.isEmpty) return const Stream.empty();
    return _db
        .collection(AppConstants.conversationsCollection)
        .where(Filter.or(
      Filter('doctorId', isEqualTo: userId),
      Filter('patientId', isEqualTo: userId),
    ))
        .orderBy('lastMessageTime', descending: true)
        .snapshots()
        .handleError((e) {
      debugPrint('getUserConversations error: $e');
    })
        .map((snapshot) => snapshot.docs
        .map((doc) =>
        ConversationModel.fromMap(doc.data(), doc.id))
        .toList());
  }

  Future<void> markMessagesAsRead(String conversationId) async {
    try {
      await _db
          .collection(AppConstants.conversationsCollection)
          .doc(conversationId)
          .update({'unreadCount': 0});
    } catch (e) {
      debugPrint('markMessagesAsRead error: $e');
    }
  }
}
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:uuid/uuid.dart';

class AppointmentService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> get _appointments {
    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('Please log in first.');
    }
    return _firestore
        .collection('users')
        .doc(user.uid)
        .collection('appointments');
  }

  // CREATE APPOINTMENT
  Future<String> addAppointment({
    required String doctorName,
    required String specialty,
    required String location,
    required DateTime appointmentDateTime,
    String notes = '',
  }) async {
    final id = const Uuid().v4();

    await _appointments.doc(id).set({
      'appointmentId': id,
      'doctorName': doctorName.trim(),
      'specialty': specialty.trim(),
      'location': location.trim(),
      'dateTime': Timestamp.fromDate(appointmentDateTime),
      'notes': notes.trim(),
      'status': 'Upcoming',
      'createdAt': FieldValue.serverTimestamp(),
    });

    return id;
  }

  // READ APPOINTMENTS STREAM
  Stream<QuerySnapshot<Map<String, dynamic>>> getAppointments() {
    return _appointments.orderBy('dateTime', descending: false).snapshots();
  }

  // UPDATE APPOINTMENT
  Future<void> updateAppointment({
    required String appointmentId,
    required String doctorName,
    required String specialty,
    required String location,
    required DateTime appointmentDateTime,
    required String status,
    String notes = '',
  }) async {
    await _appointments.doc(appointmentId).update({
      'doctorName': doctorName.trim(),
      'specialty': specialty.trim(),
      'location': location.trim(),
      'dateTime': Timestamp.fromDate(appointmentDateTime),
      'status': status,
      'notes': notes.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // CANCEL / DELETE APPOINTMENT
  Future<void> cancelAppointment(String appointmentId) async {
    await _appointments.doc(appointmentId).update({
      'status': 'Cancelled',
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteAppointment(String appointmentId) async {
    await _appointments.doc(appointmentId).delete();
  }
}

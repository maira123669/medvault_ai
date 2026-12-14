import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:uuid/uuid.dart';

import 'notification_service.dart';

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

  CollectionReference<Map<String, dynamic>> get _notifications {
    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('Please log in first.');
    }
    return _firestore
        .collection('users')
        .doc(user.uid)
        .collection('notifications');
  }

  int _reminderId(String appointmentId) {
    var hash = 0x811c9dc5;
    for (final unit in appointmentId.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0x7fffffff;
    }
    return hash == 0 ? 1 : hash;
  }

  Future<void> _logActivity({
    required String title,
    required String body,
    required String relatedId,
  }) async {
    try {
      await _notifications.add({
        'title': title,
        'body': body,
        'type': 'appointment',
        'relatedId': relatedId,
        'createdAt': FieldValue.serverTimestamp(),
        'read': false,
      });
    } catch (e) {
      // Activity history failure must not undo an appointment operation.
    }
  }

  Future<void> _scheduleReminder({
    required String appointmentId,
    required String doctorName,
    required String specialty,
    required DateTime appointmentDateTime,
  }) async {
    final scheduled = await NotificationService.scheduleAppointmentReminder(
      id: _reminderId(appointmentId),
      doctorName: doctorName,
      specialty: specialty,
      appointmentTime: appointmentDateTime,
    );

    if (scheduled) {
      await _logActivity(
        title: 'Appointment reminder scheduled',
        body: 'A reminder was scheduled for your appointment with $doctorName.',
        relatedId: appointmentId,
      );
    }
  }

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

    await _scheduleReminder(
      appointmentId: id,
      doctorName: doctorName.trim(),
      specialty: specialty,
      appointmentDateTime: appointmentDateTime,
    );

    await _logActivity(
      title: 'Appointment added',
      body: 'Appointment with ${doctorName.trim()} was added.',
      relatedId: id,
    );

    return id;
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> getAppointments() {
    return _appointments.orderBy('dateTime', descending: false).snapshots();
  }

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

    if (status.toLowerCase() == 'upcoming') {
      await _scheduleReminder(
        appointmentId: appointmentId,
        doctorName: doctorName.trim(),
        specialty: specialty.trim(),
        appointmentDateTime: appointmentDateTime,
      );
    } else {
      await NotificationService.cancelReminder(_reminderId(appointmentId));
    }

    await _logActivity(
      title: 'Appointment updated',
      body: 'Appointment with ${doctorName.trim()} was updated. Status: $status.',
      relatedId: appointmentId,
    );
  }

  Future<void> cancelAppointment(String appointmentId) async {
    await _appointments.doc(appointmentId).update({
      'status': 'Cancelled',
      'updatedAt': FieldValue.serverTimestamp(),
    });

    await NotificationService.cancelReminder(_reminderId(appointmentId));

    await _logActivity(
      title: 'Appointment cancelled',
      body: 'An appointment was cancelled.',
      relatedId: appointmentId,
    );
  }

  Future<void> deleteAppointment(String appointmentId) async {
    await _appointments.doc(appointmentId).delete();

    await NotificationService.cancelReminder(_reminderId(appointmentId));

    await _logActivity(
      title: 'Appointment deleted',
      body: 'An appointment was deleted.',
      relatedId: appointmentId,
    );
  }
}



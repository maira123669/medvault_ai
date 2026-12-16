import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:uuid/uuid.dart';

class NursingService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> get _requests {
    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('Please log in first.');
    }
    return _firestore.collection('users').doc(user.uid).collection('nursing_requests');
  }

  Future<String> submitNursingRequest({
    required String careRequirement,
    required String patientName,
    required String contactNumber,
    required String address,
    required String preferredDate,
    required String preferredTime,
    String notes = '',
  }) async {
    final id = const Uuid().v4();

    await _requests.doc(id).set({
      'requestId': id,
      'careRequirement': careRequirement.trim(),
      'patientName': patientName.trim(),
      'contactNumber': contactNumber.trim(),
      'address': address.trim(),
      'preferredDate': preferredDate.trim(),
      'preferredTime': preferredTime.trim(),
      'notes': notes.trim(),
      'status': 'Pending Provider Confirmation',
      'createdAt': FieldValue.serverTimestamp(),
    });

    return id;
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> getNursingRequests() {
    return _requests.orderBy('createdAt', descending: true).snapshots();
  }

  Future<void> updateNursingRequest({
    required String requestId,
    required String careRequirement,
    required String patientName,
    required String contactNumber,
    required String address,
    required String preferredDate,
    required String preferredTime,
    required String status,
    String notes = '',
  }) async {
    await _requests.doc(requestId).update({
      'careRequirement': careRequirement.trim(),
      'patientName': patientName.trim(),
      'contactNumber': contactNumber.trim(),
      'address': address.trim(),
      'preferredDate': preferredDate.trim(),
      'preferredTime': preferredTime.trim(),
      'status': status,
      'notes': notes.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> cancelNursingRequest(String requestId) async {
    await _requests.doc(requestId).update({
      'status': 'Cancelled',
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteNursingRequest(String requestId) async {
    await _requests.doc(requestId).delete();
  }
}

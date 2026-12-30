import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:uuid/uuid.dart';

class BookingService {
  Future<String> createBooking(
      {required String workerId, required String serviceName}) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw Exception('Please sign in before booking');
    final id = const Uuid().v4();
    await FirebaseFirestore.instance.collection('bookings').doc(id).set({
      'customerId': user.uid,
      'workerId': workerId,
      'serviceName': serviceName,
      'status': 'requested',
      'createdAt': FieldValue.serverTimestamp(),
      'paymentStatus': 'unpaid',
      'currency': 'NPR'
    });
    return id;
  }
}

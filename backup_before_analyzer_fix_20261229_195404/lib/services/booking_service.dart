import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:uuid/uuid.dart';

class BookingService {
  Future<String> createBooking({
    required String workerId,
    required String serviceName,
    Map<String, dynamic>? privateDetails,
  }) async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw Exception('Please sign in before booking');
    }

    final id = const Uuid().v4();
    final bookingRef =
        FirebaseFirestore.instance.collection('bookings').doc(id);

    await bookingRef.set({
      'customerId': user.uid,
      'workerId': workerId,
      'serviceName': serviceName,
      'status': 'requested',
      'createdAt': FieldValue.serverTimestamp(),
      'paymentStatus': 'unpaid',
      'currency': 'NPR',
    });

    if (privateDetails != null && privateDetails.isNotEmpty) {
      await bookingRef.collection('private').doc('customerDetails').set({
        ...privateDetails,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }

    return id;
  }
}

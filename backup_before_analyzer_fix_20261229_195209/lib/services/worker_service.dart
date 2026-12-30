import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';

class WorkerService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Stream<List<Map<String, dynamic>>> availableWorkers() {
    return _db
        .collection('workers')
        .where('isAvailable', isEqualTo: true)
        .limit(30)
        .snapshots()
        .map((s) {
      print('TOTAL APPROVED WORKERS: ${s.docs.length}');

      for (final d in s.docs) {
        print('WORKER: ${d.id} => ${d.data()}');
      }

      return s.docs.map((d) => {...d.data(), 'uid': d.id}).toList();
    });
  }

  Future<Position> requestLocationPermission() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();

    if (!serviceEnabled) {
      throw Exception('Please enable location services on your phone.');
    }

    LocationPermission permission = await Geolocator.checkPermission();

    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.denied) {
      throw Exception('Location permission denied.');
    }

    if (permission == LocationPermission.deniedForever) {
      throw Exception(
        'Location permission permanently denied. '
        'Please enable it from App Settings.',
      );
    }

    return await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
      ),
    );
  }

  Future<Position> getCurrentLocation() async {
    return await requestLocationPermission();
  }

  Future<bool> isLocationServiceEnabled() async {
    return await Geolocator.isLocationServiceEnabled();
  }
}

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';
class WorkerService {
 final _db=FirebaseFirestore.instance;
 Stream<List<Map<String,dynamic>>> availableWorkers()=>_db.collection('workers')
  .where('isAvailable',isEqualTo:true).limit(30).snapshots()
  .map((s)=>s.docs.map((d)=>({...d.data(),'uid':d.id})).toList());
 Future<Position> requestLocationPermission() async {
  if(!await Geolocator.isLocationServiceEnabled()) throw Exception('Please enable location services');
  var p=await Geolocator.checkPermission();
  if(p==LocationPermission.denied)p=await Geolocator.requestPermission();
  if(p==LocationPermission.denied||p==LocationPermission.deniedForever)throw Exception('Location permission denied');
  return Geolocator.getCurrentPosition();
 }
}

import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'screens/home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const LocalGigFinderApp());
}

class LocalGigFinderApp extends StatelessWidget {
  const LocalGigFinderApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Local Gig Finder',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(colorSchemeSeed: const Color(0xFF176B57), useMaterial3: true),
    home: const HomeScreen(),
  );
}

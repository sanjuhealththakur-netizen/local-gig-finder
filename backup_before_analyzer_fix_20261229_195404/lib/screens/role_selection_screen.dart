import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

import 'role_auth_screen.dart';
import 'seeker_dashboard.dart';
import 'provider_dashboard.dart';

class RoleSelectionScreen extends StatefulWidget {
  const RoleSelectionScreen({super.key});

  @override
  State<RoleSelectionScreen> createState() => _RoleSelectionScreenState();
}

class _RoleSelectionScreenState extends State<RoleSelectionScreen> {
  bool _checking = true;

  static const Color primary = Color(0xFF087F8C);
  static const Color background = Color(0xFFF3F8FA);

  @override
  void initState() {
    super.initState();
    _checkExistingUser();
  }

  Future<void> _checkExistingUser() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      if (mounted) setState(() => _checking = false);
      return;
    }

    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get()
          .timeout(const Duration(seconds: 12));

      final role = doc.data()?['role'];

      if (!mounted) return;

      if (role == 'seeker') {
        _openDashboard(const SeekerDashboard());
      } else if (role == 'provider') {
        _openDashboard(const ProviderDashboard());
      } else {
        setState(() => _checking = false);
      }
    } catch (_) {
      if (mounted) setState(() => _checking = false);
    }
  }

  void _openDashboard(Widget screen) {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => screen),
    );
  }

  void _selectRole(String role) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RoleAuthScreen(role: role),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_checking) {
      return const Scaffold(
        backgroundColor: background,
        body: Center(
          child: CircularProgressIndicator(color: primary),
        ),
      );
    }

    return Scaffold(
      backgroundColor: background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: 22,
              vertical: 30,
            ),
            child: Column(
              children: [
                Container(
                  width: 94,
                  height: 94,
                  decoration: BoxDecoration(
                    color: const Color(0xFFDDF2F2),
                    borderRadius: BorderRadius.circular(28),
                  ),
                  child: const Icon(
                    Icons.health_and_safety_rounded,
                    size: 62,
                    color: primary,
                  ),
                ),
                const SizedBox(height: 18),
                const Text(
                  'स्वास्थ्य साथी',
                  style: TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF153B46),
                  ),
                ),
                const SizedBox(height: 5),
                const Text(
                  'SWASTHYA SATHI',
                  style: TextStyle(
                    fontSize: 13,
                    letterSpacing: 2.5,
                    fontWeight: FontWeight.w600,
                    color: primary,
                  ),
                ),
                const SizedBox(height: 15),
                const Text(
                  'घरमै स्वास्थ्य सेवा, तपाईंको नजिक',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 17,
                    color: Color(0xFF52666D),
                  ),
                ),
                const SizedBox(height: 32),
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'तपाईं कुन रूपमा प्रवेश गर्न चाहनुहुन्छ?',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF153B46),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                _roleCard(
                  title: 'सेवाग्राही',
                  subtitle: 'घरमै स्वास्थ्य सेवा खोज्नुहोस् र बुक गर्नुहोस्।',
                  detail: 'बिरामी तथा परिवारका सदस्यका लागि',
                  icon: Icons.person_search_rounded,
                  color: const Color(0xFF087F8C),
                  onTap: () => _selectRole('seeker'),
                ),
                const SizedBox(height: 16),
                _roleCard(
                  title: 'स्वास्थ्यकर्मी',
                  subtitle: 'आफ्नो योग्यता र सेवा विवरण राख्नुहोस्।',
                  detail: 'HA • CMA • ANM • Nurse • Doctor',
                  icon: Icons.medical_services_rounded,
                  color: const Color(0xFF16845B),
                  onTap: () => _selectRole('provider'),
                ),
                const SizedBox(height: 26),
                const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.verified_user_outlined,
                      size: 17,
                      color: Color(0xFF668087),
                    ),
                    SizedBox(width: 7),
                    Flexible(
                      child: Text(
                        'प्रमाणित स्वास्थ्यकर्मीबाट सेवा',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          color: Color(0xFF668087),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF4E5),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.warning_amber_rounded,
                        color: Color(0xFFB66A12),
                      ),
                      SizedBox(width: 9),
                      Expanded(
                        child: Text(
                          'आपत्कालीन अवस्थामा घरमै सेवा पर्खनु हुँदैन। '
                          'तुरुन्त नजिकको अस्पताल वा एम्बुलेन्स सम्पर्क गर्नुहोस्।',
                          style: TextStyle(
                            fontSize: 12,
                            color: Color(0xFF79521F),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _roleCard({
    required String title,
    required String subtitle,
    required String detail,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return SizedBox(
      width: double.infinity,
      child: Card(
        elevation: 1,
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: Color(0xFFE1EAEC)),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(19),
            child: Row(
              children: [
                Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(icon, size: 32, color: color),
                ),
                const SizedBox(width: 15),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF153B46),
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          fontSize: 13,
                          color: Color(0xFF52666D),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        detail,
                        style: TextStyle(
                          fontSize: 11,
                          color: color,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.arrow_forward_ios, size: 17, color: color),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

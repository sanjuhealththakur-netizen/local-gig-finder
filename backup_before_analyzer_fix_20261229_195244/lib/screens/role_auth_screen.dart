import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import 'seeker_dashboard.dart';
import 'provider_dashboard.dart';

class RoleAuthScreen extends StatefulWidget {
  final String role;

  const RoleAuthScreen({super.key, required this.role});

  @override
  State<RoleAuthScreen> createState() => _RoleAuthScreenState();
}

class _RoleAuthScreenState extends State<RoleAuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();

  bool _register = false;
  bool _loading = false;
  bool _hidePassword = true;
  String? _error;

  static const Color primary = Color(0xFF087F8C);
  static const Color dark = Color(0xFF153B46);
  static const Color background = Color(0xFFF3F8FA);

  bool get _isSeeker => widget.role == 'seeker';

  String get _roleName => _isSeeker ? 'सेवाग्राही' : 'स्वास्थ्यकर्मी';

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final auth = FirebaseAuth.instance;
      UserCredential credential;

      if (_register) {
        credential = await auth.createUserWithEmailAndPassword(
          email: _email.text.trim(),
          password: _password.text,
        );
      } else {
        credential = await auth.signInWithEmailAndPassword(
          email: _email.text.trim(),
          password: _password.text,
        );
      }

      final user = credential.user;

      if (user == null) {
        throw Exception('प्रयोगकर्ता विवरण प्राप्त भएन।');
      }

      final userRef =
          FirebaseFirestore.instance.collection('users').doc(user.uid);

      final oldDoc = await userRef.get();
      final oldRole = oldDoc.data()?['role'];

      if (oldRole != null && oldRole != widget.role) {
        await auth.signOut();

        throw Exception(
          'यो Email पहिले नै ${oldRole == 'seeker' ? 'सेवाग्राही' : 'स्वास्थ्यकर्मी'} को रूपमा दर्ता छ। कृपया सही भूमिका छान्नुहोस्।',
        );
      }

      await userRef.set({
        'uid': user.uid,
        'email': user.email,
        'role': widget.role,
        'updatedAt': FieldValue.serverTimestamp(),
        if (!oldDoc.exists) 'createdAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      if (!mounted) return;

      final dashboard =
          _isSeeker ? const SeekerDashboard() : const ProviderDashboard();

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => dashboard),
        (route) => false,
      );
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message ?? e.code);
    } catch (e) {
      if (!mounted) return;
      setState(
        () => _error = e.toString().replaceFirst('Exception: ', ''),
      );
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: background,
        foregroundColor: dark,
        elevation: 0,
        title: Text(_roleName),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(22),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 82,
                      height: 82,
                      decoration: BoxDecoration(
                        color: const Color(0xFFDDF2F2),
                        borderRadius: BorderRadius.circular(25),
                      ),
                      child: Icon(
                        _isSeeker
                            ? Icons.person_search_rounded
                            : Icons.medical_services_rounded,
                        size: 47,
                        color: primary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    _isSeeker ? 'सेवाग्राही प्रवेश' : 'स्वास्थ्यकर्मी प्रवेश',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 25,
                      fontWeight: FontWeight.bold,
                      color: dark,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _isSeeker
                        ? 'घरमै स्वास्थ्य सेवा प्राप्त गर्न आफ्नो खाता खोल्नुहोस्।'
                        : 'HA • CMA • ANM • Nurse • Doctor\nआफ्नो स्वास्थ्य सेवा उपलब्ध गराउन प्रवेश गर्नुहोस्।',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 14,
                      height: 1.6,
                      color: Color(0xFF60777D),
                    ),
                  ),
                  const SizedBox(height: 28),
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: const Color(0xFFE1EAEC)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          _register
                              ? 'नयाँ खाता बनाउनुहोस्'
                              : 'आफ्नो खातामा प्रवेश गर्नुहोस्',
                          style: const TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.bold,
                            color: dark,
                          ),
                        ),
                        const SizedBox(height: 20),
                        TextFormField(
                          controller: _email,
                          keyboardType: TextInputType.emailAddress,
                          decoration: InputDecoration(
                            labelText: 'Email Address',
                            hintText: 'example@email.com',
                            prefixIcon: const Icon(Icons.email_outlined),
                            filled: true,
                            fillColor: background,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(
                                color: Color(0xFFDCE7E9),
                              ),
                            ),
                          ),
                          validator: (value) {
                            if (value == null ||
                                !value.contains('@') ||
                                !value.contains('.')) {
                              return 'सही Email Address लेख्नुहोस्।';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _password,
                          obscureText: _hidePassword,
                          decoration: InputDecoration(
                            labelText: 'Password',
                            prefixIcon: const Icon(Icons.lock_outline),
                            filled: true,
                            fillColor: background,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(
                                color: Color(0xFFDCE7E9),
                              ),
                            ),
                            suffixIcon: IconButton(
                              onPressed: () {
                                setState(() {
                                  _hidePassword = !_hidePassword;
                                });
                              },
                              icon: Icon(
                                _hidePassword
                                    ? Icons.visibility
                                    : Icons.visibility_off,
                              ),
                            ),
                          ),
                          validator: (value) {
                            if (value == null || value.length < 6) {
                              return 'Password कम्तीमा ६ अक्षरको हुनुपर्छ।';
                            }
                            return null;
                          },
                        ),
                        if (_error != null) ...[
                          const SizedBox(height: 14),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFEEEE),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              _error!,
                              style: const TextStyle(
                                color: Colors.red,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 22),
                        SizedBox(
                          height: 52,
                          child: FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: primary,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onPressed: _loading ? null : _submit,
                            child: _loading
                                ? const SizedBox(
                                    width: 23,
                                    height: 23,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : Text(
                                    _register
                                        ? 'खाता बनाउनुहोस्'
                                        : 'Login गर्नुहोस्',
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextButton(
                          onPressed: _loading
                              ? null
                              : () {
                                  setState(() {
                                    _register = !_register;
                                    _error = null;
                                  });
                                },
                          child: Text(
                            _register
                                ? 'पहिले नै खाता छ? Login गर्नुहोस्'
                                : 'नयाँ प्रयोगकर्ता हुनुहुन्छ? Register गर्नुहोस्',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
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
                          'तपाईंको खाता सुरक्षित राख्नुहोस्।',
                          style: TextStyle(
                            fontSize: 12,
                            color: Color(0xFF668087),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

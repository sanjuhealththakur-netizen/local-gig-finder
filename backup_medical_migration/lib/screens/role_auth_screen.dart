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

  String get _roleName =>
      widget.role == 'seeker' ? 'सेवाग्राही' : 'सेवा प्रदायक';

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
          'यो Email पहिले नै ${oldRole == 'seeker' ? 'सेवाग्राही' : 'सेवा प्रदायक'} को रूपमा दर्ता छ। कृपया सही भूमिका छान्नुहोस्।',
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

      final dashboard = widget.role == 'seeker'
          ? const SeekerDashboard()
          : const ProviderDashboard();

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => dashboard),
        (route) => false,
      );
    } on FirebaseAuthException catch (e) {
      setState(() => _error = e.message ?? e.code);
    } catch (e) {
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('$_roleName Login / Register')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                Icon(
                  widget.role == 'seeker'
                      ? Icons.person_search
                      : Icons.engineering,
                  size: 65,
                  color: const Color(0xFF176B57),
                ),
                const SizedBox(height: 18),
                Text(
                  _register ? 'नयाँ खाता बनाउनुहोस्' : 'Login गर्नुहोस्',
                  style: const TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 25),
                TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Email Address',
                    prefixIcon: Icon(Icons.email_outlined),
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null || !value.contains('@')) {
                      return 'सही Email लेख्नुहोस्।';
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
                    border: const OutlineInputBorder(),
                    suffixIcon: IconButton(
                      onPressed: () => setState(
                        () => _hidePassword = !_hidePassword,
                      ),
                      icon: Icon(
                        _hidePassword ? Icons.visibility : Icons.visibility_off,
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
                  const SizedBox(height: 12),
                  Text(
                    _error!,
                    style: const TextStyle(color: Colors.red),
                    textAlign: TextAlign.center,
                  ),
                ],
                const SizedBox(height: 22),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: FilledButton(
                    onPressed: _loading ? null : _submit,
                    child: _loading
                        ? const CircularProgressIndicator()
                        : Text(_register ? 'Register' : 'Login'),
                  ),
                ),
                TextButton(
                  onPressed: _loading
                      ? null
                      : () => setState(() {
                            _register = !_register;
                            _error = null;
                          }),
                  child: Text(
                    _register
                        ? 'पहिले नै खाता छ? Login गर्नुहोस्'
                        : 'नयाँ प्रयोगकर्ता हुनुहुन्छ? Register गर्नुहोस्',
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

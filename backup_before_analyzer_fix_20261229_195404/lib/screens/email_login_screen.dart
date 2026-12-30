import 'package:material_ui/material_ui.dart';
import 'package:firebase_auth/firebase_auth.dart';

class EmailLoginScreen extends StatefulWidget {
  const EmailLoginScreen({super.key});

  @override
  State<EmailLoginScreen> createState() => _EmailLoginScreenState();
}

class _EmailLoginScreenState extends State<EmailLoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();

  final FirebaseAuth _auth = FirebaseAuth.instance;

  bool isRegister = false;
  bool loading = false;
  bool hidePassword = true;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void message(String value) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(value)),
    );
  }

  Future<void> submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => loading = true);

    try {
      final email = _email.text.trim();
      final password = _password.text;

      if (isRegister) {
        final result = await _auth.createUserWithEmailAndPassword(
          email: email,
          password: password,
        );

        await result.user?.updateDisplayName(_name.text.trim());
        await result.user?.sendEmailVerification();

        if (!mounted) return;

        message('Account बन्यो। Email मा आएको Verification Link खोल्नुहोस्।');
        setState(() => isRegister = false);
      } else {
        final result = await _auth.signInWithEmailAndPassword(
          email: email,
          password: password,
        );

        if (result.user != null && !result.user!.emailVerified) {
          await result.user!.sendEmailVerification();

          await _auth.signOut();

          if (!mounted) return;

          message('पहिले आफ्नो Email Verify गर्नुहोस्। नयाँ Link पठाइएको छ।');
        } else {
          if (!mounted) return;
          message('Login सफल भयो!');
          Navigator.pop(context);
        }
      }
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;

      switch (e.code) {
        case 'email-already-in-use':
          message('यो Email बाट Account पहिल्यै बनेको छ।');
          break;
        case 'invalid-email':
          message('सही Email Address राख्नुहोस्।');
          break;
        case 'weak-password':
          message('Password कम्तीमा 6 अक्षरको हुनुपर्छ।');
          break;
        case 'user-not-found':
        case 'wrong-password':
        case 'invalid-credential':
          message('Email वा Password मिलेन।');
          break;
        case 'too-many-requests':
          message('धेरै प्रयास भयो। केही समयपछि प्रयास गर्नुहोस्।');
          break;
        default:
          message(e.message ?? 'Login गर्दा समस्या भयो।');
      }
    } catch (e) {
      if (!mounted) return;
      message('समस्या भयो। फेरि प्रयास गर्नुहोस्।');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> forgotPassword() async {
    final email = _email.text.trim();

    if (!email.contains('@')) {
      message('पहिले सही Email Address राख्नुहोस्।');
      return;
    }

    try {
      await _auth.sendPasswordResetEmail(email: email);
      if (!mounted) return;
      message('Password Reset Link Email मा पठाइएको छ।');
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      message(e.message ?? 'Password Reset गर्न सकिएन।');
    }
  }

  @override
  Widget build(BuildContext context) {
    const green = Color(0xFF176B57);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Email Login'),
        backgroundColor: green,
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(
                  Icons.account_circle,
                  size: 85,
                  color: green,
                ),
                const SizedBox(height: 15),
                Text(
                  isRegister ? 'Create Account' : 'Welcome Back',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 25),
                if (isRegister) ...[
                  TextFormField(
                    controller: _name,
                    decoration: const InputDecoration(
                      labelText: 'Full Name',
                      prefixIcon: Icon(Icons.person),
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) {
                      if (isRegister && (v == null || v.trim().isEmpty)) {
                        return 'आफ्नो नाम राख्नुहोस्।';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                ],
                TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Email Address',
                    prefixIcon: Icon(Icons.email),
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) {
                    if (v == null ||
                        !RegExp(r'^[^@]+@[^@]+\.[^@]+$').hasMatch(v.trim())) {
                      return 'सही Email राख्नुहोस्।';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _password,
                  obscureText: hidePassword,
                  decoration: InputDecoration(
                    labelText: 'Password',
                    prefixIcon: const Icon(Icons.lock),
                    border: const OutlineInputBorder(),
                    suffixIcon: IconButton(
                      onPressed: () {
                        setState(() => hidePassword = !hidePassword);
                      },
                      icon: Icon(
                        hidePassword ? Icons.visibility : Icons.visibility_off,
                      ),
                    ),
                  ),
                  validator: (v) {
                    if (v == null || v.isEmpty) {
                      return 'Password राख्नुहोस्।';
                    }
                    if (isRegister && v.length < 6) {
                      return 'Password कम्तीमा 6 अक्षरको हुनुपर्छ।';
                    }
                    return null;
                  },
                ),
                if (!isRegister)
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: forgotPassword,
                      child: const Text('Forgot Password?'),
                    ),
                  ),
                const SizedBox(height: 18),
                SizedBox(
                  height: 52,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: green,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: loading ? null : submit,
                    child: loading
                        ? const CircularProgressIndicator(
                            color: Colors.white,
                          )
                        : Text(isRegister ? 'Register' : 'Login'),
                  ),
                ),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: loading
                      ? null
                      : () => setState(() => isRegister = !isRegister),
                  child: Text(
                    isRegister
                        ? 'Already have an account? Login'
                        : "Don't have an account? Register",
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

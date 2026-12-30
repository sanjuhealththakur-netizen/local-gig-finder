import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:geolocator/geolocator.dart';

import '../services/presence_service.dart';
import '../widgets/current_location_card.dart';
import '../widgets/provider_booking_requests.dart';
import 'role_selection_screen.dart';

class ProviderDashboard extends StatefulWidget {
  const ProviderDashboard({super.key});

  @override
  State<ProviderDashboard> createState() => _ProviderDashboardState();
}

class _ProviderDashboardState extends State<ProviderDashboard> {
  final _formKey = GlobalKey<FormState>();
  final PresenceService _presence = PresenceService();

  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _skill = TextEditingController();
  final _city = TextEditingController();
  final _experience = TextEditingController();
  final _rate = TextEditingController();
  final _description = TextEditingController();

  bool _available = true;
  bool _online = false;
  bool _loading = true;
  bool _saving = false;
  Position? _position;
  String _verificationStatus = 'pending';
  Future<void> _startPresence() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) return;

    try {
      await _presence.start(user.uid);
    } catch (e) {
      debugPrint('Start presence error: $e');
    }
  }

  @override
  void initState() {
    super.initState();
    _startPresence();
    _loadProfile();
  }

  Future<void> _logout() async {
    final user = FirebaseAuth.instance.currentUser;

    try {
      await FirebaseAuth.instance.signOut();
    } catch (e) {
      debugPrint('Logout error: $e');
    }

    if (!mounted) return;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (_) => const RoleSelectionScreen(),
      ),
      (route) => false,
    );

    if (user != null) {
      _presence
          .setOffline(user.uid)
          .timeout(
            const Duration(seconds: 3),
          )
          .catchError((e) {
        debugPrint('Logout presence error: $e');
      });
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _skill.dispose();
    _city.dispose();
    _experience.dispose();
    _rate.dispose();
    _description.dispose();
    unawaited(_presence.stop());
    super.dispose();
  }

  Future<void> _loadProfile() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      if (mounted) setState(() => _loading = false);
      return;
    }

    try {
      final doc = await FirebaseFirestore.instance
          .collection('workers')
          .doc(user.uid)
          .get();

      final data = doc.data();

      if (data != null) {
        _name.text = (data['displayName'] ?? '').toString();
        _phone.text = (data['phone'] ?? '').toString();
        _skill.text = (data['primarySkill'] ?? '').toString();
        _city.text = (data['city'] ?? '').toString();
        _experience.text = (data['experienceYears'] ?? '').toString();
        _rate.text = (data['hourlyRate'] ?? '').toString();
        _description.text = (data['description'] ?? '').toString();
        _available = data['isAvailable'] != false;
        _online = data['isOnline'] == true;
        _verificationStatus =
            (data['verificationStatus'] ?? 'pending').toString();
      }
    } catch (e) {
      debugPrint('Profile load error: $e');
    }

    if (mounted) setState(() => _loading = false);
  }

  Future<void> _updateOnlineStatus(bool value) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final previousValue = _online;
    setState(() => _online = value);

    try {
      final ref =
          FirebaseFirestore.instance.collection('workers').doc(user.uid);
      final doc = await ref.get();

      if (!doc.exists) {
        throw Exception('पहिले आफ्नो प्रोफाइल सुरक्षित गर्नुहोस्।');
      }

      if (value) {
        await _presence.start(user.uid);
      } else {
        await _presence.setOffline(user.uid);
        await _presence.stop();
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(value
              ? 'तपाईं अहिले Online हुनुहुन्छ।'
              : 'तपाईं अहिले Offline हुनुहुन्छ।'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      setState(() => _online = previousValue);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Status परिवर्तन भएन: $e')),
      );
    }
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    setState(() => _saving = true);

    try {
      final ref =
          FirebaseFirestore.instance.collection('workers').doc(user.uid);

      final oldDoc = await ref.get();
      final oldData = oldDoc.data() ?? {};

      final workerData = <String, dynamic>{
        'uid': user.uid,
        'displayName': _name.text.trim(),
        'phone': _phone.text.trim(),
        'primarySkill': _skill.text.trim(),
        'city': _city.text.trim(),
        'experienceYears': _experience.text.trim(),
        'hourlyRate': _rate.text.trim(),
        'description': _description.text.trim(),
        'isAvailable': _available,
        'verificationStatus': oldData['verificationStatus'] ?? 'pending',
        'updatedAt': FieldValue.serverTimestamp(),
        if (!oldDoc.exists) 'createdAt': FieldValue.serverTimestamp(),
        if (_position != null) 'latitude': _position!.latitude,
        if (_position != null) 'longitude': _position!.longitude,
        if (_position != null) 'locationAccuracy': _position!.accuracy,
      };

      await ref.set(workerData, SetOptions(merge: true));

      await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
        'uid': user.uid,
        'email': user.email,
        'role': 'provider',
        'displayName': _name.text.trim(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('तपाईंको सेवा प्रोफाइल सुरक्षित भयो।'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Save गर्न समस्या भयो: $e')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    bool required = false,
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        maxLines: maxLines,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
        validator: required
            ? (value) {
                if (value == null || value.trim().isEmpty) {
                  return '$label अनिवार्य छ।';
                }
                return null;
              }
            : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('सेवा प्रदायक Dashboard'),
        actions: [
          IconButton(
            onPressed: _logout,
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text(
              'आफ्नो सेवा प्रोफाइल बनाउनुहोस्',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            CurrentLocationCard(
              onPosition: (position) {
                _position = position;
              },
            ),
            const SizedBox(height: 14),
            const ProviderBookingRequests(),
            _field(_name, 'पूरा नाम', required: true),
            _field(
              _phone,
              'फोन नम्बर',
              keyboardType: TextInputType.phone,
            ),
            _field(_skill, 'मुख्य सीप / सेवा', required: true),
            _field(_city, 'नगर / गाउँ / स्थान', required: true),
            _field(
              _experience,
              'अनुभव (वर्ष)',
              keyboardType: TextInputType.number,
            ),
            _field(
              _rate,
              'सेवा शुल्क',
              keyboardType: TextInputType.number,
            ),
            _field(
              _description,
              'आफ्नो सेवाको विवरण',
              maxLines: 4,
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('अहिले सेवा उपलब्ध छ'),
              value: _available,
              onChanged: (value) {
                setState(() => _available = value);
              },
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              secondary: Icon(
                Icons.circle,
                color: _online ? Colors.green : Colors.grey,
              ),
              title: const Text('Online / Offline Status'),
              subtitle: Text(_online
                  ? 'तपाईं अहिले Online हुनुहुन्छ'
                  : 'तपाईं अहिले Offline हुनुहुन्छ'),
              value: _online,
              onChanged: _updateOnlineStatus,
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Verification Status'),
              subtitle: Text(_verificationStatus),
              leading: const Icon(Icons.verified_user_outlined),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 50,
              child: FilledButton.icon(
                onPressed: _saving ? null : _saveProfile,
                icon: const Icon(Icons.save),
                label: Text(
                  _saving ? 'Saving...' : 'प्रोफाइल सुरक्षित गर्नुहोस्',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

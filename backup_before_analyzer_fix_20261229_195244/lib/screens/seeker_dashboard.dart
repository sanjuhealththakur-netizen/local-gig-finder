import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/worker_service.dart';
import '../services/booking_service.dart';
import 'role_selection_screen.dart';
import 'category_detail_screen.dart';

class SeekerDashboard extends StatefulWidget {
  const SeekerDashboard({super.key});

  @override
  State<SeekerDashboard> createState() => _SeekerDashboardState();
}

class _SeekerDashboardState extends State<SeekerDashboard> {
  final _search = TextEditingController();
  final _distance = const Distance();

  Position? _position;
  String? _locationError;
  final String _selectedSkill = 'सबै सेवा';
  bool _gettingLocation = false;

  static const LatLng _defaultCenter = LatLng(27.7172, 85.3240);

  @override
  void initState() {
    super.initState();
    _getLocation();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _getLocation() async {
    setState(() {
      _gettingLocation = true;
      _locationError = null;
    });

    try {
      final position = await WorkerService().getCurrentLocation();

      if (!mounted) return;

      setState(() {
        _position = position;
        _gettingLocation = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _locationError = e.toString().replaceFirst('Exception: ', '');
        _gettingLocation = false;
      });
    }
  }

  Future<void> _logout() async {
    await FirebaseAuth.instance.signOut();

    if (!mounted) return;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (_) => const RoleSelectionScreen(),
      ),
      (route) => false,
    );
  }

  double? _number(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '');
  }

  double? _workerDistance(Map<String, dynamic> worker) {
    final lat = _number(worker['latitude']);
    final lng = _number(worker['longitude']);

    if (_position == null || lat == null || lng == null) return null;

    return _distance.as(
      LengthUnit.Kilometer,
      LatLng(_position!.latitude, _position!.longitude),
      LatLng(lat, lng),
    );
  }

  IconData _skillIcon(String skill) {
    final s = skill.toLowerCase();

    if (s.contains('doctor') || s.contains('डाक्टर')) {
      return Icons.medical_services;
    }
    if (s.contains('nurse') || s.contains('नर्स')) {
      return Icons.health_and_safety;
    }
    if (s.contains('ha') ||
        s.contains('cma') ||
        s.contains('health assistant')) {
      return Icons.medical_information;
    }
    if (s.contains('anm') || s.contains('मातृ')) {
      return Icons.pregnant_woman;
    }
    if (s.contains('bp') || s.contains('pressure') || s.contains('रक्तचाप')) {
      return Icons.monitor_heart;
    }
    if (s.contains('sugar') || s.contains('diabetes') || s.contains('सुगर')) {
      return Icons.bloodtype;
    }
    if (s.contains('dressing') || s.contains('घाउ')) {
      return Icons.healing;
    }
    if (s.contains('injection') || s.contains('सुई')) {
      return Icons.vaccines;
    }
    if (s.contains('consult') || s.contains('परामर्श')) {
      return Icons.health_and_safety;
    }
    return Icons.medical_services;
  }

  Future<void> _directions(Map<String, dynamic> worker) async {
    final lat = _number(worker['latitude']);
    final lng = _number(worker['longitude']);

    if (lat == null || lng == null) {
      _message('स्वास्थ्यकर्मीको Location उपलब्ध छैन।');
      return;
    }

    final uri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1'
      '&destination=$lat,$lng&travelmode=driving',
    );

    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      _message('Direction खोल्न सकिएन।');
    }
  }

  void _message(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _requestBooking(Map<String, dynamic> worker) async {
    final workerId = (worker['uid'] ?? '').toString();
    final serviceName = (worker['primarySkill'] ?? 'स्वास्थ्य सेवा').toString();

    if (workerId.isEmpty) {
      _message('स्वास्थ्यकर्मीको विवरण उपलब्ध छैन।');
      return;
    }

    final phone = TextEditingController();
    final address = TextEditingController();
    final landmark = TextEditingController();
    final visitDate = TextEditingController();
    final visitTime = TextEditingController();
    final problem = TextEditingController();

    try {
      final details = await showDialog<Map<String, dynamic>>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: const Text('स्वास्थ्य सेवा Booking'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('सेवा: $serviceName'),
                  const SizedBox(height: 12),
                  TextField(
                    controller: phone,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'तपाईंको फोन नम्बर *',
                      prefixIcon: Icon(Icons.phone),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: address,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'घरको पूरा ठेगाना *',
                      prefixIcon: Icon(Icons.home),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: landmark,
                    decoration: const InputDecoration(
                      labelText: 'नजिकको चिन्ने ठाउँ (वैकल्पिक)',
                      prefixIcon: Icon(Icons.location_on),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: visitDate,
                    decoration: const InputDecoration(
                      labelText: 'सेवा चाहिने मिति *',
                      hintText: 'जस्तै: 2026-12-30',
                      prefixIcon: Icon(Icons.calendar_today),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: visitTime,
                    decoration: const InputDecoration(
                      labelText: 'सेवा चाहिने समय *',
                      hintText: 'जस्तै: बिहान १० बजे',
                      prefixIcon: Icon(Icons.access_time),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: problem,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'स्वास्थ्य समस्या वा आवश्यक सेवा *',
                      hintText: 'आफ्नो समस्या छोटकरीमा लेख्नुहोस्',
                      prefixIcon: Icon(Icons.medical_information),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'आपत्कालीन अवस्था भए घरमै सेवा नपर्खनुहोस्। '
                    'तुरुन्त अस्पताल वा एम्बुलेन्समा सम्पर्क गर्नुहोस्।',
                    style: TextStyle(
                      color: Colors.red,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('रद्द गर्नुहोस्'),
              ),
              FilledButton.icon(
                onPressed: () {
                  if (phone.text.trim().isEmpty ||
                      address.text.trim().isEmpty ||
                      visitDate.text.trim().isEmpty ||
                      visitTime.text.trim().isEmpty ||
                      problem.text.trim().isEmpty) {
                    ScaffoldMessenger.of(dialogContext).showSnackBar(
                      const SnackBar(
                        content: Text('ताराङ्कित सबै विवरण भर्नुहोस्।'),
                      ),
                    );
                    return;
                  }

                  Navigator.pop(dialogContext, {
                    'phone': phone.text.trim(),
                    'address': address.text.trim(),
                    'landmark': landmark.text.trim(),
                    'visitDate': visitDate.text.trim(),
                    'visitTime': visitTime.text.trim(),
                    'problem': problem.text.trim(),
                  });
                },
                icon: const Icon(Icons.send),
                label: const Text('Booking पठाउनुहोस्'),
              ),
            ],
          );
        },
      );

      if (details == null) return;

      await BookingService().createBooking(
        workerId: workerId,
        serviceName: serviceName,
        privateDetails: details,
      );

      if (!mounted) return;

      Navigator.of(context).pop();
      _message('तपाईंको स्वास्थ्य सेवा अनुरोध सफलतापूर्वक पठाइयो।');
    } catch (e) {
      _message('Booking पठाउन समस्या भयो: $e');
    } finally {
      phone.dispose();
      address.dispose();
      landmark.dispose();
      visitDate.dispose();
      visitTime.dispose();
      problem.dispose();
    }
  }

  void _showWorker(Map<String, dynamic> worker) {
    final name = (worker['displayName'] ?? 'स्वास्थ्यकर्मी').toString();
    final skill = (worker['primarySkill'] ?? 'उल्लेख छैन').toString();
    final city = (worker['city'] ?? 'उल्लेख छैन').toString();
    final distance = _workerDistance(worker);
    final online = worker['isOnline'] == true;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 27,
                      child: Icon(_skillIcon(skill), size: 28),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            style: const TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(skill),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.circle,
                      size: 12,
                      color: online ? Colors.green : Colors.grey,
                    ),
                    const SizedBox(width: 5),
                    Text(online ? 'Online' : 'Offline'),
                  ],
                ),
                const Divider(height: 28),
                Text('स्थान: $city'),
                Text(
                  'अनुभव: ${worker['experienceYears'] ?? 'उल्लेख छैन'} वर्ष',
                ),
                Text(
                  'सेवा शुल्क: ${worker['hourlyRate'] ?? 'सम्पर्क गर्नुहोस्'}',
                ),
                if (distance != null)
                  Text('तपाईंबाट दूरी: ${distance.toStringAsFixed(1)} km'),
                if ((worker['description'] ?? '').toString().isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(worker['description'].toString()),
                  ),
                const SizedBox(height: 18),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => _directions(worker),
                      icon: const Icon(Icons.directions),
                      label: const Text('बाटो हेर्नुहोस्'),
                    ),
                    FilledButton.icon(
                      onPressed: () => _requestBooking(worker),
                      icon: const Icon(Icons.event_available),
                      label: const Text('स्वास्थ्य सेवा माग्नुहोस्'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _categorySection(List<Map<String, dynamic>> workers) {
    final categories = <Map<String, dynamic>>[
      {
        'name': 'सबै सेवा',
        'icon': Icons.grid_view_rounded,
        'color': const Color(0xFF2196F3),
        'words': <String>[],
        'description': 'सबै उपलब्ध स्वास्थ्य सेवा र स्वास्थ्यकर्मी।'
      },
      {
        'name': 'चिकित्सकीय',
        'icon': Icons.medical_services_rounded,
        'color': const Color(0xFFEC407A),
        'words': [
          'डाक्टर',
          'doctor',
          'चिकित्सक',
          'परामर्श',
          'consultation',
          'बालरोग',
          'विशेषज्ञ'
        ],
        'description': 'डाक्टर, चिकित्सक तथा स्वास्थ्य परामर्श सेवा।'
      },
      {
        'name': 'नर्सिङ',
        'icon': Icons.health_and_safety_rounded,
        'color': const Color(0xFF66BB6A),
        'words': [
          'नर्स',
          'nurse',
          'nursing',
          'injection',
          'सुई',
          'iv',
          'सलाइन',
          'ड्रेसिङ',
          'dressing',
          'catheter',
          'anm',
          'ha',
          'cma'
        ],
        'description': 'नर्सिङ, सुई, ड्रेसिङ तथा घरमै उपलब्ध नर्सिङ सेवा।'
      },
      {
        'name': 'जाँच तथा ल्याब',
        'icon': Icons.biotech_rounded,
        'color': const Color(0xFFAB47BC),
        'words': [
          'bp',
          'blood pressure',
          'सुगर',
          'sugar',
          'lab',
          'ल्याब',
          'रगत',
          'blood test',
          'urine',
          'पिसाब',
          'जाँच'
        ],
        'description': 'रक्तचाप, सुगर, रगत तथा प्रयोगशाला जाँच सेवा।'
      },
      {
        'name': 'मातृ तथा शिशु',
        'icon': Icons.child_friendly_rounded,
        'color': const Color(0xFFFF7043),
        'words': [
          'गर्भवती',
          'pregnancy',
          'मातृ',
          'maternal',
          'सुत्केरी',
          'postnatal',
          'नवजात',
          'newborn',
          'शिशु',
          'स्तनपान',
          'खोप',
          'vaccination',
          'anm'
        ],
        'description': 'गर्भावस्था, सुत्केरी, नवजात शिशु तथा खोप सेवा।'
      },
      {
        'name': 'फिजियोथेरापी',
        'icon': Icons.accessibility_new_rounded,
        'color': const Color(0xFF26C6DA),
        'words': ['physio', 'फिजियो', 'rehabilitation', 'पुनर्स्थापना'],
        'description': 'शारीरिक व्यायाम तथा पुनर्स्थापना सेवा।'
      },
      {
        'name': 'अन्य स्वास्थ्य सेवा',
        'icon': Icons.medical_information_rounded,
        'color': const Color(0xFF5C6BC0),
        'words': [
          'पोषण',
          'nutrition',
          'मानसिक स्वास्थ्य',
          'mental health',
          'वृद्ध',
          'elderly',
          'प्राथमिक उपचार',
          'first aid',
          'home care',
          'घरमै सेवा',
          'dressing',
          'घाउ'
        ],
        'description': 'पोषण, प्राथमिक उपचार तथा अन्य स्वास्थ्य सेवा।'
      },
    ];

    int countFor(Map<String, dynamic> category) {
      final words = category['words'] as List<String>;
      if (words.isEmpty) return workers.length;
      return workers.where((worker) {
        final data =
            '${worker['primarySkill'] ?? ''} ${worker['services'] ?? ''}'
                .toLowerCase();
        return words.any((word) => data.contains(word.toLowerCase()));
      }).length;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'स्वास्थ्य सेवाका प्रकार',
          style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 5),
        const Text(
          'आफूलाई आवश्यक सेवा छानेर विवरण हेर्नुहोस्।',
          style: TextStyle(color: Colors.grey, fontSize: 13),
        ),
        const SizedBox(height: 14),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: categories.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            crossAxisSpacing: 10,
            mainAxisSpacing: 12,
            childAspectRatio: 0.92,
          ),
          itemBuilder: (context, index) {
            final category = categories[index];
            final color = category['color'] as Color;
            final selected = index == 0;

            return Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => CategoryDetailScreen(
                        category: category,
                        workers: workers,
                      ),
                    ),
                  );
                },
                child: Container(
                  decoration: BoxDecoration(
                    gradient: selected
                        ? const LinearGradient(
                            colors: [Color(0xFF2196F3), Color(0xFF00BCD4)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          )
                        : null,
                    color: selected ? null : Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: selected
                          ? Colors.transparent
                          : color.withValues(alpha: 0.18),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: color.withValues(alpha: 0.13),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 3, vertical: 10),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 49,
                        height: 49,
                        decoration: BoxDecoration(
                          color: selected
                              ? Colors.white.withValues(alpha: 0.20)
                              : color.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(15),
                        ),
                        child: Icon(
                          category['icon'] as IconData,
                          size: 28,
                          color: selected ? Colors.white : color,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        category['name'] as String,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.bold,
                          color:
                              selected ? Colors.white : const Color(0xFF263238),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${countFor(category)} सेवा प्रदायक',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 9,
                          color: selected ? Colors.white : Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _map(List<Map<String, dynamic>> workers) {
    final center = _position == null
        ? _defaultCenter
        : LatLng(_position!.latitude, _position!.longitude);

    final markers = <Marker>[];

    if (_position != null) {
      markers.add(
        Marker(
          point: center,
          width: 48,
          height: 48,
          child: const Icon(
            Icons.my_location,
            color: Colors.blue,
            size: 36,
          ),
        ),
      );
    }

    for (final worker in workers) {
      final lat = _number(worker['latitude']);
      final lng = _number(worker['longitude']);

      if (lat == null || lng == null) continue;

      final skill = (worker['primarySkill'] ?? '').toString();

      markers.add(
        Marker(
          point: LatLng(lat, lng),
          width: 48,
          height: 52,
          child: GestureDetector(
            onTap: () => _showWorker(worker),
            child: Column(
              children: [
                const Icon(
                  Icons.location_on,
                  color: Colors.red,
                  size: 37,
                ),
                Icon(_skillIcon(skill), size: 14),
              ],
            ),
          ),
        ),
      );
    }

    return SizedBox(
      height: 340,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: FlutterMap(
          options: MapOptions(
            initialCenter: center,
            initialZoom: 12,
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.example.local_gig_finder',
            ),
            MarkerLayer(markers: markers),
            RichAttributionWidget(
              attributions: [
                TextSourceAttribution(
                  '© OpenStreetMap contributors',
                  onTap: () => launchUrl(
                    Uri.parse('https://www.openstreetmap.org/copyright'),
                    mode: LaunchMode.externalApplication,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('स्वास्थ्य साथी'),
        actions: [
          IconButton(
            onPressed: _getLocation,
            tooltip: 'Refresh Location',
            icon: const Icon(Icons.my_location),
          ),
          IconButton(
            onPressed: _logout,
            tooltip: 'Logout',
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: WorkerService().availableWorkers(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text('Worker Load Error: ${snapshot.error}'),
              ),
            );
          }

          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          // केवल Approved र उपलब्ध कामदार
          final approved = snapshot.data!.where((worker) {
            return worker['isAvailable'] == true;
          }).toList();

          final query = _search.text.trim().toLowerCase();

          var filtered = approved.where((worker) {
            final name = (worker['displayName'] ?? '').toString().toLowerCase();
            final skill =
                (worker['primarySkill'] ?? '').toString().toLowerCase();
            final services =
                (worker['services'] ?? '').toString().toLowerCase();
            final city = (worker['city'] ?? '').toString().toLowerCase();

            final matchesSearch = name.contains(query) ||
                skill.contains(query) ||
                services.contains(query) ||
                city.contains(query);

            final categoryWords = <String, List<String>>{
              'चिकित्सकीय': [
                'डाक्टर',
                'doctor',
                'चिकित्सक',
                'परामर्श',
                'consultation',
                'बालरोग',
                'विशेषज्ञ'
              ],
              'नर्सिङ': [
                'नर्स',
                'nurse',
                'nursing',
                'injection',
                'सुई',
                'iv',
                'सलाइन',
                'ड्रेसिङ',
                'dressing',
                'catheter',
                'क्याथेटर'
              ],
              'जाँच तथा ल्याब': [
                'bp',
                'blood pressure',
                'सुगर',
                'sugar',
                'lab',
                'ल्याब',
                'रगत',
                'blood test',
                'urine',
                'पिसाब',
                'जाँच'
              ],
              'मातृ तथा शिशु': [
                'गर्भवती',
                'pregnancy',
                'मातृ',
                'maternal',
                'सुत्केरी',
                'postnatal',
                'नवजात',
                'newborn',
                'शिशु',
                'स्तनपान',
                'खोप',
                'vaccination',
                'anm'
              ],
              'फिजियोथेरापी': [
                'physio',
                'फिजियो',
                'rehabilitation',
                'पुनर्स्थापना'
              ],
              'अन्य स्वास्थ्य सेवा': [
                'पोषण',
                'nutrition',
                'मानसिक स्वास्थ्य',
                'mental health',
                'वृद्ध',
                'elderly',
                'प्राथमिक उपचार',
                'first aid',
                'home care',
                'घरमै सेवा'
              ],
            };

            final words = categoryWords[_selectedSkill];
            final matchesCategory = _selectedSkill == 'सबै सेवा' ||
                (words != null &&
                    words.any((word) =>
                        skill.contains(word.toLowerCase()) ||
                        services.contains(word.toLowerCase())));

            return matchesSearch && matchesCategory;
          }).toList();

          final nearbyCount = _position == null
              ? 0
              : approved.where((worker) {
                  final km = _workerDistance(worker);
                  return km != null && km <= 10;
                }).length;

          filtered.sort((a, b) {
            // Online कामदारलाई पहिले देखाउने
            final onlineA = a['isOnline'] == true;
            final onlineB = b['isOnline'] == true;

            if (onlineA != onlineB) {
              return onlineA ? -1 : 1;
            }

            // एउटै Status भए नजिकको कामदार पहिले
            final da = _workerDistance(a);
            final db = _workerDistance(b);

            if (da == null && db == null) return 0;
            if (da == null) return 1;
            if (db == null) return -1;

            return da.compareTo(db);
          });

          return ListView(
            padding: const EdgeInsets.all(14),
            children: [
              const Text(
                'आफ्नो नजिकको सेवा खोज्नुहोस्',
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              Card(
                color: Colors.red.shade50,
                child: const Padding(
                  padding: EdgeInsets.all(12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.warning_amber_rounded, color: Colors.red),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'आपत्कालीन सूचना: छाती दुख्ने, सास फेर्न गाह्रो हुने वा धेरै रक्तस्राव हुने अवस्थामा घरमै सेवा नपर्खनुहोस्। तुरुन्त नजिकको अस्पताल वा एम्बुलेन्समा सम्पर्क गर्नुहोस्।',
                          style: TextStyle(
                            color: Colors.red,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _search,
                decoration: const InputDecoration(
                  hintText:
                      'स्वास्थ्य सेवा, स्वास्थ्यकर्मी वा स्थान खोज्नुहोस्',
                  prefixIcon: Icon(Icons.search),
                  border: OutlineInputBorder(),
                ),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 16),
              _categorySection(approved),
              const SizedBox(height: 18),
              Card(
                child: ListTile(
                  leading: const Icon(
                    Icons.people_alt,
                    color: Colors.green,
                    size: 32,
                  ),
                  title: const Text('१० किलोमिटरभित्रका स्वास्थ्यकर्मी'),
                  subtitle: Text(
                    _position == null
                        ? 'पहिले आफ्नो Location खोल्नुहोस्'
                        : 'तपाईंको नजिक उपलब्ध कामदार',
                  ),
                  trailing: Text(
                    '$nearbyCount',
                    style: const TextStyle(
                      fontSize: 25,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'नजिकका स्वास्थ्यकर्मीको नक्सा',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _gettingLocation ? null : _getLocation,
                    icon: const Icon(Icons.my_location),
                    label: const Text('My Location'),
                  ),
                ],
              ),
              if (_locationError != null)
                Text(
                  _locationError!,
                  style: const TextStyle(color: Colors.red),
                ),
              if (_gettingLocation) const LinearProgressIndicator(),
              _map(approved),
              const SizedBox(height: 8),
              const Text(
                'निलो चिन्ह: तपाईंको स्थान  |  रातो चिन्ह: स्वास्थ्यकर्मी',
                style: TextStyle(fontSize: 12),
              ),
              const SizedBox(height: 18),
              Text(
                'उपलब्ध प्रमाणित कामदार (${filtered.length})',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              if (filtered.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(20),
                  child: Text(
                    'यस क्षेत्रमा प्रमाणित स्वास्थ्यकर्मी भेटिएनन्।',
                    textAlign: TextAlign.center,
                  ),
                ),
              ...filtered.map((worker) {
                final skill = (worker['primarySkill'] ?? '').toString();
                final distance = _workerDistance(worker);
                final online = worker['isOnline'] == true;

                return Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      child: Icon(_skillIcon(skill)),
                    ),
                    title: Text(
                      (worker['displayName'] ?? 'Service Provider').toString(),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '$skill • ${worker['city'] ?? 'स्थान उल्लेख छैन'}',
                        ),
                        Text(
                          distance == null
                              ? 'Location उपलब्ध छैन'
                              : '${distance.toStringAsFixed(1)} km टाढा',
                        ),
                        Text(
                          online ? 'Online' : 'Offline',
                          style: TextStyle(
                            color: online ? Colors.green : Colors.grey,
                          ),
                        ),
                      ],
                    ),
                    isThreeLine: true,
                    trailing: const Icon(Icons.arrow_forward_ios),
                    onTap: () => _showWorker(worker),
                  ),
                );
              }),
            ],
          );
        },
      ),
    );
  }
}

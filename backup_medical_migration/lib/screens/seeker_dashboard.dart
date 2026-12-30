import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/worker_service.dart';
import '../services/booking_service.dart';
import 'role_selection_screen.dart';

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
  String _selectedSkill = 'सबै सेवा';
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

    if (s.contains('plumb')) return Icons.plumbing;
    if (s.contains('electric')) return Icons.electrical_services;
    if (s.contains('clean')) return Icons.cleaning_services;
    if (s.contains('paint')) return Icons.format_paint;
    if (s.contains('carpenter') || s.contains('wood')) {
      return Icons.carpenter;
    }
    if (s.contains('cook') || s.contains('food')) return Icons.restaurant;
    if (s.contains('driver')) return Icons.local_taxi;
    if (s.contains('computer') || s.contains('it')) {
      return Icons.computer;
    }
    if (s.contains('repair') || s.contains('mechanic')) {
      return Icons.build;
    }
    if (s.contains('garden')) return Icons.grass;
    return Icons.home_repair_service;
  }

  Future<void> _callWorker(String phone) async {
    if (phone.trim().isEmpty) return;

    final uri = Uri(scheme: 'tel', path: phone.trim());

    if (!await launchUrl(uri)) {
      _message('फोन App खोल्न सकिएन।');
    }
  }

  Future<void> _smsWorker(String phone) async {
    if (phone.trim().isEmpty) return;

    final uri = Uri(scheme: 'sms', path: phone.trim());

    if (!await launchUrl(uri)) {
      _message('SMS App खोल्न सकिएन।');
    }
  }

  Future<void> _whatsappWorker(String phone) async {
    var number = phone.replaceAll(RegExp(r'[^0-9]'), '');

    if (number.startsWith('0')) {
      number = '977${number.substring(1)}';
    } else if (number.length == 10) {
      number = '977$number';
    }

    if (number.isEmpty) return;

    final uri = Uri.parse('https://wa.me/$number');

    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      _message('WhatsApp खोल्न सकिएन।');
    }
  }

  Future<void> _directions(Map<String, dynamic> worker) async {
    final lat = _number(worker['latitude']);
    final lng = _number(worker['longitude']);

    if (lat == null || lng == null) {
      _message('यो कामदारको Location उपलब्ध छैन।');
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
    final serviceName =
        (worker['primarySkill'] ?? 'General service').toString();

    if (workerId.isEmpty) {
      _message('कामदारको विवरण उपलब्ध छैन।');
      return;
    }

    try {
      await BookingService().createBooking(
        workerId: workerId,
        serviceName: serviceName,
      );

      if (!mounted) return;

      Navigator.of(context).pop();
      _message('तपाईंको Booking Request सफलतापूर्वक पठाइयो।');
    } catch (e) {
      _message('Booking पठाउन समस्या भयो: $e');
    }
  }

  void _showWorker(Map<String, dynamic> worker) {
    final name = (worker['displayName'] ?? 'सेवा प्रदायक').toString();
    final phone = (worker['phone'] ?? '').toString();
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
                Text('फोन: ${phone.isEmpty ? 'उपलब्ध छैन' : phone}'),
                Text(
                    'अनुभव: ${worker['experienceYears'] ?? 'उल्लेख छैन'} वर्ष'),
                Text(
                    'सेवा शुल्क: ${worker['hourlyRate'] ?? 'सम्पर्क गर्नुहोस्'}'),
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
                    FilledButton.icon(
                      onPressed:
                          phone.isEmpty ? null : () => _callWorker(phone),
                      icon: const Icon(Icons.call),
                      label: const Text('Call'),
                    ),
                    OutlinedButton.icon(
                      onPressed: phone.isEmpty ? null : () => _smsWorker(phone),
                      icon: const Icon(Icons.sms),
                      label: const Text('SMS'),
                    ),
                    OutlinedButton.icon(
                      onPressed:
                          phone.isEmpty ? null : () => _whatsappWorker(phone),
                      icon: const Icon(Icons.chat),
                      label: const Text('WhatsApp'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _directions(worker),
                      icon: const Icon(Icons.directions),
                      label: const Text('Get Direction'),
                    ),
                    FilledButton.icon(
                      onPressed: () => _requestBooking(worker),
                      icon: const Icon(Icons.event_available),
                      label: const Text('Request Service'),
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
    final counts = <String, int>{};

    for (final worker in workers) {
      final skill = (worker['primarySkill'] ?? 'अन्य सेवा').toString().trim();

      if (skill.isNotEmpty) {
        counts[skill] = (counts[skill] ?? 0) + 1;
      }
    }

    final categories = counts.keys.toList()..sort();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'सेवाका प्रकार र कामदार संख्या',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 112,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              _categoryCard(
                'सबै सेवा',
                workers.length,
                Icons.grid_view,
              ),
              ...categories.map(
                (skill) => _categoryCard(
                  skill,
                  counts[skill]!,
                  _skillIcon(skill),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _categoryCard(String title, int count, IconData icon) {
    final selected = _selectedSkill == title;

    return SizedBox(
      width: 112,
      child: Card(
        color: selected ? Theme.of(context).colorScheme.primaryContainer : null,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => setState(() => _selectedSkill = title),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 27),
                const SizedBox(height: 5),
                Text(
                  '$count',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11),
                ),
              ],
            ),
          ),
        ),
      ),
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
        title: const Text('Local Gig Finder'),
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
            return worker['verificationStatus'] == 'approved' &&
                worker['isAvailable'] == true;
          }).toList();

          final query = _search.text.trim().toLowerCase();

          var filtered = approved.where((worker) {
            final name = (worker['displayName'] ?? '').toString().toLowerCase();
            final skill =
                (worker['primarySkill'] ?? '').toString().toLowerCase();
            final city = (worker['city'] ?? '').toString().toLowerCase();

            final matchesSearch = name.contains(query) ||
                skill.contains(query) ||
                city.contains(query);

            final matchesCategory = _selectedSkill == 'सबै सेवा' ||
                worker['primarySkill'] == _selectedSkill;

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
              TextField(
                controller: _search,
                decoration: const InputDecoration(
                  hintText: 'सीप, सेवा वा स्थान खोज्नुहोस्',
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
                  title: const Text('१० किलोमिटरभित्रका कामदार'),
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
                    'नजिकका कामदारको नक्सा',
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
                'निलो चिन्ह: तपाईंको स्थान  |  रातो चिन्ह: सेवा प्रदायक',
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
                    'यस सेवामा प्रमाणित कामदार भेटिएनन्।',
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

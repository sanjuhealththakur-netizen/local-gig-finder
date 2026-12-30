import 'package:material_ui/material_ui.dart';
import '../services/worker_service.dart';
import 'phone_login_screen.dart';
import 'worker_detail_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String language = 'नेपाली';

  final categories = const [
    ('🔌', 'इलेक्ट्रिसियन', 'Electrician'),
    ('🚰', 'प्लम्बर', 'Plumber'),
    ('🧱', 'मिस्त्री', 'Mason'),
    ('🎨', 'पेन्टर', 'Painter'),
    ('🪚', 'कार्पेन्टर', 'Carpenter'),
    ('🧹', 'घर सफाइ', 'Cleaning'),
  ];

  final TextEditingController searchController = TextEditingController();

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final nepali = language == 'नेपाली';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Local Gig Finder'),
        actions: [
          DropdownButton<String>(
            value: language,
            underline: const SizedBox(),
            items: const [
              DropdownMenuItem(
                value: 'नेपाली',
                child: Text('नेपाली'),
              ),
              DropdownMenuItem(
                value: 'English',
                child: Text('English'),
              ),
            ],
            onChanged: (value) {
              if (value != null) {
                setState(() => language = value);
              }
            },
          ),
          IconButton(
            icon: const Icon(Icons.account_circle_outlined),
            onPressed: _openLogin,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            nepali
                ? 'तपाईंलाई कस्तो सेवा चाहिन्छ?'
                : 'What service do you need?',
            style: Theme.of(context)
                .textTheme
                .headlineSmall
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: searchController,
            decoration: InputDecoration(
              hintText: nepali
                  ? 'सेवा वा कामदार खोज्नुहोस्'
                  : 'Search services or workers',
              prefixIcon: const Icon(Icons.search),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
          const SizedBox(height: 22),
          Text(
            nepali ? 'सेवाका प्रकार' : 'Service categories',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 3,
            childAspectRatio: 1.12,
            children: categories.map((category) {
              return Card(
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () {
                    setState(() {
                      searchController.text =
                          nepali ? category.$2 : category.$3;
                    });
                  },
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        category.$1,
                        style: const TextStyle(fontSize: 28),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        nepali ? category.$2 : category.$3,
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: Text(
                  nepali ? 'नजिकका कामदार' : 'Nearby workers',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              IconButton(
                onPressed: _requestLocation,
                icon: const Icon(Icons.my_location),
              ),
            ],
          ),
          StreamBuilder<List<Map<String, dynamic>>>(
            stream: WorkerService().availableWorkers(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: CircularProgressIndicator(),
                );
              }

              if (snapshot.hasError) {
                return Text(
                  nepali
                      ? 'कामदार लोड गर्न समस्या भयो।'
                      : 'Unable to load workers.',
                );
              }

              final workers = snapshot.data ?? [];

              if (workers.isEmpty) {
                return Text(
                  nepali
                      ? 'अहिले कामदार देखिएनन्। पछि फेरि प्रयास गर्नुहोस्।'
                      : 'No workers listed yet. Please check back soon.',
                );
              }

              return Column(
                children: workers.map((worker) {
                  return Card(
                    child: ListTile(
                      leading: const CircleAvatar(
                        child: Icon(Icons.handyman),
                      ),
                      title: Text(
                        worker['displayName'] ?? 'Service provider',
                      ),
                      subtitle: Text(
                        '${worker['primarySkill'] ?? 'General'} • '
                        '${worker['verificationStatus'] ?? 'pending'}',
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => WorkerDetailScreen(
                              worker: worker,
                            ),
                          ),
                        );
                      },
                    ),
                  );
                }).toList(),
              );
            },
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: _openLogin,
            icon: const Icon(Icons.login),
            label: Text(
              nepali ? 'फोन नम्बरबाट लगइन' : 'Sign in with phone',
            ),
          ),
        ],
      ),
    );
  }

  void _openLogin() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const PhoneLoginScreen(),
      ),
    );
  }

  Future<void> _requestLocation() async {
    try {
      await WorkerService().requestLocationPermission();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Location permission checked'),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$error')),
      );
    }
  }
}

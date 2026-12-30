import 'package:material_ui/material_ui.dart';
import 'worker_detail_screen.dart';

class CategoryDetailScreen extends StatelessWidget {
  final Map<String, dynamic> category;
  final List<Map<String, dynamic>> workers;

  const CategoryDetailScreen({
    super.key,
    required this.category,
    required this.workers,
  });

  @override
  Widget build(BuildContext context) {
    final name = category['name'] as String;
    final words = (category['words'] as List).cast<String>();
    final color = category['color'] as Color;

    final filtered = workers.where((worker) {
      if (worker['isAvailable'] != true) return false;
      if (words.isEmpty) return true;

      final data = '${worker['primarySkill'] ?? ''} ${worker['services'] ?? ''}'
          .toLowerCase();

      return words.any((word) => data.contains(word.toLowerCase()));
    }).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: AppBar(
        title: Text(name),
        backgroundColor: color,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [color, color.withValues(alpha: 0.75)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(category['icon'] as IconData,
                    color: Colors.white, size: 42),
                const SizedBox(height: 12),
                Text(
                  name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 23,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  category['description'] as String,
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                ),
                const SizedBox(height: 12),
                Text(
                  '${filtered.length} जना उपलब्ध सेवा प्रदायक',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const Text(
            'उपलब्ध स्वास्थ्यकर्मीहरू',
            style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          if (filtered.isEmpty)
            Container(
              padding: const EdgeInsets.all(25),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Column(
                children: [
                  Icon(Icons.search_off, size: 48, color: Colors.grey),
                  SizedBox(height: 10),
                  Text(
                    'यस सेवामा अहिले स्वास्थ्यकर्मी उपलब्ध छैनन्।',
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: 5),
                  Text(
                    'पछि फेरि प्रयास गर्नुहोस्।',
                    style: TextStyle(color: Colors.grey, fontSize: 12),
                  ),
                ],
              ),
            ),
          ...filtered.map((worker) {
            final skill =
                (worker['primarySkill'] ?? 'स्वास्थ्य सेवा').toString();
            final online = worker['isOnline'] == true;

            return Card(
              color: Colors.white,
              elevation: 2,
              margin: const EdgeInsets.only(bottom: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
              child: ListTile(
                contentPadding: const EdgeInsets.all(12),
                leading: CircleAvatar(
                  radius: 26,
                  backgroundColor: color.withValues(alpha: 0.12),
                  child: Icon(Icons.medical_services, color: color),
                ),
                title: Text(
                  (worker['displayName'] ?? 'स्वास्थ्यकर्मी').toString(),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 5),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(skill),
                      Text(
                        (worker['city'] ?? 'स्थान उल्लेख छैन').toString(),
                      ),
                      Text(
                        online ? '● Online' : '● Offline',
                        style: TextStyle(
                          color: online ? Colors.green : Colors.grey,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                isThreeLine: true,
                trailing: const Icon(Icons.arrow_forward_ios, size: 17),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => WorkerDetailScreen(worker: worker),
                    ),
                  );
                },
              ),
            );
          }),
        ],
      ),
    );
  }
}

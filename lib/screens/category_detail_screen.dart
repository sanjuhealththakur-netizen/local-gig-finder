import 'package:material_ui/material_ui.dart';
import '../services/booking_service.dart';

class CategoryDetailScreen extends StatelessWidget {
  final Map<String, dynamic> category;
  final List<Map<String, dynamic>> workers;

  const CategoryDetailScreen({
    super.key,
    required this.category,
    required this.workers,
  });

  Future<void> _requestBooking(
    BuildContext context,
    Map<String, dynamic> worker,
  ) async {
    final phone = TextEditingController();
    final address = TextEditingController();
    final landmark = TextEditingController();
    final visitDate = TextEditingController();
    final visitTime = TextEditingController();
    final problem = TextEditingController();

    try {
      final details = await showDialog<Map<String, String>>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('बिरामीको विवरण भर्नुहोस्'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'स्वास्थ्यकर्मी: ${worker['displayName'] ?? 'स्वास्थ्यकर्मी'}',
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: phone,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'फोन नम्बर *',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: address,
                  decoration: const InputDecoration(
                    labelText: 'पूरा ठेगाना *',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: landmark,
                  decoration: const InputDecoration(
                    labelText: 'चिन्ने ठाउँ',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: visitDate,
                  decoration: const InputDecoration(
                    labelText: 'सेवा लिने मिति *',
                    hintText: 'YYYY-MM-DD',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: visitTime,
                  decoration: const InputDecoration(
                    labelText: 'सेवा लिने समय *',
                    hintText: 'उदाहरण: बिहान १० बजे',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: problem,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'स्वास्थ्य समस्या तथा आवश्यक सेवा *',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'आपत्कालीन अवस्थामा घरमै सेवा नपर्खनुहोस्।',
                  style: TextStyle(color: Colors.red, fontSize: 12),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('रद्द'),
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
                      content: Text('सबै अनिवार्य विवरण भर्नुहोस्।'),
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
        ),
      );

      if (details == null) return;

      await BookingService().createBooking(
        workerId: worker['uid'].toString(),
        serviceName: (worker['primarySkill'] ?? category['name']).toString(),
        privateDetails: details,
      );

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('तपाईंको Booking Request सफलतापूर्वक पठाइयो।'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Booking पठाउन समस्या भयो: $e')),
        );
      }
    } finally {
      phone.dispose();
      address.dispose();
      landmark.dispose();
      visitDate.dispose();
      visitTime.dispose();
      problem.dispose();
    }
  }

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
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [color, color.withValues(alpha: 0.75)],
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
                Text(
                  category['description'] as String,
                  style: const TextStyle(color: Colors.white),
                ),
                const SizedBox(height: 12),
                Text(
                  '${filtered.length} जना उपलब्ध स्वास्थ्यकर्मी',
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
            const Padding(
              padding: EdgeInsets.all(25),
              child: Text(
                'यस सेवामा अहिले स्वास्थ्यकर्मी उपलब्ध छैनन्।',
                textAlign: TextAlign.center,
              ),
            ),
          ...filtered.map((worker) {
            final skill =
                (worker['primarySkill'] ?? 'स्वास्थ्य सेवा').toString();
            final online = worker['isOnline'] == true;

            return Card(
              color: Colors.white,
              margin: const EdgeInsets.only(bottom: 12),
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
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(skill),
                    Text((worker['city'] ?? 'स्थान उल्लेख छैन').toString()),
                    Text(
                      online ? '● Online' : '● Offline',
                      style: TextStyle(
                        color: online ? Colors.green : Colors.grey,
                      ),
                    ),
                    const SizedBox(height: 8),
                    FilledButton.icon(
                      onPressed: () => _requestBooking(context, worker),
                      icon: const Icon(Icons.event_available),
                      label: const Text('विवरण भरेर Booking गर्नुहोस्'),
                    ),
                  ],
                ),
                isThreeLine: true,
              ),
            );
          }),
        ],
      ),
    );
  }
}

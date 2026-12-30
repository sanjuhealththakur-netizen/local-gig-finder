import 'package:material_ui/material_ui.dart';
import '../services/booking_service.dart';

class WorkerDetailScreen extends StatelessWidget {
  final Map<String, dynamic> worker;
  const WorkerDetailScreen({super.key, required this.worker});
  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(title: const Text('Worker profile')),
      body: Padding(
          padding: const EdgeInsets.all(20),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const CircleAvatar(radius: 38, child: Icon(Icons.person, size: 40)),
            const SizedBox(height: 12),
            Text(worker['displayName'] ?? 'Worker',
                style: Theme.of(context).textTheme.headlineSmall),
            Text(worker['primarySkill'] ?? 'Service provider'),
            Text('Verification: ${worker['verificationStatus'] ?? 'pending'}'),
            Text('Rating: ${worker['averageRating'] ?? 'New'}'),
            const Spacer(),
            SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                    onPressed: () async {
                      try {
                        await BookingService().createBooking(
                            workerId: worker['uid'],
                            serviceName:
                                worker['primarySkill'] ?? 'General service');
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                  content: Text('Booking request sent')));
                        }
                      } catch (e) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context)
                              .showSnackBar(SnackBar(content: Text('$e')));
                        }
                      }
                    },
                    icon: const Icon(Icons.event_available),
                    label: const Text('Request booking'))),
          ])));
}

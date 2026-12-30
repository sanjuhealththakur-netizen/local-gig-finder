import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

class ProviderBookingRequests extends StatelessWidget {
  const ProviderBookingRequests({super.key});

  Future<void> _updateStatus(
    BuildContext context,
    String bookingId,
    String status,
  ) async {
    try {
      await FirebaseFirestore.instance
          .collection('bookings')
          .doc(bookingId)
          .update({
        'status': status,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Booking Status Update भयो।')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Update गर्न समस्या भयो: $e')),
        );
      }
    }
  }

  String _statusText(String status) {
    switch (status) {
      case 'requested':
        return 'नयाँ Request';
      case 'accepted':
        return 'स्वीकार गरिएको';
      case 'rejected':
        return 'अस्वीकार गरिएको';
      case 'in_progress':
        return 'काम हुँदैछ';
      case 'completed':
        return 'काम सम्पन्न';
      case 'cancelled':
        return 'रद्द गरिएको';
      default:
        return status;
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const SizedBox.shrink();
    }

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 16),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.book_online, color: Colors.blue),
                SizedBox(width: 8),
                Text(
                  'Booking Requests',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const Divider(),
            StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('bookings')
                  .where('workerId', isEqualTo: user.uid)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Text('Error: ${snapshot.error}');
                }

                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                final bookings = snapshot.data?.docs ?? [];

                if (bookings.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.all(16),
                    child: Center(
                      child: Text('अहिलेसम्म कुनै Booking Request आएको छैन।'),
                    ),
                  );
                }

                bookings.sort((a, b) {
                  final ad = a.data()['createdAt'] as Timestamp?;
                  final bd = b.data()['createdAt'] as Timestamp?;
                  return (bd?.millisecondsSinceEpoch ?? 0)
                      .compareTo(ad?.millisecondsSinceEpoch ?? 0);
                });

                return Column(
                  children: bookings.map((doc) {
                    final data = doc.data();
                    final status = (data['status'] ?? 'requested').toString();
                    final service = (data['serviceName'] ?? 'सेवा').toString();

                    return Card(
                      color:
                          Theme.of(context).colorScheme.surfaceContainerHighest,
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              service,
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text('Customer ID: ${data['customerId'] ?? '-'}'),
                            Text('Status: ${_statusText(status)}'),
                            const SizedBox(height: 10),
                            if (status == 'requested' ||
                                status == 'accepted' ||
                                status == 'in_progress' ||
                                status == 'completed')
                              StreamBuilder<
                                  DocumentSnapshot<Map<String, dynamic>>>(
                                stream: FirebaseFirestore.instance
                                    .collection('bookings')
                                    .doc(doc.id)
                                    .collection('private')
                                    .doc('customerDetails')
                                    .snapshots(),
                                builder: (context, detailSnapshot) {
                                  if (detailSnapshot.hasError) {
                                    return const Text(
                                      'निजी विवरण पढ्न सकिएन।',
                                    );
                                  }

                                  if (!detailSnapshot.hasData) {
                                    return const Padding(
                                      padding: EdgeInsets.all(8),
                                      child: CircularProgressIndicator(),
                                    );
                                  }

                                  final details = detailSnapshot.data?.data();

                                  if (details == null) {
                                    return const Text(
                                      'बिरामीको विवरण उपलब्ध छैन।',
                                    );
                                  }

                                  return Container(
                                    width: double.infinity,
                                    margin: const EdgeInsets.only(bottom: 12),
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color:
                                          Theme.of(context).colorScheme.surface,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .outlineVariant,
                                      ),
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Text(
                                          'बिरामीको निजी विवरण',
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 16,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          'फोन: ${details['phone'] ?? '-'}',
                                        ),
                                        Text(
                                          'ठेगाना: ${details['address'] ?? '-'}',
                                        ),
                                        Text(
                                          'चिन्ने ठाउँ: ${details['landmark'] ?? '-'}',
                                        ),
                                        Text(
                                          'मिति: ${details['visitDate'] ?? '-'}',
                                        ),
                                        Text(
                                          'समय: ${details['visitTime'] ?? '-'}',
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          'स्वास्थ्य समस्या: ${details['problem'] ?? '-'}',
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              ),
                            if (status == 'requested')
                              Wrap(
                                spacing: 8,
                                children: [
                                  FilledButton.icon(
                                    onPressed: () => _updateStatus(
                                      context,
                                      doc.id,
                                      'accepted',
                                    ),
                                    icon: const Icon(Icons.check),
                                    label: const Text('Accept'),
                                  ),
                                  OutlinedButton.icon(
                                    onPressed: () => _updateStatus(
                                      context,
                                      doc.id,
                                      'rejected',
                                    ),
                                    icon: const Icon(Icons.close),
                                    label: const Text('Reject'),
                                  ),
                                ],
                              ),
                            if (status == 'accepted')
                              FilledButton.icon(
                                onPressed: () => _updateStatus(
                                  context,
                                  doc.id,
                                  'in_progress',
                                ),
                                icon: const Icon(Icons.play_arrow),
                                label: const Text('काम सुरु गर्नुहोस्'),
                              ),
                            if (status == 'in_progress')
                              FilledButton.icon(
                                onPressed: () => _updateStatus(
                                  context,
                                  doc.id,
                                  'completed',
                                ),
                                icon: const Icon(Icons.done_all),
                                label: const Text('काम सम्पन्न गर्नुहोस्'),
                              ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

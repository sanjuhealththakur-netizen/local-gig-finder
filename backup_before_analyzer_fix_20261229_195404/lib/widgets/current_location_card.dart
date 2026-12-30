import 'package:material_ui/material_ui.dart';
import 'package:geolocator/geolocator.dart';

import '../services/worker_service.dart';

class CurrentLocationCard extends StatefulWidget {
  final ValueChanged<Position>? onPosition;

  const CurrentLocationCard({super.key, this.onPosition});

  @override
  State<CurrentLocationCard> createState() => _CurrentLocationCardState();
}

class _CurrentLocationCardState extends State<CurrentLocationCard> {
  Position? _position;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _getLocation();
  }

  Future<void> _getLocation() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final position = await WorkerService().requestLocationPermission();

      if (!mounted) return;

      setState(() => _position = position);
      widget.onPosition?.call(position);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.location_on,
                  color: Color(0xFF176B57),
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'मेरो Current Location',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: _loading ? null : _getLocation,
                  icon: const Icon(Icons.refresh),
                  tooltip: 'Refresh Location',
                ),
              ],
            ),
            if (_loading)
              const LinearProgressIndicator()
            else if (_position != null) ...[
              Text('Latitude: ${_position!.latitude}'),
              Text('Longitude: ${_position!.longitude}'),
              Text(
                'Accuracy: ${_position!.accuracy.toStringAsFixed(1)} meters',
              ),
            ] else
              Text(
                _error ?? 'Location उपलब्ध छैन।',
                style: const TextStyle(color: Colors.red),
              ),
            const SizedBox(height: 6),
            TextButton.icon(
              onPressed: _loading ? null : _getLocation,
              icon: const Icon(Icons.my_location),
              label: const Text('Get Current Location'),
            ),
          ],
        ),
      ),
    );
  }
}

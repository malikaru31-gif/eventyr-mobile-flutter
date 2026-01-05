import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import '../../services/supabase_service.dart';
import '../../services/location_service.dart';
import '../../models/track_point.dart';

class RecordTrainingScreen extends StatefulWidget {
  const RecordTrainingScreen({super.key});

  @override
  State<RecordTrainingScreen> createState() => _RecordTrainingScreenState();
}

class _RecordTrainingScreenState extends State<RecordTrainingScreen> {
  bool _isRecording = false;
  bool _isPaused = false;
  final List<TrackPoint> _trackPoints = [];
  final List<Map<String, dynamic>> _heartRateData = [];
  StreamSubscription<Position>? _positionSubscription;
  DateTime? _startTime;
  Position? _currentPosition;

  final Set<Polyline> _polylines = {};
  final Set<Marker> _markers = {};

  @override
  void dispose() {
    _positionSubscription?.cancel();
    super.dispose();
  }

  Future<void> _startRecording() async {
    final hasPermission = await LocationService.checkAndRequestPermission();
    if (!hasPermission) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Location permission denied')),
        );
      }
      return;
    }

    setState(() {
      _isRecording = true;
      _isPaused = false;
      _trackPoints.clear();
      _heartRateData.clear();
      _startTime = DateTime.now();
    });

    _positionSubscription = LocationService.getPositionStream().listen(
      (position) {
        if (!_isPaused) {
          setState(() {
            _currentPosition = position;
            _trackPoints.add(
              TrackPoint(
                lat: position.latitude,
                lng: position.longitude,
                timestamp: DateTime.now(),
                speed: position.speed,
                heading: position.heading,
                altitude: position.altitude,
              ),
            );
          });
          _updateMap();
        }
      },
    );
  }

  void _pauseRecording() {
    setState(() {
      _isPaused = true;
    });
  }

  void _resumeRecording() {
    setState(() {
      _isPaused = false;
    });
  }

  void _stopRecording() {
    _positionSubscription?.cancel();
    setState(() {
      _isRecording = false;
      _isPaused = false;
    });

    if (_trackPoints.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No GPS data recorded')),
      );
      return;
    }

    _showSaveDialog();
  }

  void _updateMap() {
    if (_trackPoints.length < 2) return;

    _polylines.clear();
    _polylines.add(
      Polyline(
        polylineId: const PolylineId('track'),
        points: _trackPoints
            .map((p) => LatLng(p.lat, p.lng))
            .toList(),
        color: Colors.blue,
        width: 4,
      ),
    );

    if (_currentPosition != null) {
      _markers.clear();
      _markers.add(
        Marker(
          markerId: const MarkerId('current'),
          position: LatLng(
            _currentPosition!.latitude,
            _currentPosition!.longitude,
          ),
        ),
      );
    }

    setState(() {});
  }

  double _calculateDistance() {
    if (_trackPoints.length < 2) return 0;

    double totalDistance = 0;
    for (int i = 1; i < _trackPoints.length; i++) {
      totalDistance += LocationService.calculateDistance(
        _trackPoints[i - 1].lat,
        _trackPoints[i - 1].lng,
        _trackPoints[i].lat,
        _trackPoints[i].lng,
      );
    }
    return totalDistance;
  }

  Duration _getDuration() {
    if (_startTime == null || _trackPoints.isEmpty) {
      return Duration.zero;
    }
    return DateTime.now().difference(_startTime!);
  }

  Future<void> _showSaveDialog() async {
    final controller = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Save Training Session'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: controller,
              decoration: const InputDecoration(
                labelText: 'Session Name',
                hintText: 'e.g., Morning Training',
              ),
            ),
            const SizedBox(height: 16),
            Text('Distance: ${(_calculateDistance() / 1000).toStringAsFixed(2)} km'),
            Text('Duration: ${_formatDuration(_getDuration())}'),
            Text('Points: ${_trackPoints.length}'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (confirmed == true && controller.text.trim().isNotEmpty) {
      await _saveActivity(controller.text.trim());
    }
  }

  Future<void> _saveActivity(String sessionName) async {
    try {
      final user = SupabaseService.client.auth.currentUser;
      if (user == null) return;

      final distance = _calculateDistance();
      final duration = _getDuration();
      final startTime = _startTime!;

      // Calculate average speed
      final speeds = _trackPoints
          .where((p) => p.speed != null && p.speed! > 0)
          .map((p) => p.speed!)
          .toList();
      final avgSpeed = speeds.isEmpty
          ? distance / duration.inSeconds
          : speeds.reduce((a, b) => a + b) / speeds.length;

      // Calculate heart rate stats
      final hrValues = _heartRateData.map((h) => h['bpm'] as int).toList();
      final avgHR = hrValues.isEmpty
          ? null
          : hrValues.reduce((a, b) => a + b) ~/ hrValues.length;
      final maxHR = hrValues.isEmpty ? null : hrValues.reduce((a, b) => a > b ? a : b);

      // Create polyline string
      final polyline = _trackPoints.map((p) => '${p.lat},${p.lng}').join(';');

      await SupabaseService.client.from('activities').insert({
        'user_id': user.id,
        'provider': 'manual',
        'provider_activity_id': DateTime.now().millisecondsSinceEpoch,
        'name': sessionName,
        'sport_type': 'Sailing',
        'start_at': startTime.toIso8601String(),
        'moving_time': duration.inSeconds,
        'elapsed_time': duration.inSeconds,
        'distance_m': distance.round(),
        'avg_hr': avgHR,
        'max_hr': maxHR,
        'avg_speed': avgSpeed,
        'max_speed': speeds.isEmpty ? null : speeds.reduce((a, b) => a > b ? a : b),
        'summary_polyline': polyline,
        'start_latlng': [_trackPoints.first.lat, _trackPoints.first.lng],
        'end_latlng': [_trackPoints.last.lat, _trackPoints.last.lng],
        'raw': {
          'track_points': _trackPoints.map((p) => p.toJson()).toList(),
          'heart_rate_data': _heartRateData,
        },
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Training session saved!')),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving: $e')),
        );
      }
    }
  }

  String _formatDuration(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    final seconds = duration.inSeconds.remainder(60);

    if (hours > 0) {
      return '${hours}h ${minutes}m ${seconds}s';
    } else if (minutes > 0) {
      return '${minutes}m ${seconds}s';
    } else {
      return '${seconds}s';
    }
  }

  Future<void> _addHeartRate() async {
    final controller = TextEditingController();
    final bpm = await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add Heart Rate'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Heart Rate (bpm)',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final value = int.tryParse(controller.text);
              if (value != null && value > 40 && value < 220) {
                Navigator.pop(context, value);
              }
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );

    if (bpm != null && _isRecording && !_isPaused) {
      setState(() {
        _heartRateData.add({
          'bpm': bpm,
          't': DateTime.now().toIso8601String(),
        });
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final initialPosition = _currentPosition != null
        ? LatLng(_currentPosition!.latitude, _currentPosition!.longitude)
        : const LatLng(52.3702, 4.8952);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Record Training'),
      ),
      body: Column(
        children: [
          if (_isRecording && _trackPoints.isNotEmpty)
            Expanded(
              child: GoogleMap(
                initialCameraPosition: CameraPosition(
                  target: initialPosition,
                  zoom: 15,
                ),
                onMapCreated: (controller) {
                  // Map controller available if needed
                },
                polylines: _polylines,
                markers: _markers,
                myLocationEnabled: true,
              ),
            )
          else
            Expanded(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.sailing,
                      size: 64,
                      color: Colors.grey.shade400,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Ready to Record',
                      style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
            ),
          if (_isRecording)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 4,
                    offset: const Offset(0, -2),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _isPaused ? Colors.grey : Colors.red,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        _isPaused ? 'PAUSED' : 'RECORDING',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildStatCard('Distance', '${(_calculateDistance() / 1000).toStringAsFixed(2)} km'),
                      _buildStatCard('Duration', _formatDuration(_getDuration())),
                      _buildStatCard('Points', '${_trackPoints.length}'),
                      _buildStatCard(
                        'HR',
                        _heartRateData.isEmpty
                            ? '—'
                            : '${(_heartRateData.map((h) => h['bpm'] as int).reduce((a, b) => a + b) / _heartRateData.length).round()}',
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      if (_isPaused)
                        ElevatedButton.icon(
                          onPressed: _resumeRecording,
                          icon: const Icon(Icons.play_arrow),
                          label: const Text('Resume'),
                        )
                      else
                        ElevatedButton.icon(
                          onPressed: _pauseRecording,
                          icon: const Icon(Icons.pause),
                          label: const Text('Pause'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.orange,
                          ),
                        ),
                      ElevatedButton.icon(
                        onPressed: _isRecording && !_isPaused ? _addHeartRate : null,
                        icon: const Icon(Icons.favorite),
                        label: const Text('Add HR'),
                      ),
                      ElevatedButton.icon(
                        onPressed: _stopRecording,
                        icon: const Icon(Icons.stop),
                        label: const Text('Stop'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ),
      floatingActionButton: !_isRecording
          ? FloatingActionButton.extended(
              onPressed: _startRecording,
              icon: const Icon(Icons.play_arrow),
              label: const Text('Start Recording'),
            )
          : null,
    );
  }

  Widget _buildStatCard(String label, String value) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey.shade600,
          ),
        ),
      ],
    );
  }
}


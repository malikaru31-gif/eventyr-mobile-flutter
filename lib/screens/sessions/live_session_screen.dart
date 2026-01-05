import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import '../../services/supabase_service.dart';
import '../../services/location_service.dart';
import '../../models/session.dart';
import '../../models/session_mark.dart';

class LiveSessionScreen extends StatefulWidget {
  final String sessionId;

  const LiveSessionScreen({
    super.key,
    required this.sessionId,
  });

  @override
  State<LiveSessionScreen> createState() => _LiveSessionScreenState();
}

class _LiveSessionScreenState extends State<LiveSessionScreen> {
  GoogleMapController? _mapController;
  Session? _session;
  List<SessionMark> _marks = [];
  Position? _currentPosition;
  StreamSubscription<Position>? _positionSubscription;
  bool _isLoading = true;
  bool _markMode = false;

  final Set<Marker> _markers = {};
  final Set<Polyline> _polylines = {};

  @override
  void initState() {
    super.initState();
    _loadSession();
    _startLocationTracking();
  }

  @override
  void dispose() {
    _positionSubscription?.cancel();
    super.dispose();
  }

  Future<void> _loadSession() async {
    try {
      final sessionResponse = await SupabaseService.client
          .from('sessions')
          .select('*')
          .eq('id', widget.sessionId)
          .single();

      setState(() {
        _session = Session.fromJson(sessionResponse);
      });

      await _loadMarks();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading session: $e')),
        );
        setState(() {
          _isLoading = false;
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _loadMarks() async {
    try {
      final marksResponse = await SupabaseService.client
          .from('session_marks')
          .select('*')
          .eq('session_id', widget.sessionId)
          .order('t', ascending: true)
          .limit(100);

      if (mounted) {
        setState(() {
          _marks = (marksResponse as List)
              .map((json) => SessionMark.fromJson(json))
              .toList();
        });

        _updateMarkers();
      }
    } catch (e) {
      if (mounted) {
        print('Error loading marks: $e');
      }
    }
  }


  void _updateMarkers() {
    _markers.clear();

    // Add waypoint markers
    for (var mark in _marks) {
      if (mark.kind == 'mark') {
        _markers.add(
          Marker(
            markerId: MarkerId(mark.id),
            position: LatLng(mark.lat, mark.lng),
            infoWindow: InfoWindow(title: mark.label ?? 'Waypoint'),
            icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue),
          ),
        );
      } else if (mark.kind == 'wind') {
        _markers.add(
          Marker(
            markerId: MarkerId(mark.id),
            position: LatLng(mark.lat, mark.lng),
            infoWindow: InfoWindow(title: 'Wind ${mark.label ?? ''}'),
            icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
          ),
        );
      }
    }

    // Add current position marker
    if (_currentPosition != null) {
      _markers.add(
        Marker(
          markerId: const MarkerId('current_position'),
          position: LatLng(
            _currentPosition!.latitude,
            _currentPosition!.longitude,
          ),
          infoWindow: const InfoWindow(title: 'Your Position'),
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
        ),
      );
    }

    setState(() {});
  }

  Future<void> _startLocationTracking() async {
    try {
      final hasPermission = await LocationService.checkAndRequestPermission();
      if (!hasPermission) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Location permission denied')),
          );
        }
        return;
      }

      _positionSubscription = LocationService.getPositionStream().listen(
        (position) {
          if (mounted) {
            setState(() {
              _currentPosition = position;
            });
            _updateMarkers();
            _moveCameraToPosition(position);
          }
        },
        onError: (error) {
          if (mounted) {
            print('Location tracking error: $error');
          }
        },
      );
    } catch (e) {
      if (mounted) {
        print('Error starting location tracking: $e');
      }
    }
  }

  void _moveCameraToPosition(Position position) {
    _mapController?.animateCamera(
      CameraUpdate.newLatLng(
        LatLng(position.latitude, position.longitude),
      ),
    );
  }

  Future<void> _addMark(LatLng position) async {
    final user = SupabaseService.client.auth.currentUser;
    if (user == null) return;

    final label = await _showMarkLabelDialog();
    if (label == null) return;

    try {
      await SupabaseService.client.from('session_marks').insert({
        'session_id': widget.sessionId,
        'created_by': user.id,
        'kind': 'mark',
        'label': label,
        'lat': position.latitude,
        'lng': position.longitude,
      });

      await _loadMarks();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error adding mark: $e')),
        );
      }
    }
  }

  Future<String?> _showMarkLabelDialog() async {
    final controller = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Waypoint Label'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            hintText: 'Enter label (optional)',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, null),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  Future<int?> _showWindDirectionDialog() async {
    final controller = TextEditingController();
    return showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Wind Direction'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Degrees (0-360)',
                hintText: 'Enter wind direction in degrees',
                suffixText: '°',
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              '0° = North, 90° = East, 180° = South, 270° = West',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, null),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              final text = controller.text.trim();
              if (text.isEmpty) {
                Navigator.pop(context, null);
                return;
              }
              final degrees = int.tryParse(text);
              if (degrees == null || degrees < 0 || degrees > 360) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Please enter a valid number between 0 and 360'),
                  ),
                );
                return;
              }
              Navigator.pop(context, degrees);
            },
            child: const Text('Record'),
          ),
        ],
      ),
    );
  }

  Future<void> _addWindDirection() async {
    final user = SupabaseService.client.auth.currentUser;
    if (user == null) return;

    // Show dialog first - let user enter wind direction
    final degrees = await _showWindDirectionDialog();
    if (degrees == null) return;

    // Check GPS after dialog closes
    if (_currentPosition == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Waiting for GPS location. Please try again in a moment.'),
            duration: Duration(seconds: 3),
          ),
        );
      }
      return;
    }

    try {
      await SupabaseService.client.from('session_marks').insert({
        'session_id': widget.sessionId,
        'created_by': user.id,
        'kind': 'wind',
        'label': '$degrees°',
        'lat': _currentPosition!.latitude,
        'lng': _currentPosition!.longitude,
      });

      await _loadMarks();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Wind direction recorded: $degrees°')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error recording wind: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_session == null) {
      return const Scaffold(
        body: Center(child: Text('Session not found')),
      );
    }

    final initialPosition = _currentPosition != null
        ? LatLng(_currentPosition!.latitude, _currentPosition!.longitude)
        : const LatLng(52.3702, 4.8952); // Default to Amsterdam

    return Scaffold(
      appBar: AppBar(
        title: Text(_session!.title ?? 'Live Session'),
        actions: [
          IconButton(
            icon: Icon(_markMode ? Icons.check : Icons.add_location),
            onPressed: () {
              setState(() {
                _markMode = !_markMode;
              });
            },
            tooltip: _markMode ? 'Exit Mark Mode' : 'Place Waypoint',
          ),
        ],
      ),
      body: _buildMapBody(initialPosition),
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FloatingActionButton(
            onPressed: _markMode
                ? null
                : () {
                    setState(() {
                      _markMode = true;
                    });
                  },
            heroTag: 'waypoint',
            child: const Icon(Icons.add_location),
          ),
          const SizedBox(height: 8),
          FloatingActionButton(
            onPressed: _addWindDirection,
            heroTag: 'wind',
            child: const Icon(Icons.air),
          ),
        ],
      ),
    );
  }

  Widget _buildMapBody(LatLng initialPosition) {
    return Stack(
      children: [
        GoogleMap(
          initialCameraPosition: CameraPosition(
            target: initialPosition,
            zoom: 15,
          ),
          onMapCreated: (controller) {
            _mapController = controller;
          },
          markers: _markers,
          polylines: _polylines,
          myLocationEnabled: true,
          myLocationButtonEnabled: false,
          mapType: MapType.normal,
          onTap: _markMode ? (LatLng position) {
            _addMark(position);
            setState(() {
              _markMode = false;
            });
          } : null,
        ),
        Positioned(
          bottom: 16,
          right: 16,
          child: FloatingActionButton(
            onPressed: () {
              if (_currentPosition != null) {
                _moveCameraToPosition(_currentPosition!);
              }
            },
            child: const Icon(Icons.my_location),
          ),
        ),
        if (_markMode)
          Positioned(
            top: 16,
            left: 16,
            right: 16,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.blue,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                'Tap on map to place waypoint',
                style: TextStyle(color: Colors.white),
                textAlign: TextAlign.center,
              ),
            ),
          ),
      ],
    );
  }
}


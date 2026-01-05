import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../../services/supabase_service.dart';
import '../../models/session.dart';
import '../../models/session_mark.dart';
import '../../models/session_participant.dart';
import '../../models/track_point.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_scaffold.dart';

class SessionReplayScreen extends StatefulWidget {
  final String sessionId;

  const SessionReplayScreen({
    super.key,
    required this.sessionId,
  });

  @override
  State<SessionReplayScreen> createState() => _SessionReplayScreenState();
}

class _SessionReplayScreenState extends State<SessionReplayScreen> {
  GoogleMapController? _mapController;
  Session? _session;
  List<SessionMark> _marks = [];
  List<SessionParticipant> _participants = [];
  Map<String, List<TrackPoint>> _tracksByUserId = {};
  final Map<String, bool> _athleteVisibility = {};
  Map<String, Map<String, dynamic>> _athleteStats = {};
  bool _isLoading = true;

  final Set<Marker> _markers = {};
  final Map<String, Polyline> _polylines = {};
  final Map<String, Color> _athleteColors = {};

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
    });

    try {
      await Future.wait([
        _loadSession(),
        _loadMarks(),
        _loadParticipants(),
        _loadTracks(),
      ]);

      _updateMap();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading session: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _loadSession() async {
    final sessionResponse = await SupabaseService.client
        .from('sessions')
        .select('*')
        .eq('id', widget.sessionId)
        .single();

    setState(() {
      _session = Session.fromJson(sessionResponse);
    });
  }

  Future<void> _loadMarks() async {
    final marksResponse = await SupabaseService.client
        .from('session_marks')
        .select('*')
        .eq('session_id', widget.sessionId)
        .order('t', ascending: true);

    setState(() {
      _marks = (marksResponse as List)
          .map((json) => SessionMark.fromJson(json))
          .toList();
    });
  }

  Future<void> _loadParticipants() async {
    final participantsResponse = await SupabaseService.client
        .from('session_participants')
        .select('*')
        .eq('session_id', widget.sessionId)
        .limit(50);

    final participants = (participantsResponse as List)
        .map((json) => SessionParticipant.fromJson(json))
        .toList();

    // Load profile names for participants
    final participantList = <SessionParticipant>[];
    for (final participant in participants) {
      try {
        final profileResponse = await SupabaseService.client
            .from('profiles')
            .select('full_name')
            .eq('user_id', participant.userId)
            .maybeSingle();

        participantList.add(SessionParticipant(
          id: participant.id,
          sessionId: participant.sessionId,
          userId: participant.userId,
          role: participant.role,
          displayName: participant.displayName,
          joinedAt: participant.joinedAt,
          fullName: profileResponse?['full_name'] as String?,
        ));
      } catch (e) {
        participantList.add(participant);
      }
    }

    setState(() {
      _participants = participantList;
      // Initialize visibility - all visible by default
      for (final participant in participantList) {
        if (participant.role == 'athlete') {
          _athleteVisibility[participant.userId] = true;
        }
      }
      // Generate colors for athletes
      _generateAthleteColors();
    });
  }

  void _generateAthleteColors() {
    final colors = [
      Colors.blue,
      Colors.green,
      Colors.orange,
      Colors.purple,
      Colors.pink,
      Colors.teal,
      Colors.amber,
      Colors.cyan,
    ];
    int colorIndex = 0;
    for (final participant in _participants) {
      if (participant.role == 'athlete' && !_athleteColors.containsKey(participant.userId)) {
        _athleteColors[participant.userId] = colors[colorIndex % colors.length];
        colorIndex++;
      }
    }
  }

  Future<void> _loadTracks() async {
    final tracksResponse = await SupabaseService.client
        .from('session_tracks')
        .select('user_id, points')
        .eq('session_id', widget.sessionId);

    final tracksByUser = <String, List<TrackPoint>>{};
    final statsByUser = <String, Map<String, dynamic>>{};

    for (final track in tracksResponse as List) {
      final userId = track['user_id'] as String;
      final pointsJson = track['points'] as List<dynamic>? ?? [];

      final points = pointsJson
          .map((p) => TrackPoint.fromJson(p as Map<String, dynamic>))
          .toList();

      tracksByUser[userId] = points;

      // Calculate stats
      if (points.isNotEmpty) {
        double totalDistance = 0;
        double maxSpeed = 0;
        double totalSpeed = 0;
        int speedCount = 0;

        for (int i = 1; i < points.length; i++) {
          final prev = points[i - 1];
          final curr = points[i];
          final distance = _calculateDistance(prev.lat, prev.lng, curr.lat, curr.lng);
          totalDistance += distance;

          if (curr.speed != null) {
            totalSpeed += curr.speed!;
            speedCount++;
            if (curr.speed! > maxSpeed) {
              maxSpeed = curr.speed!;
            }
          }
        }

        final duration = points.last.timestamp.difference(points.first.timestamp).inSeconds;
        final avgSpeed = speedCount > 0 ? totalSpeed / speedCount : 0.0;

        statsByUser[userId] = {
          'distance': totalDistance,
          'duration': duration,
          'maxSpeed': maxSpeed,
          'avgSpeed': avgSpeed,
        };
      }
    }

    setState(() {
      _tracksByUserId = tracksByUser;
      _athleteStats = statsByUser;
    });
  }

  double _calculateDistance(double lat1, double lng1, double lat2, double lng2) {
    // Haversine formula for distance in kilometers
    const double earthRadius = 6371; // km
    final dLat = (lat2 - lat1) * (3.14159265359 / 180);
    final dLng = (lng2 - lng1) * (3.14159265359 / 180);
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(lat1 * (math.pi / 180)) *
            math.cos(lat2 * (math.pi / 180)) *
            math.sin(dLng / 2) * math.sin(dLng / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return earthRadius * c;
  }

  void _updateMap() {
    _markers.clear();
    _polylines.clear();

    // Add marks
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

    // Add tracks (polylines) for visible athletes
    for (final participant in _participants) {
      if (participant.role == 'athlete' &&
          _athleteVisibility[participant.userId] == true) {
        final points = _tracksByUserId[participant.userId] ?? [];
        if (points.length >= 2) {
          final polylinePoints = points.map((p) => LatLng(p.lat, p.lng)).toList();
          final color = _athleteColors[participant.userId] ?? Colors.blue;

          _polylines[participant.userId] = Polyline(
            polylineId: PolylineId(participant.userId),
            points: polylinePoints,
            color: color,
            width: 4,
          );
        }
      }
    }

    setState(() {});

    // Fit map to show all tracks and marks
    _fitMapToBounds();
  }

  void _fitMapToBounds() {
    if (_polylines.isEmpty && _markers.isEmpty) return;

    double? minLat, maxLat, minLng, maxLng;

    // Include markers
    for (final marker in _markers) {
      final lat = marker.position.latitude;
      final lng = marker.position.longitude;
      minLat = minLat == null ? lat : (minLat < lat ? minLat : lat);
      maxLat = maxLat == null ? lat : (maxLat > lat ? maxLat : lat);
      minLng = minLng == null ? lng : (minLng < lng ? minLng : lng);
      maxLng = maxLng == null ? lng : (maxLng > lng ? maxLng : lng);
    }

    // Include polyline points
    for (final polyline in _polylines.values) {
      for (final point in polyline.points) {
        minLat = minLat == null ? point.latitude : (minLat < point.latitude ? minLat : point.latitude);
        maxLat = maxLat == null ? point.latitude : (maxLat > point.latitude ? maxLat : point.latitude);
        minLng = minLng == null ? point.longitude : (minLng < point.longitude ? minLng : point.longitude);
        maxLng = maxLng == null ? point.longitude : (maxLng > point.longitude ? maxLng : point.longitude);
      }
    }

    if (minLat != null && maxLat != null && minLng != null && maxLng != null) {
      final bounds = LatLngBounds(
        southwest: LatLng(minLat - 0.01, minLng - 0.01),
        northeast: LatLng(maxLat + 0.01, maxLng + 0.01),
      );
      _mapController?.animateCamera(
        CameraUpdate.newLatLngBounds(bounds, 100),
      );
    }
  }

  void _toggleAthleteVisibility(String userId) {
    setState(() {
      _athleteVisibility[userId] = !(_athleteVisibility[userId] ?? false);
    });
    _updateMap();
  }

  String _formatDuration(int seconds) {
    final hours = seconds ~/ 3600;
    final minutes = (seconds % 3600) ~/ 60;
    if (hours > 0) {
      return '${hours}h ${minutes}m';
    }
    return '${minutes}m';
  }

  double _msToKnots(double ms) {
    return ms * 1.944; // m/s to knots
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: _session?.title ?? 'Session Replay',
      subtitle: _session != null
          ? '${_session!.startAt.day}/${_session!.startAt.month}/${_session!.startAt.year}'
          : null,
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Stack(
              children: [
                GoogleMap(
                  onMapCreated: (controller) {
                    _mapController = controller;
                    Future.delayed(const Duration(milliseconds: 500), () {
                      _fitMapToBounds();
                    });
                  },
                  initialCameraPosition: const CameraPosition(
                    target: LatLng(0, 0),
                    zoom: 10,
                  ),
                  markers: _markers,
                  polylines: _polylines.values.toSet(),
                  mapType: MapType.normal,
                  myLocationButtonEnabled: false,
                  zoomControlsEnabled: true,
                ),
                // Bottom sheet with participants and stats
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: _buildBottomSheet(),
                ),
              ],
            ),
    );
  }

  Widget _buildBottomSheet() {
    final athletes = _participants.where((p) => p.role == 'athlete').toList();

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface1,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppRadius.large),
        ),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle
          Container(
            margin: const EdgeInsets.only(top: AppSpacing.spacing12),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.textTertiary,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: AppSpacing.spacing16),
          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.spacing16),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Participants (${athletes.length})',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.filter_list),
                  onPressed: () {
                    // Fit map button
                    _fitMapToBounds();
                  },
                  tooltip: 'Fit to tracks',
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.spacing8),
          // Participants list
          SizedBox(
            height: 300,
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.spacing16),
              children: [
                ...athletes.map((athlete) {
                  final stats = _athleteStats[athlete.userId] ?? {};
                  final isVisible = _athleteVisibility[athlete.userId] ?? false;
                  final color = _athleteColors[athlete.userId] ?? Colors.blue;

                  return Card(
                    margin: const EdgeInsets.only(bottom: AppSpacing.spacing12),
                    child: InkWell(
                      onTap: () => _toggleAthleteVisibility(athlete.userId),
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.spacing16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 12,
                                  height: 12,
                                  decoration: BoxDecoration(
                                    color: isVisible ? color : AppColors.textTertiary,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.spacing12),
                                Expanded(
                                  child: Text(
                                    athlete.fullName ?? athlete.displayName ?? 'Athlete',
                                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                          fontWeight: FontWeight.bold,
                                        ),
                                  ),
                                ),
                                Switch(
                                  value: isVisible,
                                  onChanged: (_) => _toggleAthleteVisibility(athlete.userId),
                                ),
                              ],
                            ),
                            if (stats.isNotEmpty) ...[
                              const SizedBox(height: AppSpacing.spacing12),
                              Row(
                                children: [
                                  Expanded(
                                    child: _buildStatTile(
                                      'Distance',
                                      '${(stats['distance'] as double? ?? 0).toStringAsFixed(1)} km',
                                    ),
                                  ),
                                  Expanded(
                                    child: _buildStatTile(
                                      'Time',
                                      _formatDuration(stats['duration'] as int? ?? 0),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: AppSpacing.spacing8),
                              Row(
                                children: [
                                  Expanded(
                                    child: _buildStatTile(
                                      'Max Speed',
                                      '${_msToKnots(stats['maxSpeed'] as double? ?? 0).toStringAsFixed(1)} kn',
                                    ),
                                  ),
                                  Expanded(
                                    child: _buildStatTile(
                                      'Avg Speed',
                                      '${_msToKnots(stats['avgSpeed'] as double? ?? 0).toStringAsFixed(1)} kn',
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  );
                }),
                const SizedBox(height: AppSpacing.spacing80),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatTile(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: AppColors.textTertiary,
              ),
        ),
        const SizedBox(height: AppSpacing.spacing4),
        Text(
          value,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
      ],
    );
  }
}


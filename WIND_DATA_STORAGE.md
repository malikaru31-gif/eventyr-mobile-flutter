# Wind Data Storage & Retrieval

## Where Wind Data is Stored

Wind direction data is stored in the **`session_marks`** table in Supabase with the following structure:

### Database Table: `session_marks`

| Column | Type | Description |
|--------|------|-------------|
| `id` | uuid | Primary key |
| `session_id` | uuid | Links to the session |
| `created_by` | uuid | Coach user ID who recorded the wind |
| `kind` | text | **'wind'** (distinguishes from 'mark' waypoints) |
| `label` | text | **Wind direction in degrees** (e.g., "45°", "270°") |
| `lat` | double | GPS latitude where wind was measured |
| `lng` | double | GPS longitude where wind was measured |
| `t` | timestamptz | **Timestamp when wind was recorded** |
| `created_at` | timestamptz | When the record was created |

### Current Implementation

In `live_session_screen.dart`, wind data is saved like this:

```dart
await SupabaseService.client.from('session_marks').insert({
  'session_id': widget.sessionId,
  'created_by': user.id,
  'kind': 'wind',
  'label': '$degrees°',  // e.g., "45°"
  'lat': _currentPosition!.latitude,
  'lng': _currentPosition!.longitude,
});
```

The `label` field contains the wind direction in degrees (0-360°).

## How to Query Wind Data for Past Sessions

### Flutter/Dart Example

```dart
// Load all wind marks for a session
Future<List<SessionMark>> loadWindData(String sessionId) async {
  final response = await SupabaseService.client
      .from('session_marks')
      .select('*')
      .eq('session_id', sessionId)
      .eq('kind', 'wind')  // Filter for wind data only
      .order('t', ascending: true);  // Order by time

  return (response as List)
      .map((json) => SessionMark.fromJson(json))
      .toList();
}

// Extract wind direction from label (parse "45°" -> 45)
int getWindDirection(SessionMark mark) {
  final label = mark.label ?? '';
  final degrees = int.tryParse(label.replaceAll('°', '')) ?? 0;
  return degrees;
}
```

### SQL Example (for reference)

```sql
-- Get all wind readings for a session, ordered by time
SELECT 
  id,
  label,           -- Wind direction (e.g., "45°")
  lat,
  lng,
  t,               -- Timestamp
  created_by
FROM session_marks
WHERE session_id = '{session_id}'
  AND kind = 'wind'
ORDER BY t ASC;
```

## Data Structure in Code

The `SessionMark` model already supports wind data:

```dart
class SessionMark {
  final String kind;        // 'wind' or 'mark'
  final String? label;      // For wind: "45°", for marks: waypoint name
  final double lat;
  final double lng;
  final DateTime timestamp; // When wind was recorded
  
  bool get isWind => kind == 'wind';
}
```

## Use Cases

### 1. Display Wind History in Session Detail View
- Query all wind marks for a session
- Show timeline of wind changes
- Display wind direction arrows on map at recorded locations

### 2. Layline Visualization (Future Feature)
To show sailors' laylines based on wind:
- **Wind data**: Direction (degrees) + location (lat/lng) + time (t)
- **Sailor tracks**: From `session_tracks` table (GPS points over time)
- **Algorithm**: 
  - Match wind readings to track points by time proximity
  - Calculate laylines based on wind angle
  - Draw overlay showing optimal sailing angles relative to wind

### 3. Wind Shift Analysis
- Compare wind direction changes over time
- Identify wind shifts during the session
- Show wind pattern overlay on the map

## Example: Retrieving Wind Data for Visualization

```dart
// In a session detail/view screen
Future<void> loadSessionWindData(String sessionId) async {
  // Load wind marks
  final windMarks = await loadWindData(sessionId);
  
  // Parse wind directions
  final windReadings = windMarks.map((mark) => {
    'direction': getWindDirection(mark),  // 0-360 degrees
    'lat': mark.lat,
    'lng': mark.lng,
    'time': mark.timestamp,
  }).toList();
  
  // Now you can:
  // 1. Display on map as directional arrows
  // 2. Show timeline of wind changes
  // 3. Calculate laylines relative to wind
  // 4. Overlay on sailor tracks
}
```

## Notes

- **Time-based**: Each wind reading has a timestamp (`t` field), so you can show wind changes over time
- **Location-based**: Wind is recorded at specific GPS coordinates, useful for mapping
- **Multiple readings**: Coaches can record wind multiple times during a session
- **Parsing label**: The wind direction is stored as a string like "45°", so you need to parse it to get the numeric value

## Future Enhancements for Laylines

To implement layline visualization, you would need:
1. Wind data (already stored) ✅
2. Sailor track data from `session_tracks` table ✅
3. Algorithm to:
   - Match wind readings to track points by time
   - Calculate laylines (typically 45° off wind direction)
   - Draw overlay lines on the map showing optimal sailing angles
4. UI component to toggle wind overlay on/off

The data structure is already in place - you just need to query and visualize it!


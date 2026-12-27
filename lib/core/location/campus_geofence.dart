import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

import '../supabase/supabase_service.dart';

/// Parsed campus geofence configuration (stored in Supabase `app_settings`).
class CampusGeofenceConfig {
  final bool enabled;
  final String campusName;
  final String mapsUrl;
  final double? latitude;
  final double? longitude;
  final double radiusMeters;

  const CampusGeofenceConfig({
    this.enabled = false,
    this.campusName = 'Main Campus',
    this.mapsUrl = '',
    this.latitude,
    this.longitude,
    this.radiusMeters = 1000,
  });

  bool get hasCoordinates => latitude != null && longitude != null;

  bool get isActive => enabled && hasCoordinates;

  Map<String, dynamic> toJson() => {
        'enabled': enabled,
        'campus_name': campusName,
        'maps_url': mapsUrl,
        'latitude': latitude,
        'longitude': longitude,
        'radius_meters': radiusMeters,
      };

  factory CampusGeofenceConfig.fromJson(Map<String, dynamic> json) =>
      CampusGeofenceConfig(
        enabled: (json['enabled'] as bool?) ?? false,
        campusName: (json['campus_name'] as String?) ?? 'Main Campus',
        mapsUrl: (json['maps_url'] as String?) ?? '',
        latitude: (json['latitude'] as num?)?.toDouble(),
        longitude: (json['longitude'] as num?)?.toDouble(),
        radiusMeters: (json['radius_meters'] as num?)?.toDouble() ?? 1000,
      );
}

/// Extracts `(lat, lng)` from common Google Maps URLs or raw coordinates.
/// Zero paid API key required.
({double lat, double lng})? parseGoogleMapsCoordinates(String raw) {
  final text = raw.trim();
  if (text.isEmpty) return null;

  bool valid(double lat, double lng) =>
      lat >= -90 && lat <= 90 && lng >= -180 && lng <= 180;

  // Pattern 1: !3d<lat>!4d<lng> (exact pin inside Google Maps place URLs)
  final pinMatch = RegExp(r'!3d(-?\d+(?:\.\d+)?)!4d(-?\d+(?:\.\d+)?)')
      .firstMatch(text);
  if (pinMatch != null) {
    final lat = double.tryParse(pinMatch.group(1)!);
    final lng = double.tryParse(pinMatch.group(2)!);
    if (lat != null && lng != null && valid(lat, lng)) {
      return (lat: lat, lng: lng);
    }
  }

  // Pattern 2: @<lat>,<lng>
  final atMatch =
      RegExp(r'@(-?\d+(?:\.\d+)?),\s*(-?\d+(?:\.\d+)?)').firstMatch(text);
  if (atMatch != null) {
    final lat = double.tryParse(atMatch.group(1)!);
    final lng = double.tryParse(atMatch.group(2)!);
    if (lat != null && lng != null && valid(lat, lng)) {
      return (lat: lat, lng: lng);
    }
  }

  // Pattern 3: query params ?q=lat,lng, &query=lat,lng, &ll=lat,lng
  final paramMatch = RegExp(
    r'[?&](?:q|query|ll)=(-?\d+(?:\.\d+)?)(?:,|%2C)\s*(-?\d+(?:\.\d+)?)',
    caseSensitive: false,
  ).firstMatch(text);
  if (paramMatch != null) {
    final lat = double.tryParse(paramMatch.group(1)!);
    final lng = double.tryParse(paramMatch.group(2)!);
    if (lat != null && lng != null && valid(lat, lng)) {
      return (lat: lat, lng: lng);
    }
  }

  // Pattern 4: Raw "lat, lng"
  final rawMatch =
      RegExp(r'^(-?\d+(?:\.\d+)?)\s*,\s*(-?\d+(?:\.\d+)?)$').firstMatch(text);
  if (rawMatch != null) {
    final lat = double.tryParse(rawMatch.group(1)!);
    final lng = double.tryParse(rawMatch.group(2)!);
    if (lat != null && lng != null && valid(lat, lng)) {
      return (lat: lat, lng: lng);
    }
  }

  return null;
}

/// True if the input looks like a shortened Google Maps link that needs expanding.
bool isShortGoogleMapsUrl(String raw) {
  final lower = raw.trim().toLowerCase();
  return lower.contains('maps.app.goo.gl') || lower.contains('goo.gl/maps');
}

/// Great-circle Haversine distance between two coordinates in meters.
double haversineMeters(
  double lat1,
  double lon1,
  double lat2,
  double lon2,
) {
  const earthRadius = 6371000.0;
  double rad(double deg) => deg * (math.pi / 180.0);
  final dLat = rad(lat2 - lat1);
  final dLon = rad(lon2 - lon1);
  final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
      math.cos(rad(lat1)) *
          math.cos(rad(lat2)) *
          math.sin(dLon / 2) *
          math.sin(dLon / 2);
  final c = 2 * math.asin(math.sqrt(a));
  return earthRadius * c;
}

String formatDistance(double meters) {
  if (meters >= 1000) {
    return '${(meters / 1000).toStringAsFixed(2)} km';
  }
  return '${meters.round()} m';
}

/// Shared store managing campus geofence config & GPS location verification.
class CampusGeofenceStore extends ChangeNotifier {
  CampusGeofenceStore._();

  static final CampusGeofenceStore instance = CampusGeofenceStore._();

  CampusGeofenceConfig _config = const CampusGeofenceConfig();
  CampusGeofenceConfig get config => _config;

  Future<void> load() async {
    final client = SupabaseService.client;
    if (client == null) return;
    try {
      final row = await client
          .from(CollegeTables.appSettings)
          .select('value_json')
          .eq('key', 'campus_geofence')
          .maybeSingle();
      final val = row?['value_json'];
      if (val is Map<String, dynamic>) {
        _config = CampusGeofenceConfig.fromJson(val);
        notifyListeners();
      }
    } catch (e) {
      debugPrint('CampusGeofenceStore.load failed: $e');
    }
  }

  Future<bool> save(CampusGeofenceConfig next) async {
    _config = next;
    notifyListeners();

    final client = SupabaseService.client;
    if (client == null || client.auth.currentUser == null) return false;
    try {
      await client.from(CollegeTables.appSettings).upsert({
        'key': 'campus_geofence',
        'value_json': next.toJson(),
        'description':
            'Campus location geofence for faculty/staff attendance check-in.',
        'is_public': true,
      }, onConflict: 'key');
      await SupabaseService.logAudit(
        action: 'campus_geofence.updated',
        entityType: 'app_settings',
        entityId: 'campus_geofence',
        metadata: next.toJson(),
      );
      return true;
    } catch (e) {
      debugPrint('CampusGeofenceStore.save failed: $e');
      return false;
    }
  }

  /// Requests permission & reads the device's current GPS position.
  Future<({Position? position, String? error})> getCurrentPosition() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return (
          position: null,
          error: 'Location services are turned off. Please enable GPS.',
        );
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          return (
            position: null,
            error: 'Location permission denied. Allow location to check in.',
          );
        }
      }

      if (permission == LocationPermission.deniedForever) {
        return (
          position: null,
          error:
              'Location permission is permanently denied. Enable it in device settings.',
        );
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 12),
        ),
      );
      return (position: pos, error: null);
    } catch (e) {
      return (position: null, error: 'Could not read GPS location: $e');
    }
  }
}

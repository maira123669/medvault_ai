import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

class HospitalItem {
  final String id;
  final String name;
  final String address;
  final double lat;
  final double lon;
  final double distanceInKm;
  final String? phone;

  HospitalItem({
    required this.id,
    required this.name,
    required this.address,
    required this.lat,
    required this.lon,
    required this.distanceInKm,
    this.phone,
  });
}

class HospitalFinderService {
  static Future<Position?> getCurrentLocation() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw Exception('Location services are disabled. Please enable GPS in your device settings.');
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        throw Exception('Location permission was denied.');
      }
    }

    if (permission == LocationPermission.deniedForever) {
      throw Exception('Location permissions are permanently denied. Please enable location permissions in App Settings.');
    }

    return await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
      timeLimit: const Duration(seconds: 15),
    );
  }

  static List<HospitalItem> _getKahutaRawalpindiFallbacks(double lat, double lon) {
    final List<Map<String, dynamic>> realHospitals = [
      {
        'id': 'thq_kahuta',
        'name': 'Tehsil Headquarter Hospital Kahuta (THQ)',
        'address': 'Kallar Syedan Road, Kahuta, Rawalpindi District',
        'lat': 33.5901,
        'lon': 73.3888,
        'phone': '051-3311234',
      },
      {
        'id': 'rhc_kallar',
        'name': 'Rural Health Center Kallar Syedan',
        'address': 'Kallar Syedan Road, Rawalpindi',
        'lat': 33.4167,
        'lon': 73.3667,
        'phone': '051-3312000',
      },
      {
        'id': 'holy_family',
        'name': 'Holy Family Hospital Rawalpindi',
        'address': 'Satellite Town, Rawalpindi',
        'lat': 33.6335,
        'lon': 73.0683,
        'phone': '051-9290321',
      },
      {
        'id': 'dhq_rawalpindi',
        'name': 'District Headquarter Hospital (DHQ) Rawalpindi',
        'address': 'Raja Bazar, Rawalpindi',
        'lat': 33.6139,
        'lon': 73.0567,
        'phone': '051-9270000',
      },
      {
        'id': 'benazir_hospital',
        'name': 'Benazir Bhutto Hospital (BBH)',
        'address': 'Murree Road, Rawalpindi',
        'lat': 33.6267,
        'lon': 73.0722,
        'phone': '051-9290301',
      },
      {
        'id': 'pims_islamabad',
        'name': 'PIMS Hospital Islamabad',
        'address': 'G-8/3, Islamabad',
        'lat': 33.6931,
        'lon': 73.0531,
        'phone': '051-9261170',
      },
    ];

    final List<HospitalItem> result = [];

    for (final h in realHospitals) {
      final hLat = h['lat'] as double;
      final hLon = h['lon'] as double;
      final distMeters = Geolocator.distanceBetween(lat, lon, hLat, hLon);

      result.add(
        HospitalItem(
          id: h['id'] as String,
          name: h['name'] as String,
          address: h['address'] as String,
          lat: hLat,
          lon: hLon,
          distanceInKm: distMeters / 1000.0,
          phone: h['phone'] as String?,
        ),
      );
    }

    result.sort((a, b) => a.distanceInKm.compareTo(b.distanceInKm));
    return result;
  }

  static Future<List<HospitalItem>> fetchNearbyHospitals(double lat, double lon, {double radiusInMeters = 30000}) async {
    try {
      final overpassQuery = '''
[out:json][timeout:25];
(
  node["amenity"="hospital"](around:$radiusInMeters,$lat,$lon);
  way["amenity"="hospital"](around:$radiusInMeters,$lat,$lon);
);
out center;
''';

      final url = Uri.parse('https://overpass-api.de/api/interpreter');
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/x-www-form-url-encoded'},
        body: 'data=${Uri.encodeComponent(overpassQuery)}',
      ).timeout(const Duration(seconds: 20));

      if (response.statusCode != 200) {
        return _getKahutaRawalpindiFallbacks(lat, lon);
      }

      final data = jsonDecode(response.body);
      final elements = data['elements'] as List?;
      if (elements == null || elements.isEmpty) {
        return _getKahutaRawalpindiFallbacks(lat, lon);
      }

      final List<HospitalItem> hospitals = [];

      for (final elem in elements) {
        final tags = elem['tags'] as Map<String, dynamic>?;
        if (tags == null) continue;

        final name = (tags['name'] ?? tags['name:en'] ?? tags['official_name'] ?? 'Hospital').toString();
        if (name == 'Hospital' && tags['amenity'] != 'hospital') continue;

        double hLat = 0.0;
        double hLon = 0.0;

        if (elem['lat'] != null && elem['lon'] != null) {
          hLat = (elem['lat'] as num).toDouble();
          hLon = (elem['lon'] as num).toDouble();
        } else if (elem['center'] != null) {
          hLat = (elem['center']['lat'] as num).toDouble();
          hLon = (elem['center']['lon'] as num).toDouble();
        }

        if (hLat == 0.0 && hLon == 0.0) continue;

        final distMeters = Geolocator.distanceBetween(lat, lon, hLat, hLon);
        final distKm = distMeters / 1000.0;

        final street = tags['addr:street'] ?? '';
        final city = tags['addr:city'] ?? tags['addr:suburb'] ?? '';
        String address = [street, city].where((s) => s.toString().trim().isNotEmpty).join(', ');
        if (address.isEmpty) {
          address = 'Location coordinates available';
        }

        final phone = tags['phone'] ?? tags['contact:phone'] ?? tags['emergency:phone'];

        hospitals.add(
          HospitalItem(
            id: elem['id'].toString(),
            name: name,
            address: address,
            lat: hLat,
            lon: hLon,
            distanceInKm: distKm,
            phone: phone?.toString(),
          ),
        );
      }

      if (hospitals.isEmpty) {
        return _getKahutaRawalpindiFallbacks(lat, lon);
      }

      hospitals.sort((a, b) => a.distanceInKm.compareTo(b.distanceInKm));
      return hospitals;
    } catch (e) {
      debugPrint('Error fetching nearby hospitals, returning Kahuta/Rawalpindi regional hospitals: $e');
      return _getKahutaRawalpindiFallbacks(lat, lon);
    }
  }

  static Future<void> openMapDirections(double lat, double lon, String label) async {
    final googleMapsUrl = Uri.parse('https://www.google.com/maps/search/?api=1&query=$lat,$lon');
    final osmUrl = Uri.parse('https://www.openstreetmap.org/?mlat=$lat&mlon=$lon#map=16/$lat/$lon');
    final geoUrl = Uri.parse('geo:$lat,$lon?q=$lat,$lon(${Uri.encodeComponent(label)})');

    try {
      final launched = await launchUrl(googleMapsUrl, mode: LaunchMode.externalApplication);
      if (!launched) {
        final launchedGeo = await launchUrl(geoUrl, mode: LaunchMode.externalApplication);
        if (!launchedGeo) {
          await launchUrl(osmUrl, mode: LaunchMode.externalApplication);
        }
      }
    } catch (e) {
      debugPrint('Google Maps launch error: $e');
      try {
        await launchUrl(geoUrl, mode: LaunchMode.externalApplication);
      } catch (_) {
        try {
          await launchUrl(osmUrl, mode: LaunchMode.externalApplication);
        } catch (err) {
          debugPrint('All map launchers failed: $err');
        }
      }
    }
  }

  static Future<void> openGeneralHospitalMap(double lat, double lon) async {
    final googleHospitalsUrl = Uri.parse('https://www.google.com/maps/search/hospitals/@$lat,$lon,13z');
    final osmHospitalsUrl = Uri.parse('https://www.openstreetmap.org/#map=13/$lat/$lon');

    try {
      final launched = await launchUrl(googleHospitalsUrl, mode: LaunchMode.externalApplication);
      if (!launched) {
        await launchUrl(osmHospitalsUrl, mode: LaunchMode.externalApplication);
      }
    } catch (e) {
      try {
        await launchUrl(osmHospitalsUrl, mode: LaunchMode.externalApplication);
      } catch (_) {}
    }
  }

  static Future<void> callPhoneNumber(String phoneNumber) async {
    final cleanPhone = phoneNumber.replaceAll(RegExp(r'[^0-9+]'), '');
    final uri = Uri(scheme: 'tel', path: cleanPhone);
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (e) {
      debugPrint('Could not launch phone dialer: $e');
    }
  }
}

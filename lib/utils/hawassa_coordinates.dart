import 'dart:math' as math;
import '../models/models.dart';

const Coordinates kHawassaCenter = Coordinates(lat: 7.0621, lng: 38.4763);

const List<String> kHawassaNeighborhoods = [
  'Piazza',
  'Menhariya',
  'Gebeya Dar',
  'Datto',
  'Arab Sefer',
  'Tabor',
  'Bilo',
  'Atote',
  'Hayk Dar',
  'Addisu',
  'Gudumale',
  'Amora Gedel / Lake Side',
  'Mobile',
  'Millennium / Alamura',
  'Hawassa University Main Campus',
];

const Map<String, Coordinates> kNeighborhoodCoordinates = {
  'Piazza': Coordinates(lat: 7.0504, lng: 38.4955),
  'Menhariya': Coordinates(lat: 7.0568, lng: 38.4852),
  'Gebeya Dar': Coordinates(lat: 7.0648, lng: 38.4732),
  'Tabor': Coordinates(lat: 7.0415, lng: 38.4810),
  'Datto': Coordinates(lat: 7.0682, lng: 38.4895),
  'Arab Sefer': Coordinates(lat: 7.0585, lng: 38.4790),
  'Hayk Dar': Coordinates(lat: 7.0532, lng: 38.4668),
  'Addisu': Coordinates(lat: 7.0450, lng: 38.4910),
  'Atote': Coordinates(lat: 7.0478, lng: 38.4864),
  'Bilo': Coordinates(lat: 7.0372, lng: 38.4748),
  'Gudumale': Coordinates(lat: 7.0598, lng: 38.4638),
  'Amora Gedel / Lake Side': Coordinates(lat: 7.0475, lng: 38.4646),
  'Mobile': Coordinates(lat: 7.0525, lng: 38.4890),
  'Millennium / Alamura': Coordinates(lat: 7.0335, lng: 38.4695),
  'Hawassa University Main Campus': Coordinates(lat: 7.0512, lng: 38.5015),
};

Coordinates getNeighborhoodCoordinates(String? neighborhood) {
  final clean = (neighborhood ?? '').trim();
  if (clean.isEmpty || clean.toLowerCase() == 'all hawassa') {
    return kHawassaCenter;
  }
  if (clean.toLowerCase() == 'piassa') {
    return kNeighborhoodCoordinates['Piazza']!;
  }
  return kNeighborhoodCoordinates[clean] ?? kHawassaCenter;
}

double calculateDistanceKm(Coordinates a, Coordinates b) {
  double toRad(double deg) => deg * math.pi / 180.0;
  final dLat = toRad(b.lat - a.lat);
  final dLng = toRad(b.lng - a.lng);
  final sinLat = math.sin(dLat / 2);
  final sinLng = math.sin(dLng / 2);
  final h = sinLat * sinLat +
      math.cos(toRad(a.lat)) * math.cos(toRad(b.lat)) * sinLng * sinLng;
  final km = 2 * 6371 * math.asin(math.min(1.0, math.sqrt(h)));
  return double.parse(km.toStringAsFixed(2));
}

String formatDistanceLabel(double km) {
  if (!km.isFinite || km < 0) return '';
  if (km < 1) return '${math.max(50, (km * 1000).round())} m';
  return '${km.toStringAsFixed(1)} km';
}

class ClosestNeighborhoodMatch {
  final String neighborhood;
  final double distanceKm;
  final Coordinates coords;

  const ClosestNeighborhoodMatch({
    required this.neighborhood,
    required this.distanceKm,
    required this.coords,
  });
}

ClosestNeighborhoodMatch resolveClosestNeighborhood(double lat, double lng) {
  String bestName = 'Piazza';
  Coordinates bestCoords = kNeighborhoodCoordinates['Piazza']!;
  double bestDistance = double.infinity;

  kNeighborhoodCoordinates.forEach((name, coords) {
    final dist = calculateDistanceKm(Coordinates(lat: lat, lng: lng), coords);
    if (dist < bestDistance) {
      bestDistance = dist;
      bestName = name;
      bestCoords = coords;
    }
  });

  return ClosestNeighborhoodMatch(
    neighborhood: bestName,
    distanceKm: bestDistance.isFinite ? bestDistance : 0,
    coords: bestCoords,
  );
}

import 'dart:convert';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:latlong2/latlong.dart';
import 'paluta_api_service.dart';

/// Parser + loader utk batas wilayah (kecamatan/desa/SLS) Kabupaten Padang
/// Lawas Utara -- data resmi BPS (kode wilayah 1220).
///
/// PENTING (perubahan arsitektur): batas wilayah TIDAK LAGI dibundel
/// sebagai file GeoJSON di dalam aplikasi (sebelumnya assets/geojson/*).
/// Sekarang diambil dari API backend (`GET /api/paluta/geo/{level}`, lihat
/// server.py/main.py), yang membacanya dari MongoDB (lihat
/// backend/upload_geo_boundaries.py utk cara mengisi datanya). Alasannya:
///   - Update batas wilayah tidak perlu rilis ulang aplikasi.
///   - Ukuran aplikasi lebih kecil (~1.3MB lebih ringan).
///   - Bisa difilter di server (mis. SLS hanya utk 1 kecamatan) alih-alih
///     mengunduh semua lalu filter di HP.
///
/// Hasil fetch di-cache ke Hive supaya tetap bisa dipakai secara offline
/// setelah berhasil dimuat sekali (konsisten dgn PalutaCacheService).
class GeoBoundary {
  final String name;
  final Map<String, dynamic> properties;
  /// Satu boundary bisa terdiri dari beberapa polygon terpisah (pulau/
  /// bagian terpisah -- MultiPolygon), masing-masing `List<LatLng>` adalah
  /// satu ring polygon.
  final List<List<LatLng>> polygons;

  const GeoBoundary({
    required this.name,
    required this.properties,
    required this.polygons,
  });
}

class GeoJsonLoader {
  static const _boxName = 'geo_boundaries_cache';
  static Box? _box;
  static final Map<String, List<GeoBoundary>> _memCache = {};

  static Future<void> init() async {
    _box = await Hive.openBox(_boxName);
  }

  static Box get _requireBox {
    final box = _box;
    if (box == null) {
      throw StateError(
        'GeoJsonLoader belum di-init. Panggil GeoJsonLoader.init() '
        'di main() sebelum runApp() (lihat main.dart).',
      );
    }
    return box;
  }

  static String _cacheKey(String level, String? kecamatan, String? desa) {
    return 'geo_${level}_${kecamatan ?? '-'}_${desa ?? '-'}';
  }

  /// Muat batas wilayah level tertentu. [level] = 'kecamatan' | 'desa' | 'sls'.
  /// [kecamatan]/[desa] = filter opsional (SANGAT disarankan diisi utk
  /// level 'sls' supaya tidak menarik >1000 dokumen sekaligus).
  ///
  /// Urutan sumber: memori (tercepat) -> cache Hive (offline) -> API
  /// (fetch baru, lalu simpan ke cache utk lain kali).
  static Future<List<GeoBoundary>> load(
    PalutaApiService api,
    String level, {
    String? kecamatan,
    String? desa,
  }) async {
    final cacheKey = _cacheKey(level, kecamatan, desa);

    if (_memCache.containsKey(cacheKey)) return _memCache[cacheKey]!;

    try {
      final geojson = await api.fetchGeoBoundaries(level, kecamatan: kecamatan, desa: desa);
      final boundaries = _parseFeatureCollection(geojson, _namePropertyFor(level));
      _memCache[cacheKey] = boundaries;
      await _requireBox.put(cacheKey, jsonEncode(geojson));
      return boundaries;
    } catch (e) {
      // Fallback ke cache offline kalau fetch gagal (mis. tidak ada internet).
      final cached = _requireBox.get(cacheKey) as String?;
      if (cached != null) {
        final geojson = jsonDecode(cached) as Map<String, dynamic>;
        final boundaries = _parseFeatureCollection(geojson, _namePropertyFor(level));
        _memCache[cacheKey] = boundaries;
        return boundaries;
      }
      rethrow;
    }
  }

  static String _namePropertyFor(String level) {
    switch (level) {
      case 'kecamatan':
        return 'nmkec';
      case 'desa':
        return 'nmdesa';
      case 'sls':
        return 'nmsls';
      default:
        return 'name';
    }
  }

  static List<GeoBoundary> _parseFeatureCollection(
    Map<String, dynamic> data,
    String nameProperty,
  ) {
    final features = (data['features'] as List<dynamic>? ?? []);
    final result = <GeoBoundary>[];

    for (final f in features) {
      final feat = f as Map<String, dynamic>;
      final props = (feat['properties'] as Map<String, dynamic>? ?? {});
      final name = (props[nameProperty] ?? '').toString();
      final geometry = feat['geometry'] as Map<String, dynamic>?;
      if (geometry == null) continue;

      final polygons = _parseGeometry(geometry);
      if (polygons.isEmpty) continue;

      result.add(GeoBoundary(name: name, properties: props, polygons: polygons));
    }

    return result;
  }

  static List<List<LatLng>> _parseGeometry(Map<String, dynamic> geometry) {
    final type = geometry['type'] as String?;
    final coords = geometry['coordinates'];

    if (type == 'Polygon') {
      final rings = coords as List<dynamic>;
      if (rings.isEmpty) return [];
      return [_ringToLatLng(rings[0] as List<dynamic>)];
    }

    if (type == 'MultiPolygon') {
      final polys = coords as List<dynamic>;
      final out = <List<LatLng>>[];
      for (final poly in polys) {
        final rings = poly as List<dynamic>;
        if (rings.isEmpty) continue;
        out.add(_ringToLatLng(rings[0] as List<dynamic>));
      }
      return out;
    }

    return [];
  }

  static List<LatLng> _ringToLatLng(List<dynamic> ring) {
    return ring.map((pt) {
      final p = pt as List<dynamic>;
      // GeoJSON = [lng, lat], LatLng Dart = (lat, lng) -- urutan dibalik.
      return LatLng((p[1] as num).toDouble(), (p[0] as num).toDouble());
    }).toList();
  }

  static void clearMemCache() => _memCache.clear();
}

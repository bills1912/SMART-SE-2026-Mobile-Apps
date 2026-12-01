import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../data/kecamatan_coordinates.dart';
import '../data/geojson_loader.dart';
import '../data/paluta_api_service.dart';
import '../models/kecamatan_summary.dart';

/// Peta CHOROPLETH 12 kecamatan Kabupaten Padang Lawas Utara -- batas
/// wilayah ASLI dari data resmi BPS (kode wilayah 1220, GeoJSON kecamatan/
/// desa/SLS, direproyeksi dari UTM 47N ke WGS84), diwarnai berdasarkan
/// jumlah usaha/rumah tangga terdata di tiap kecamatan.
///
/// RIWAYAT: versi awal widget ini pakai MARKER TITIK dengan koordinat
/// estimasi kasar (karena saat itu belum ada data batas wilayah resmi).
/// Sekarang pakai POLIGON BATAS ASLI dari GeoJSON yang diunggah -- jauh
/// lebih akurat & informatif drpd sekadar titik.
///
/// INI MENGGANTIKAN `SpatialMockData` untuk konteks Paluta -- peta lama
/// menampilkan sebaran PROVINSI se-Indonesia dgn data nasional lama +
/// titik lokasi bisnis yang di-generate acak (bukan asli). Peta ini
/// spesifik Kabupaten Padang Lawas Utara, berbasis data SE2026 riil yang
/// sudah dianonimkan & diagregasi -- tidak ada titik lokasi individu/rumah
/// tangga (sengaja tidak pernah dikirim ke aplikasi demi privasi), hanya
/// batas wilayah resmi + total per kecamatan.
class KecamatanMapWidget extends StatefulWidget {
  final List<KecamatanSummary> data;
  final String? selectedKecamatan;
  final ValueChanged<String>? onKecamatanTap;

  const KecamatanMapWidget({
    super.key,
    required this.data,
    this.selectedKecamatan,
    this.onKecamatanTap,
  });

  @override
  State<KecamatanMapWidget> createState() => _KecamatanMapWidgetState();
}

class _KecamatanMapWidgetState extends State<KecamatanMapWidget> {
  late final MapController _mapController;
  final PalutaApiService _api = PalutaApiService();
  List<GeoBoundary>? _boundaries;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
    _loadBoundaries();
  }

  Future<void> _loadBoundaries() async {
    try {
      final b = await GeoJsonLoader.load(_api, 'kecamatan');
      if (mounted) setState(() => _boundaries = b);
    } catch (e) {
      if (mounted) setState(() => _loadError = e.toString());
    }
  }

  int _valueFor(String kecamatan) {
    final match = widget.data.where((d) => d.kecamatan == kecamatan.toUpperCase());
    if (match.isEmpty) return 0;
    return match.first.jumlahAssignment;
  }

  Color _colorForRatio(double ratio, bool isSelected, bool hasData) {
    if (!hasData) return Colors.grey.withValues(alpha: 0.25);
    final base = ratio > 0.6
        ? const Color(0xFFE74C3C)
        : ratio > 0.3
            ? const Color(0xFFED8936)
            : const Color(0xFFF6C90E);
    return base.withValues(alpha: isSelected ? 0.85 : 0.6);
  }

  void _handleMapTap(LatLng point) {
    if (_boundaries == null) return;
    for (final boundary in _boundaries!) {
      for (final ring in boundary.polygons) {
        if (_pointInPolygon(point, ring)) {
          widget.onKecamatanTap?.call(boundary.name.toUpperCase());
          return;
        }
      }
    }
  }

  /// Ray casting sederhana -- cukup akurat utk poligon batas administratif
  /// (tidak perlu presisi geodesik sempurna, cuma utk keperluan UI tap).
  bool _pointInPolygon(LatLng point, List<LatLng> polygon) {
    bool inside = false;
    for (int i = 0, j = polygon.length - 1; i < polygon.length; j = i++) {
      final xi = polygon[i].longitude, yi = polygon[i].latitude;
      final xj = polygon[j].longitude, yj = polygon[j].latitude;
      final intersect = ((yi > point.latitude) != (yj > point.latitude)) &&
          (point.longitude < (xj - xi) * (point.latitude - yi) / (yj - yi) + xi);
      if (intersect) inside = !inside;
    }
    return inside;
  }

  @override
  Widget build(BuildContext context) {
    if (_loadError != null) {
      return _buildErrorState();
    }
    if (_boundaries == null) {
      return const Center(child: CircularProgressIndicator());
    }

    final maxValue = widget.data.isEmpty
        ? 1
        : widget.data.map((d) => d.jumlahAssignment).reduce((a, b) => a > b ? a : b);

    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: FlutterMap(
        mapController: _mapController,
        options: MapOptions(
          initialCenter: const LatLng(kPalutaCenterLat, kPalutaCenterLng),
          initialZoom: kPalutaDefaultZoom,
          interactionOptions: const InteractionOptions(flags: InteractiveFlag.all),
          initialCameraFit: CameraFit.bounds(
            bounds: LatLngBounds(
              const LatLng(kPalutaBoundsMinLat, kPalutaBoundsMinLng),
              const LatLng(kPalutaBoundsMaxLat, kPalutaBoundsMaxLng),
            ),
            padding: const EdgeInsets.all(24),
          ),
          // flutter_map 6.x belum punya tap-handler bawaan utk PolygonLayer
          // (baru ada di v7+) -- jadi deteksi tap-di-dalam-poligon dilakukan
          // manual di sini (ray casting sederhana) supaya user bisa tap
          // LANGSUNG di area kecamatan, bukan cuma di label nama.
          onTap: (tapPosition, point) => _handleMapTap(point),
        ),
        children: [
          TileLayer(
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            userAgentPackageName: 'com.bps.smart_se2026_agentic_ai',
            maxZoom: 18,
          ),
          PolygonLayer(polygons: _buildPolygons(maxValue)),
          MarkerLayer(markers: _buildLabelMarkers()),
        ],
      ),
    );
  }

  List<Polygon> _buildPolygons(int maxValue) {
    final polygons = <Polygon>[];
    for (final boundary in _boundaries!) {
      final kecKey = boundary.name.toUpperCase();
      final value = _valueFor(kecKey);
      final hasData = widget.data.any((d) => d.kecamatan == kecKey);
      final ratio = maxValue > 0 ? value / maxValue : 0.0;
      final isSelected = widget.selectedKecamatan == kecKey;
      final color = _colorForRatio(ratio, isSelected, hasData);

      for (final ring in boundary.polygons) {
        polygons.add(Polygon(
          points: ring,
          color: color,
          borderColor: isSelected ? Colors.blue : Colors.white,
          borderStrokeWidth: isSelected ? 2.5 : 1.0,
          isFilled: true,
          label: boundary.name,
        ));
      }
    }
    return polygons;
  }

  /// Label nama kecamatan ditaruh di titik acuan approx (bukan centroid
  /// presisi -- cukup utk penempatan label yg cukup akurat secara visual).
  List<Marker> _buildLabelMarkers() {
    final markers = <Marker>[];
    for (final entry in kKecamatanPalutaCoordinates.entries) {
      final kecKey = entry.key;
      final coord = entry.value;
      final isSelected = widget.selectedKecamatan == kecKey;

      markers.add(
        Marker(
          point: LatLng(coord.lat, coord.lng),
          width: 90,
          height: 20,
          child: GestureDetector(
            onTap: () => widget.onKecamatanTap?.call(kecKey),
            child: Container(
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: isSelected ? 0.85 : 0.6),
                borderRadius: BorderRadius.circular(4),
                border: isSelected ? Border.all(color: Colors.blue, width: 1.5) : null,
              ),
              child: Text(
                coord.name,
                style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w600),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ),
      );
    }
    return markers;
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.map_outlined, size: 40, color: Colors.grey),
            const SizedBox(height: 8),
            Text('Gagal memuat batas wilayah', style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 4),
            Text(_loadError ?? '', style: Theme.of(context).textTheme.bodySmall, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

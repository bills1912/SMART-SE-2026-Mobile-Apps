import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../data/kecamatan_coordinates.dart';
import '../models/kecamatan_summary.dart';

/// Peta 12 kecamatan Kabupaten Padang Lawas Utara, dengan ukuran & warna
/// marker mengikuti jumlah usaha/rumah tangga terdata di tiap kecamatan.
///
/// INI MENGGANTIKAN `SpatialMockData` di lib/core/models/data/ (yang
/// menghasilkan data sintetis berlabel "SE2016" secara acak). Bedanya
/// mendasar dengan peta lama:
///  - Peta lama: menampilkan sebaran per PROVINSI di seluruh Indonesia,
///    berbasis data nasional lama, dgn titik lokasi bisnis yang di-generate
///    acak (bukan asli).
///  - Peta ini: menampilkan sebaran per KECAMATAN khusus Kabupaten Padang
///    Lawas Utara, berbasis data SE2026 riil yang sudah dianonimkan &
///    diagregasi (lihat backend/anonymize_se2026.py) -- tidak ada titik
///    lokasi individu/rumah tangga (itu sengaja tidak pernah dikirim ke
///    aplikasi ini demi privasi), hanya total per kecamatan.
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

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
  }

  int _valueFor(String kecamatan) {
    final match = widget.data.where((d) => d.kecamatan == kecamatan);
    if (match.isEmpty) return 0;
    return match.first.jumlahAssignment;
  }

  @override
  Widget build(BuildContext context) {
    final maxValue = widget.data.isEmpty
        ? 1
        : widget.data.map((d) => d.jumlahAssignment).reduce((a, b) => a > b ? a : b);

    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: FlutterMap(
        mapController: _mapController,
        options: const MapOptions(
          initialCenter: LatLng(kPalutaCenterLat, kPalutaCenterLng),
          initialZoom: kPalutaDefaultZoom,
          interactionOptions: InteractionOptions(
            flags: InteractiveFlag.all,
          ),
        ),
        children: [
          TileLayer(
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            userAgentPackageName: 'com.bps.smart_se2026_agentic_ai',
            maxZoom: 18,
          ),
          MarkerLayer(markers: _buildMarkers(maxValue)),
        ],
      ),
    );
  }

  List<Marker> _buildMarkers(int maxValue) {
    final markers = <Marker>[];

    for (final entry in kKecamatanPalutaCoordinates.entries) {
      final kecKey = entry.key;
      final coord = entry.value;
      final value = _valueFor(kecKey);
      final ratio = maxValue > 0 ? value / maxValue : 0.0;
      final isSelected = widget.selectedKecamatan == kecKey;

      final size = 16.0 + ratio * 24.0;
      final color = value == 0
          ? Colors.grey
          : ratio > 0.6
              ? const Color(0xFFE74C3C)
              : ratio > 0.3
                  ? const Color(0xFFED8936)
                  : const Color(0xFFF6C90E);

      markers.add(
        Marker(
          point: LatLng(coord.lat, coord.lng),
          width: size + 60,
          height: size + 24,
          child: GestureDetector(
            onTap: () => widget.onKecamatanTap?.call(kecKey),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: size,
                  height: size,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.85),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isSelected ? Colors.blue : Colors.white,
                      width: isSelected ? 3 : 1.5,
                    ),
                    boxShadow: const [
                      BoxShadow(color: Colors.black26, blurRadius: 4),
                    ],
                  ),
                ),
                const SizedBox(height: 2),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.65),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    coord.name,
                    style: const TextStyle(color: Colors.white, fontSize: 9),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return markers;
  }
}

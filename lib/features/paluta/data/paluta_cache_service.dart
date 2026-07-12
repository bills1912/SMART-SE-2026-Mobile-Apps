import 'dart:convert';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/kecamatan_summary.dart';

/// Cache offline untuk data agregat kecamatan/desa Paluta, pakai Hive.
///
/// Kenapa perlu ini: sinyal internet di sebagian kecamatan Paluta masih
/// sering putus-putus (lihat catatan lapangan Bill soal Portibi/Ujung Batu/
/// Halongonan). Tanpa cache, layar Paluta Analytics akan kosong total kalau
/// pengguna sedang offline -- dengan cache, setidaknya data terakhir yang
/// berhasil diambil tetap bisa ditampilkan (dengan penanda "data offline").
///
/// Box Hive HANYA menyimpan data agregat (sama seperti yang diterima dari
/// GET /api/paluta/kecamatan-summary) -- tidak ada data personal apa pun
/// yang tersimpan di device.
class PalutaCacheService {
  static const String _boxName = 'paluta_cache';
  static const String _summaryKey = 'kecamatan_summary';
  static const String _timestampKey = 'kecamatan_summary_fetched_at';

  static Box? _box;

  static Future<void> init() async {
    _box = await Hive.openBox(_boxName);
  }

  static Box get _requireBox {
    final box = _box;
    if (box == null) {
      throw StateError(
        'PalutaCacheService belum di-init. Panggil PalutaCacheService.init() '
        'di main() sebelum runApp() (lihat main.dart).',
      );
    }
    return box;
  }

  /// Simpan hasil fetch terbaru ke cache lokal.
  static Future<void> saveSummary(PalutaSummaryResponse response) async {
    await _requireBox.put(_summaryKey, jsonEncode(response.toJson()));
    await _requireBox.put(_timestampKey, DateTime.now().toIso8601String());
  }

  /// Ambil data dari cache (null kalau belum pernah ada fetch berhasil).
  static PalutaSummaryResponse? loadCachedSummary() {
    final raw = _requireBox.get(_summaryKey) as String?;
    if (raw == null) return null;
    try {
      return PalutaSummaryResponse.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
    } catch (_) {
      return null;
    }
  }

  /// Kapan cache ini terakhir berhasil diperbarui (null kalau belum pernah).
  static DateTime? get lastFetchedAt {
    final raw = _requireBox.get(_timestampKey) as String?;
    if (raw == null) return null;
    return DateTime.tryParse(raw);
  }

  static Future<void> clear() async {
    await _requireBox.delete(_summaryKey);
    await _requireBox.delete(_timestampKey);
  }
}

/// Model data agregat kecamatan, mencerminkan respons dari
/// GET /api/paluta/kecamatan-summary (lihat server.py backend).
library;

class KecamatanSummary {
  final String kecamatan;
  final int jumlahDesa;
  final int jumlahAssignment;
  /// Indikator numerik (jumlah_usaha, kbli_*, punya_nib, dst). Nilai bisa 0
  /// kalau memang nol, ATAU kalau SEMUA desa penyusunnya di-suppress --
  /// cek [partialIndicators] untuk tahu bedanya.
  final Map<String, num> indicators;
  /// Nama indikator yang punya minimal satu desa ter-suppress (n<5) --
  /// artinya jumlah di [indicators] untuk key itu adalah jumlah PARSIAL,
  /// bukan total sebenarnya. UI WAJIB menandai ini, bukan menyembunyikannya.
  final Set<String> partialIndicators;

  const KecamatanSummary({
    required this.kecamatan,
    required this.jumlahDesa,
    required this.jumlahAssignment,
    required this.indicators,
    required this.partialIndicators,
  });

  factory KecamatanSummary.fromJson(Map<String, dynamic> json) {
    final indicators = <String, num>{};
    final partial = <String>{};

    for (final entry in json.entries) {
      final key = entry.key;
      if (key == 'kecamatan' || key == 'jumlah_desa' || key == 'jumlah_assignment') {
        continue;
      }
      if (key.endsWith('_partial')) {
        if (entry.value == true) {
          partial.add(key.substring(0, key.length - '_partial'.length));
        }
        continue;
      }
      if (entry.value is num) {
        indicators[key] = entry.value as num;
      }
    }

    return KecamatanSummary(
      kecamatan: json['kecamatan'] as String? ?? 'UNKNOWN',
      jumlahDesa: (json['jumlah_desa'] as num?)?.toInt() ?? 0,
      jumlahAssignment: (json['jumlah_assignment'] as num?)?.toInt() ?? 0,
      indicators: indicators,
      partialIndicators: partial,
    );
  }

  Map<String, dynamic> toJson() => {
        'kecamatan': kecamatan,
        'jumlah_desa': jumlahDesa,
        'jumlah_assignment': jumlahAssignment,
        ...indicators,
        for (final p in partialIndicators) '${p}_partial': true,
      };

  /// Ambil nilai indikator sebagai persentase dari jumlah_assignment.
  /// Return null kalau indikatornya tidak ada / assignment 0 (hindari div/0).
  double? rate(String indicatorKey) {
    if (jumlahAssignment == 0) return null;
    final v = indicators[indicatorKey];
    if (v == null) return null;
    return (v / jumlahAssignment) * 100;
  }
}

class PalutaSummaryResponse {
  final List<KecamatanSummary> kecamatan;
  final int totalKecamatan;
  final List<String> indicatorKeys;

  const PalutaSummaryResponse({
    required this.kecamatan,
    required this.totalKecamatan,
    required this.indicatorKeys,
  });

  factory PalutaSummaryResponse.fromJson(Map<String, dynamic> json) {
    final list = (json['kecamatan'] as List<dynamic>? ?? [])
        .map((e) => KecamatanSummary.fromJson(e as Map<String, dynamic>))
        .toList();
    return PalutaSummaryResponse(
      kecamatan: list,
      totalKecamatan: (json['total_kecamatan'] as num?)?.toInt() ?? list.length,
      indicatorKeys: (json['indicators'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
        'kecamatan': kecamatan.map((k) => k.toJson()).toList(),
        'total_kecamatan': totalKecamatan,
        'indicators': indicatorKeys,
      };
}

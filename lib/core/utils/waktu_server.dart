/// Waktu dari backend disimpan dalam UTC. Sebagian dikirim tanpa penanda zona
/// (mis. "2026-12-01T08:06:00"), dan `DateTime.parse` menganggap teks seperti itu
/// sebagai waktu lokal HP — akibatnya jam tampil 7 jam lebih awal di WIB.
///
/// Fungsi ini memperlakukan waktu tanpa zona sebagai UTC, lalu mengubahnya
/// ke zona waktu HP (WIB/WITA/WIT otomatis).
DateTime? waktuServer(Object? nilai) {
  if (nilai == null) return null;
  if (nilai is DateTime) return nilai.toLocal();
  var teks = nilai.toString().trim();
  if (teks.isEmpty) return null;
  final adaZona = RegExp(r'(Z|[+-]\d{2}:?\d{2})$', caseSensitive: false).hasMatch(teks);
  if (!adaZona && teks.contains(RegExp(r'\d{2}:\d{2}'))) {
    teks = '${teks.replaceFirst(' ', 'T')}Z';
  }
  return DateTime.tryParse(teks)?.toLocal();
}

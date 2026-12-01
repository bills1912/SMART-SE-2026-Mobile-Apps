/// Koordinat referensi 12 kecamatan di Kabupaten Padang Lawas Utara (Paluta).
///
/// PENTING soal akurasi: ini BUKAN batas administratif presisi survei (kami
/// tidak punya data poligon GeoJSON resmi kecamatan). Titik-titik ini adalah
/// estimasi TITIK PUSAT untuk keperluan visualisasi peta relatif (menaruh
/// marker di peta, bukan menggambar batas wilayah persis).
///
/// Sumber:
/// - PADANG_BOLAK: presisi, dari infobox GeoHack (ibu kota kabupaten,
///   Kelurahan Pasar Gunung Tua) -- 1.535956°N 99.647934°E.
/// - BATANG_ONANG: presisi, dari data resmi Kementerian Perhubungan
///   (lokasi Bandar Udara Aek Godang, kode wilayah 12.20.07) -- 1.398889°N
///   99.430556°E.
/// - Sisanya: estimasi berbasis luas wilayah resmi (BPS/Kemendagri) dan
///   posisi relatif yang disebutkan sumber resmi (mis. kecamatan yang
///   berbatasan dengan Kabupaten Padang Lawas di selatan), DIBULATKAN ke ~2
///   desimal (presisi ~1km). Kalau BPS Paluta punya data batas kecamatan
///   resmi (shapefile/GeoJSON), sebaiknya titik-titik di bawah diganti agar
///   lebih akurat -- lihat catatan di README.
library;

class KecamatanCoordinate {
  final String name;
  final double lat;
  final double lng;
  final bool isPrecise;

  const KecamatanCoordinate({
    required this.name,
    required this.lat,
    required this.lng,
    this.isPrecise = false,
  });
}

/// Key harus PERSIS sama dengan nilai field 'kecamatan' di data backend
/// (huruf kapital semua, sesuai kolom 'Kecamatan' pada data SE2026 asli).
const Map<String, KecamatanCoordinate> kKecamatanPalutaCoordinates = {
  'PADANG BOLAK': KecamatanCoordinate(
    name: 'Padang Bolak', lat: 1.535956, lng: 99.647934, isPrecise: true,
  ),
  'BATANG ONANG': KecamatanCoordinate(
    name: 'Batang Onang', lat: 1.398889, lng: 99.430556, isPrecise: true,
  ),
  'PORTIBI': KecamatanCoordinate(
    name: 'Portibi', lat: 1.41, lng: 99.63,
  ),
  'PADANG BOLAK JULU': KecamatanCoordinate(
    name: 'Padang Bolak Julu', lat: 1.60, lng: 99.60,
  ),
  'PADANG BOLAK TENGGARA': KecamatanCoordinate(
    name: 'Padang Bolak Tenggara', lat: 1.48, lng: 99.75,
  ),
  'HALONGONAN': KecamatanCoordinate(
    name: 'Halongonan', lat: 1.45, lng: 99.75,
  ),
  'HALONGONAN TIMUR': KecamatanCoordinate(
    name: 'Halongonan Timur', lat: 1.45, lng: 99.85,
  ),
  'SIMANGAMBAT': KecamatanCoordinate(
    name: 'Simangambat', lat: 1.35, lng: 99.50,
  ),
  'UJUNG BATU': KecamatanCoordinate(
    name: 'Ujung Batu', lat: 1.65, lng: 99.70,
  ),
  'DOLOK': KecamatanCoordinate(
    name: 'Dolok', lat: 1.85, lng: 99.55,
  ),
  'DOLOK SIGOMPULON': KecamatanCoordinate(
    name: 'Dolok Sigompulon', lat: 1.90, lng: 99.65,
  ),
  'HULU SIHAPAS': KecamatanCoordinate(
    name: 'Hulu Sihapas', lat: 1.42, lng: 99.48,
  ),
};

/// Titik tengah kabupaten (dipakai sebagai posisi awal kamera peta).
/// Dihitung dari bounding box GeoJSON batas kecamatan resmi BPS (kode
/// wilayah 1220) -- lebih akurat drpd estimasi manual sebelumnya.
/// Bounding box: lat 1.2318-2.0422, lng 99.3598-100.3375.
const double kPalutaCenterLat = 1.637;
const double kPalutaCenterLng = 99.849;
const double kPalutaDefaultZoom = 10.0;
/// Batas kabupaten, dipakai utk fitBounds saat peta pertama dibuka.
const double kPalutaBoundsMinLat = 1.2318;
const double kPalutaBoundsMaxLat = 2.0422;
const double kPalutaBoundsMinLng = 99.3598;
const double kPalutaBoundsMaxLng = 100.3375;

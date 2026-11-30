/// Konfigurasi terpusat untuk aplikasi SMART SE2026.
///
/// SEBELUM ada file ini, base URL backend di-hardcode terpisah di 3 file
/// (api_service.dart, dashboard_service.dart, chart_narrative_widget.dart).
/// Ini sudah pernah menyebabkan "drift" -- README sempat menyebut
/// onrender.com padahal kode sudah pindah ke railway.app di beberapa file
/// tapi tidak di semua. Sekarang cukup ubah SATU nilai di sini.
library;

class AppConfig {
  AppConfig._();

  /// Base URL backend (tanpa trailing slash, TANPA suffix '/api').
  ///
  /// Untuk pindah environment (staging/lokal), ganti nilai ini SAJA --
  /// atau lebih baik lagi, pakai --dart-define saat build:
  ///   flutter build apk --dart-define=BACKEND_BASE_URL=https://staging.example.com
  static const String backendBaseUrl = String.fromEnvironment(
    'BACKEND_BASE_URL',
    defaultValue: 'https://smart-se26-agentic-ai-production.up.railway.app',
  );

  /// Base URL API (dengan suffix '/api'), dipakai oleh semua service.
  static const String apiBaseUrl = '$backendBaseUrl/api';

  /// Versi aplikasi -- SAMAKAN dengan `version:` di pubspec.yaml setiap rilis
  /// (atau isi saat build: --dart-define=APP_VERSION=1.0.1).
  static const String appVersion = String.fromEnvironment('APP_VERSION', defaultValue: '1.0.0');

  /// Header identitas klien yang dikirim ke backend di setiap permintaan.
  /// Dipakai Master Admin untuk memisahkan trafik aplikasi seluler vs web dan
  /// melihat sebaran versi aplikasi yang masih dipakai di lapangan.
  /// Tidak berisi data pribadi.
  static const Map<String, String> clientHeaders = {
    'X-Aplikasi': 'smart-se2026-mobile',
    'X-Aplikasi-Versi': appVersion,
  };
}

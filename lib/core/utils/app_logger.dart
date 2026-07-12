import 'package:flutter/foundation.dart';

/// Logger ringan pengganti print().
///
/// Kenapa ini penting: print() di Flutter TETAP jalan di release build
/// (tidak otomatis hilang), jadi log yang berisi hal sensitif (mis. potongan
/// token sesi di api_service.dart) bisa nyangkut di log device produksi.
/// AppLogger.debug() dibungkus kIsWeb/kDebugMode check sehingga otomatis
/// tidak melakukan apa-apa di release build, tanpa perlu hapus manual
/// baris log satu-satu.
///
/// Migrasi dari print() lama:
///   print('[API] ${options.method} ${options.path}');
///   -> AppLogger.debug('[API] ${options.method} ${options.path}');
///
/// Untuk error yang tetap ingin ter-capture di production (mis. dikirim ke
/// crash reporting service nanti), pakai AppLogger.error() -- ini SENGAJA
/// tidak di-gate oleh kDebugMode.
class AppLogger {
  AppLogger._();

  static void debug(String message) {
    if (kDebugMode) {
      debugPrint(message);
    }
  }

  static void error(String message, [Object? error, StackTrace? stackTrace]) {
    // debugPrint (bukan print) supaya pesan panjang tidak terpotong di
    // Android logcat, dan tetap tampil di release build karena error
    // penting untuk diagnosa meskipun aplikasi sudah dirilis.
    debugPrint('[ERROR] $message${error != null ? ' | $error' : ''}');
    if (stackTrace != null && kDebugMode) {
      debugPrint(stackTrace.toString());
    }
  }
}

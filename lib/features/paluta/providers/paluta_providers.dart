import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import '../data/paluta_api_service.dart';
import '../data/paluta_cache_service.dart';
import '../models/kecamatan_summary.dart';
import '../../../core/utils/app_logger.dart';

/// Provider Riverpod untuk modul Paluta Analytics.
///
/// CATATAN ARSITEKTUR: ini satu-satunya bagian aplikasi yang memakai
/// Riverpod -- seluruh fitur lain (chat, dashboard, auth) tetap memakai
/// Provider seperti sebelumnya. Keduanya hidup berdampingan dengan aman
/// karena scope-nya terpisah total (Riverpod cuma dipakai widget di dalam
/// lib/features/paluta/). Ini BUKAN migrasi state management, melainkan
/// modul baru yang sengaja dibangun dgn Riverpod.

final palutaApiServiceProvider = Provider<PalutaApiService>((ref) {
  return PalutaApiService();
});

/// Status konektivitas terkini, dipakai ConnectivityBanner & layar Paluta
/// untuk memutuskan apakah harus fallback ke cache.
final connectivityStatusProvider = StreamProvider<List<ConnectivityResult>>((ref) {
  return Connectivity().onConnectivityChanged;
});

/// Hasil fetch ringkasan kecamatan. Kalau fetch gagal (mis. offline) DAN ada
/// cache lokal, fallback ke cache alih-alih melempar error ke UI.
final kecamatanSummaryProvider =
    FutureProvider.autoDispose<PalutaSummaryResult>((ref) async {
  final api = ref.watch(palutaApiServiceProvider);
  try {
    final fresh = await api.fetchKecamatanSummary();
    await PalutaCacheService.saveSummary(fresh);
    return PalutaSummaryResult(data: fresh, fromCache: false);
  } catch (e) {
    AppLogger.error('[PalutaProviders] Fetch gagal, coba fallback cache', e);
    final cached = PalutaCacheService.loadCachedSummary();
    if (cached != null) {
      return PalutaSummaryResult(
        data: cached,
        fromCache: true,
        cachedAt: PalutaCacheService.lastFetchedAt,
      );
    }
    rethrow;
  }
});

/// Kecamatan yang sedang dipilih user di peta/list (null = belum ada yang dipilih).
final selectedKecamatanProvider = StateProvider<String?>((ref) => null);

/// Detail desa untuk kecamatan yang sedang dipilih.
final desaDetailProvider =
    FutureProvider.autoDispose.family<List<Map<String, dynamic>>, String>(
  (ref, kecamatan) async {
    final api = ref.watch(palutaApiServiceProvider);
    return api.fetchDesaDetail(kecamatan);
  },
);

class PalutaSummaryResult {
  final PalutaSummaryResponse data;
  final bool fromCache;
  final DateTime? cachedAt;

  const PalutaSummaryResult({
    required this.data,
    required this.fromCache,
    this.cachedAt,
  });
}

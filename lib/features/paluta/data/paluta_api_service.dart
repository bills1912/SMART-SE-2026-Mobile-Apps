import 'package:dio/dio.dart';
import '../../../core/config/app_config.dart';
import '../../../core/services/storage_service.dart';
import '../models/kecamatan_summary.dart';

/// Service khusus untuk endpoint /api/paluta/* (data agregat langsung,
/// TANPA lewat pipeline chat AI -- lihat server.py backend).
class PalutaApiService {
  late final Dio _dio;

  PalutaApiService() {
    _dio = Dio(BaseOptions(
      baseUrl: AppConfig.apiBaseUrl,
      // 15 detik (nilai awal) ternyata terlalu ketat -- Railway (terutama
      // tier gratis/hobby) dan MongoDB Atlas (tier M0) butuh waktu lebih
      // lama untuk "bangun" di request pertama setelah idle, kadang 15-25
      // detik. Disamakan dengan konvensi timeout di api_service.dart /
      // dashboard_service.dart yang sudah lebih dulu ada di aplikasi ini.
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(seconds: 60),
      headers: {...AppConfig.clientHeaders},
    ));

    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        final token = await StorageService.getSecure('session_token');
        if (token != null) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        handler.next(options);
      },
    ));
  }

  Future<PalutaSummaryResponse> fetchKecamatanSummary() async {
    final response = await _dio.get('/paluta/kecamatan-summary');
    return PalutaSummaryResponse.fromJson(response.data as Map<String, dynamic>);
  }

  Future<List<Map<String, dynamic>>> fetchDesaDetail(String kecamatan) async {
    final response = await _dio.get(
      '/paluta/desa-detail',
      queryParameters: {'kecamatan': kecamatan},
    );
    final data = response.data as Map<String, dynamic>;
    return (data['desa'] as List<dynamic>? ?? [])
        .cast<Map<String, dynamic>>();
  }

  /// Ambil batas wilayah GeoJSON dari database (bukan lagi file lokal di
  /// aplikasi -- lihat backend/upload_geo_boundaries.py).
  /// [level] = 'kecamatan' | 'desa' | 'sls'.
  Future<Map<String, dynamic>> fetchGeoBoundaries(
    String level, {
    String? kecamatan,
    String? desa,
  }) async {
    final response = await _dio.get(
      '/paluta/geo/$level',
      queryParameters: {
        if (kecamatan != null) 'kecamatan': kecamatan,
        if (desa != null) 'desa': desa,
      },
    );
    return response.data as Map<String, dynamic>;
  }
}

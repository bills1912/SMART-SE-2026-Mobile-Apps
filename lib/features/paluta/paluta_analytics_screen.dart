import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'providers/paluta_providers.dart';
import 'widgets/kecamatan_map_widget.dart';
import 'widgets/adoption_rate_gauge.dart';
import 'widgets/skala_usaha_chart.dart';
import 'widgets/paluta_loading_animation.dart';
import '../../core/theme/app_theme.dart' show AppColors;

/// Layar "Paluta Analytics" -- dashboard khusus data SE2026 riil Kabupaten
/// Padang Lawas Utara. Berbeda dari DashboardScreen (yang menampilkan data
/// nasional lewat chat AI), layar ini baca LANGSUNG dari
/// GET /api/paluta/kecamatan-summary (cepat, tanpa menunggu LLM), dengan
/// cache offline (Hive) dan indikator konektivitas.
///
/// Ini satu-satunya layar di aplikasi yang memakai Riverpod (ConsumerWidget)
/// -- lihat catatan arsitektur di paluta_providers.dart.
class PalutaAnalyticsScreen extends ConsumerWidget {
  const PalutaAnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summaryAsync = ref.watch(kecamatanSummaryProvider);
    final selectedKecamatan = ref.watch(selectedKecamatanProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Paluta Analytics'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Muat ulang',
            onPressed: () => ref.invalidate(kecamatanSummaryProvider),
          ),
        ],
      ),
      body: summaryAsync.when(
        loading: () => const Center(
          child: PalutaLoadingAnimation(
            label: 'Memuat data kecamatan…\n(permintaan pertama bisa lebih lama beberapa detik)',
          ),
        ),
        error: (error, stack) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.cloud_off, size: 48, color: Theme.of(context).colorScheme.error),
                const SizedBox(height: 12),
                const Text(
                  'Gagal memuat data & tidak ada data tersimpan sebelumnya.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 4),
                Text(
                  '$error',
                  style: Theme.of(context).textTheme.bodySmall,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () => ref.invalidate(kecamatanSummaryProvider),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Coba lagi'),
                ),
              ],
            ),
          ),
        ),
        data: (result) => RefreshIndicator(
          onRefresh: () async => ref.invalidate(kecamatanSummaryProvider),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (result.fromCache) _buildCacheBanner(context, result.cachedAt),
              _buildSectionTitle(context, 'Peta Sebaran Usaha per Kecamatan'),
              const SizedBox(height: 8),
              SizedBox(
                height: 320,
                child: KecamatanMapWidget(
                  data: result.data.kecamatan,
                  selectedKecamatan: selectedKecamatan,
                  onKecamatanTap: (kec) {
                    ref.read(selectedKecamatanProvider.notifier).state = kec;
                  },
                ),
              ),
              const SizedBox(height: 24),
              _buildSectionTitle(context, 'Jumlah Usaha Terdata per Kecamatan'),
              const SizedBox(height: 8),
              SizedBox(
                height: 280,
                child: SkalaUsahaChart(data: result.data.kecamatan),
              ),
              const SizedBox(height: 24),
              _buildSectionTitle(context, 'Indikator Adopsi (Total Kabupaten)'),
              const SizedBox(height: 4),
              Text(
                'Persentase dari total usaha/rumah tangga terdata di seluruh kecamatan.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              _buildIndicatorGauges(context, result.data.kecamatan),
              const SizedBox(height: 24),
              if (selectedKecamatan != null) ...[
                _buildSectionTitle(context, 'Detail: ${_titleCase(selectedKecamatan)}'),
                const SizedBox(height: 8),
                _buildKecamatanDetail(context, result.data.kecamatan, selectedKecamatan),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(BuildContext context, String title) {
    return Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold));
  }

  Widget _buildCacheBanner(BuildContext context, DateTime? cachedAt) {
    final formatted = cachedAt != null
        ? DateFormat('d MMM y, HH:mm').format(cachedAt)
        : 'waktu tidak diketahui';
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.orange.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.orange.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          const Icon(Icons.history, color: Colors.orange, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Menampilkan data tersimpan dari $formatted (offline).',
              style: const TextStyle(fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIndicatorGauges(BuildContext context, List<dynamic> kecamatanList) {
    // Agregasi total kabupaten dari seluruh kecamatan untuk 5 indikator utama.
    final indicatorDefs = {
      'punya_nib': 'Kepemilikan NIB',
      'pakai_digital': 'Adopsi Digital',
      'pakai_internet': 'Pemakaian Internet',
      'bersertifikat_halal': 'Sertifikasi Halal',
      'mitra_kdkmp': 'Kemitraan KDKMP',
    };

    int totalAssignment = 0;
    final totals = <String, int>{for (final k in indicatorDefs.keys) k: 0};
    final anySuppressed = <String, bool>{for (final k in indicatorDefs.keys) k: false};

    for (final kec in kecamatanList) {
      totalAssignment += (kec.jumlahAssignment as int);
      for (final key in indicatorDefs.keys) {
        if (kec.partialIndicators.contains(key)) {
          anySuppressed[key] = true;
        }
        totals[key] = (totals[key] ?? 0) + ((kec.indicators[key] ?? 0) as num).toInt();
      }
    }

    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 0.85,
      children: indicatorDefs.entries.map((entry) {
        final count = totals[entry.key] ?? 0;
        final suppressed = anySuppressed[entry.key] ?? false;
        final pct = totalAssignment > 0 ? (count / totalAssignment) * 100 : null;
        return AdoptionRateGauge(
          label: entry.value,
          percentage: pct,
          subtitle: suppressed
              ? 'Sebagian data disensor demi kerahasiaan'
              : '$count dari $totalAssignment',
          color: AppColors.primaryRed,
        );
      }).toList(),
    );
  }

  Widget _buildKecamatanDetail(BuildContext context, List<dynamic> kecamatanList, String kec) {
    final match = kecamatanList.where((k) => k.kecamatan == kec);
    if (match.isEmpty) {
      return const PalutaEmptyState(message: 'Data tidak ditemukan untuk kecamatan ini.');
    }
    final data = match.first;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Jumlah desa: ${data.jumlahDesa}'),
            Text('Jumlah usaha/rumah tangga terdata: ${data.jumlahAssignment}'),
            if (data.partialIndicators.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                'Sebagian indikator di kecamatan ini disensor demi kerahasiaan '
                    '(jumlah usaha di beberapa desa terlalu kecil untuk ditampilkan).',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.error,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _titleCase(String s) {
    if (s.isEmpty) return s;
    return s
        .toLowerCase()
        .split(' ')
        .map((w) => w.isEmpty ? w : '${w[0].toUpperCase()}${w.substring(1)}')
        .join(' ');
  }
}
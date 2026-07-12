import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_charts/charts.dart';
import '../models/kecamatan_summary.dart';

/// Stacked column chart: distribusi jumlah usaha per kecamatan, di-breakdown
/// per kategori (jumlah_assignment total sebagai proxy, karena skala usaha
/// granular per-desa memerlukan query khusus lewat chat -- lihat catatan di
/// README soal skala_usaha_breakdown yang dihasilkan on-demand oleh AI).
///
/// Widget ini menampilkan breakdown UMUM (jumlah usaha per kecamatan,
/// dibandingkan antar kecamatan) yang datanya SELALU tersedia dari endpoint
/// /api/paluta/kecamatan-summary tanpa perlu tanya ke chat AI dulu.
class SkalaUsahaChart extends StatelessWidget {
  final List<KecamatanSummary> data;

  const SkalaUsahaChart({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sorted = [...data]..sort(
        (a, b) => b.jumlahAssignment.compareTo(a.jumlahAssignment),
      );

    return SfCartesianChart(
      title: ChartTitle(
        text: 'Jumlah Usaha Terdata per Kecamatan',
        textStyle: theme.textTheme.titleSmall,
      ),
      primaryXAxis: CategoryAxis(
        labelRotation: 45,
        labelStyle: const TextStyle(fontSize: 10),
      ),
      primaryYAxis: NumericAxis(
        title: AxisTitle(text: 'Jumlah usaha/rumah tangga terdata'),
      ),
      tooltipBehavior: TooltipBehavior(enable: true),
      series: <CartesianSeries>[
        ColumnSeries<KecamatanSummary, String>(
          dataSource: sorted,
          xValueMapper: (d, _) => _titleCase(d.kecamatan),
          yValueMapper: (d, _) => d.jumlahAssignment,
          name: 'Jumlah Terdata',
          color: const Color(0xFFE74C3C),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
          dataLabelSettings: const DataLabelSettings(isVisible: true, labelAlignment: ChartDataLabelAlignment.top),
        ),
      ],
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

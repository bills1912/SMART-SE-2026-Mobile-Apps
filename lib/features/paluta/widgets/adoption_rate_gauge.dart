import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_charts/charts.dart';

/// Kartu gauge radial untuk satu indikator adopsi (mis. "Kepemilikan NIB",
/// "Adopsi Digital", "Sertifikasi Halal") -- persentase 0-100%.
///
/// Dipakai di layar Paluta Analytics. Ini alasan utama syncfusion_flutter_charts
/// diaktifkan kembali: fl_chart (dipakai di seluruh app lain) tidak punya
/// radial/gauge chart bawaan, padahal indikator-indikator SE2026 riil ini
/// (NIB, digital, internet, halal, KDKMP) secara alami berbentuk rate/
/// persentase, bukan ranking -- gauge jauh lebih pas daripada bar/pie.
class AdoptionRateGauge extends StatelessWidget {
  final String label;
  final double? percentage; // null = data disuppress demi privasi
  final String subtitle;
  final Color color;

  const AdoptionRateGauge({
    super.key,
    required this.label,
    required this.percentage,
    required this.subtitle,
    this.color = const Color(0xFFE74C3C),
  });

  bool get _isSuppressed => percentage == null;

  @override
  Widget build(BuildContext context) {
    final value = percentage ?? 0.0;
    final theme = Theme.of(context);

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: theme.textTheme.labelLarge,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            SizedBox(
              height: 140,
              child: _isSuppressed
                  ? _buildSuppressedPlaceholder(theme)
                  : SfCircularChart(
                      margin: EdgeInsets.zero,
                      series: <CircularSeries>[
                        RadialBarSeries<_GaugeDatum, String>(
                          dataSource: [_GaugeDatum('value', value)],
                          xValueMapper: (_GaugeDatum d, _) => d.category,
                          yValueMapper: (_GaugeDatum d, _) => d.value,
                          maximumValue: 100,
                          radius: '95%',
                          innerRadius: '65%',
                          cornerStyle: CornerStyle.bothCurve,
                          pointColorMapper: (_, _) => color,
                          trackColor: color.withValues(alpha: 0.12),
                          dataLabelSettings: const DataLabelSettings(isVisible: false),
                        ),
                      ],
                      annotations: <CircularChartAnnotation>[
                        CircularChartAnnotation(
                          widget: Text(
                            '${value.toStringAsFixed(1)}%',
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: color,
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
            Text(
              subtitle,
              style: theme.textTheme.bodySmall?.copyWith(
                color: _isSuppressed
                    ? theme.colorScheme.error
                    : theme.colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSuppressedPlaceholder(ThemeData theme) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.privacy_tip_outlined, color: theme.colorScheme.error, size: 32),
          const SizedBox(height: 4),
          Text(
            'Disensor',
            style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error),
          ),
        ],
      ),
    );
  }
}

class _GaugeDatum {
  final String category;
  final double value;
  const _GaugeDatum(this.category, this.value);
}

import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

/// Indikator "AI sedang berpikir" pakai animasi Lottie custom (3 titik
/// memantul bergantian) -- dibuat sendiri dari nol
/// (assets/animations/thinking_dots.json), bukan aset pihak ketiga.
class PalutaLoadingAnimation extends StatelessWidget {
  final String? label;
  final double height;

  const PalutaLoadingAnimation({
    super.key,
    this.label,
    this.height = 100,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Lottie.asset(
          'assets/animations/thinking_dots.json',
          height: height,
          repeat: true,
          errorBuilder: (context, error, stackTrace) {
            // Fallback kalau aset gagal dimuat -- jangan sampai layar blank.
            return SizedBox(
              height: height,
              child: const Center(child: CircularProgressIndicator()),
            );
          },
        ),
        if (label != null) ...[
          const SizedBox(height: 8),
          Text(
            label!,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }
}

/// Ilustrasi state kosong (mis. belum ada data desa untuk kecamatan
/// terpilih) -- pakai icon, bukan Lottie, supaya ringan & tidak perlu aset
/// tambahan untuk kasus yang jarang muncul ini.
class PalutaEmptyState extends StatelessWidget {
  final String message;
  final IconData icon;

  const PalutaEmptyState({
    super.key,
    required this.message,
    this.icon = Icons.inbox_outlined,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 48, color: Theme.of(context).colorScheme.outline),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
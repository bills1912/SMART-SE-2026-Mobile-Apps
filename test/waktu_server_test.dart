import 'package:flutter_test/flutter_test.dart';
import 'package:smart_se2026_agentic_ai/core/utils/waktu_server.dart';

void main() {
  test('waktu tanpa zona dianggap UTC', () {
    final w = waktuServer('2026-12-01T08:06:00.123456')!;
    expect(w.toUtc(), DateTime.utc(2026, 12, 1, 8, 6, 0, 123, 456));
  });
  test('waktu ber-zona tidak digeser dua kali', () {
    expect(waktuServer('2026-12-01T08:06:00Z')!.toUtc(), DateTime.utc(2026, 12, 1, 8, 6));
    expect(waktuServer('2026-12-01T15:06:00+07:00')!.toUtc(), DateTime.utc(2026, 12, 1, 8, 6));
    final bolakBalik = waktuServer(DateTime.utc(2026, 12, 1, 8, 6).toLocal().toUtc().toIso8601String())!;
    expect(bolakBalik.toUtc(), DateTime.utc(2026, 12, 1, 8, 6));
  });
  test('kosong / tidak valid', () {
    expect(waktuServer(null), isNull);
    expect(waktuServer(''), isNull);
    expect(waktuServer('bukan tanggal'), isNull);
  });
}

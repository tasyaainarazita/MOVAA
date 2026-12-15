/// Format tanggal, waktu, dan durasi dalam Bahasa Indonesia.
///
/// Dibuat manual (tanpa inisialisasi locale intl) agar ringan dan tidak bisa
/// gagal saat runtime. Memperbaiki bug "durasi <1 menit tampil 0m" — kini
/// durasi pendek ditampilkan dalam detik ("18 detik").
library;

const List<String> _hari = [
  'Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min', //
];
const List<String> _bulan = [
  'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', //
  'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des', //
];

String _pad2(int n) => n.toString().padLeft(2, '0');

/// "Sen, 17 Nov".
String fmtTanggalId(DateTime d) =>
    '${_hari[d.weekday - 1]}, ${d.day} ${_bulan[d.month - 1]}';

/// "Sen, 17 Nov · 14:08".
String fmtTanggalJamId(DateTime d) =>
    '${fmtTanggalId(d)} · ${_pad2(d.hour)}:${_pad2(d.minute)}';

/// "Sen, 17 Nov 2026".
String fmtTanggalLengkapId(DateTime d) =>
    '${_hari[d.weekday - 1]}, ${d.day} ${_bulan[d.month - 1]} ${d.year}';

/// "14:08".
String fmtJam(DateTime d) => '${_pad2(d.hour)}:${_pad2(d.minute)}';

/// Inisial hari untuk sumbu chart mingguan: S, S, R, K, J, S, M.
String inisialHariId(DateTime d) => _hari[d.weekday - 1][0];

/// Singkatan hari: "Sen".
String hariSingkatId(DateTime d) => _hari[d.weekday - 1];

/// Durasi ramah: "<1 mnt" -> "18 detik", "<1 jam" -> "25 mnt",
/// ">=1 jam" -> "1 jam 20 mnt".
String fmtDurasiId(Duration d) {
  if (d.inSeconds < 60) return '${d.inSeconds} detik';
  if (d.inMinutes < 60) {
    final s = d.inSeconds.remainder(60);
    return s == 0 ? '${d.inMinutes} menit' : '${d.inMinutes} mnt $s dtk';
  }
  final h = d.inHours;
  final m = d.inMinutes.remainder(60);
  return m == 0 ? '$h jam' : '$h jam $m mnt';
}

/// Durasi ringkas untuk kartu statistik: "18 dtk", "25 mnt", "1,5 jam".
String fmtDurasiRingkasId(Duration d) {
  if (d.inSeconds < 60) return '${d.inSeconds} dtk';
  if (d.inMinutes < 60) return '${d.inMinutes} mnt';
  final jam = d.inMinutes / 60;
  return '${jam.toStringAsFixed(1).replaceAll('.', ',')} jam';
}

/// Durasi waktu layar dalam jam & menit penuh: "0 menit", "45 menit",
/// "2 jam", "2 jam 15 menit". Dibulatkan ke menit (detik diabaikan).
String fmtJamMenitId(Duration d) {
  final totalMinutes = d.inMinutes;
  if (totalMinutes <= 0) return '0 menit';
  final h = totalMinutes ~/ 60;
  final m = totalMinutes % 60;
  if (h == 0) return '$m menit';
  if (m == 0) return '$h jam';
  return '$h jam $m menit';
}

/// Timer sesi berjalan: "mm:ss" atau "h:mm:ss".
String fmtJamSesi(Duration d) {
  final m = _pad2(d.inMinutes.remainder(60));
  final s = _pad2(d.inSeconds.remainder(60));
  final h = d.inHours;
  return h > 0 ? '$h:$m:$s' : '$m:$s';
}

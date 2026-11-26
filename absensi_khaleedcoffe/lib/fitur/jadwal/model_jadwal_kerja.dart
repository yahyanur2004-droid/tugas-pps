class JadwalKerja {
  const JadwalKerja({
    this.id = 0,
    required this.date,
    required this.name,
    required this.time,
    required this.branch,
  });

  final int id;
  final DateTime date;
  final String name;
  final String time;
  final String branch;

  bool get isDayOff => name == 'Libur';

  int get durasiJam {
    final parts = time.split(RegExp(r'[–-]'));
    if (parts.length != 2) return 0;
    int? menit(String value) {
      final p = value.trim().split(':');
      if (p.length < 2) return null;
      final h = int.tryParse(p[0]);
      final m = int.tryParse(p[1]);
      return h == null || m == null ? null : h * 60 + m;
    }

    final start = menit(parts[0]);
    final end = menit(parts[1]);
    if (start == null || end == null) return 0;
    return ((end >= start ? end - start : end + 1440 - start) / 60).round();
  }
}

class PengajuanPerubahanJadwal {
  const PengajuanPerubahanJadwal({
    required this.id,
    required this.schedule,
    required this.replacementShift,
    required this.reason,
    required this.colleague,
  });

  final String id;
  final JadwalKerja schedule;
  final String replacementShift;
  final String reason;
  final String? colleague;
}

class PenyimpananPengajuanJadwal {
  static final List<PengajuanPerubahanJadwal> requests = [];
  static int _nextRequestNumber = 0;

  static String createRequestId(DateTime date) {
    _nextRequestNumber += 1;
    final year = (date.year % 100).toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    final number = _nextRequestNumber.toString().padLeft(2, '0');
    return 'SFT-$year$month$day-$number';
  }
}

const hariKerja = [
  'Senin',
  'Selasa',
  'Rabu',
  'Kamis',
  'Jumat',
  'Sabtu',
  'Minggu',
];

const singkatanHariKerja = ['SEN', 'SEL', 'RAB', 'KAM', 'JUM', 'SAB', 'MIN'];

const namaBulan = [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

String formatTanggalJadwal(DateTime date) {
  return '${hariKerja[date.weekday - 1]}, ${date.day} '
      '${namaBulan[date.month - 1]} ${date.year}';
}

String formatRentangTanggalJadwal(DateTime start, DateTime end) {
  if (start.month == end.month && start.year == end.year) {
    return '${start.day}–${end.day} ${namaBulan[end.month - 1]} ${end.year}';
  }
  if (start.year == end.year) {
    return '${start.day} ${namaBulan[start.month - 1]} – '
        '${end.day} ${namaBulan[end.month - 1]} ${end.year}';
  }
  return '${start.day} ${namaBulan[start.month - 1]} ${start.year} – '
      '${end.day} ${namaBulan[end.month - 1]} ${end.year}';
}

DateTime tanggalWibSaatIni() {
  final now = DateTime.now().toUtc().add(const Duration(hours: 7));
  return DateTime(now.year, now.month, now.day);
}

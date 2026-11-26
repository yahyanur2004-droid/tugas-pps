import 'package:flutter/material.dart';

import '../../core/api.dart';
import '../../core/app_colors.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/page_header.dart';
import 'halaman_pengajuan_perubahan_jadwal.dart';
import 'model_jadwal_kerja.dart';

const _ungu = Color(0xFF6A56B5);

class HalamanJadwalKerja extends StatefulWidget {
  const HalamanJadwalKerja({super.key});

  @override
  State<HalamanJadwalKerja> createState() => _StatusHalamanJadwalKerja();
}

class _StatusHalamanJadwalKerja extends State<HalamanJadwalKerja> {
  late DateTime _awalMinggu;
  late DateTime _terpilih;
  final Map<DateTime, JadwalKerja> _jadwal = {};
  bool _memuat = true;
  String? _galat;

  @override
  void initState() {
    super.initState();
    _terpilih = tanggalWibSaatIni();
    _awalMinggu = _terpilih.subtract(Duration(days: _terpilih.weekday - 1));
    _muat();
  }

  static String _jam(Object? value) {
    final text = '$value';
    return text.length >= 5 ? text.substring(0, 5) : text;
  }

  Future<void> _muat() async {
    setState(() {
      _memuat = true;
      _galat = null;
    });
    try {
      final rows =
          ((await Api.instance.request('jadwal'))['data'] as List<dynamic>)
              .cast<Map<String, dynamic>>();
      if (!mounted) return;
      _jadwal.clear();
      for (final row in rows) {
        final parsed = DateTime.tryParse('${row['tanggal']}');
        if (parsed == null) continue;
        final tanggal = DateTime(parsed.year, parsed.month, parsed.day);
        final ada = row['nama'] != null;
        _jadwal[tanggal] = JadwalKerja(
          id: (row['id'] as num).toInt(),
          date: tanggal,
          name: ada ? '${row['nama']}' : 'Libur',
          time: ada
              ? '${_jam(row['jam_mulai'])}–${_jam(row['jam_selesai'])}'
              : '',
          branch: '${row['cabang'] ?? '-'}',
        );
      }
      setState(() {});
    } on ApiException catch (error) {
      if (mounted) setState(() => _galat = error.message);
    } finally {
      if (mounted) setState(() => _memuat = false);
    }
  }

  List<DateTime> get _hari => [
    for (var i = 0; i < 7; i++) _awalMinggu.add(Duration(days: i)),
  ];

  JadwalKerja _untuk(DateTime tanggal) =>
      _jadwal[tanggal] ??
      JadwalKerja(date: tanggal, name: 'Libur', time: '', branch: '-');

  void _geser(int minggu) {
    setState(() {
      _awalMinggu = _awalMinggu.add(Duration(days: 7 * minggu));
      final hariIni = tanggalWibSaatIni();
      _terpilih =
          !hariIni.isBefore(_awalMinggu) &&
              hariIni.isBefore(_awalMinggu.add(const Duration(days: 7)))
          ? hariIni
          : _awalMinggu;
    });
  }

  Future<void> _ubahShift(JadwalKerja jadwal) async {
    if (jadwal.isDayOff || jadwal.id == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilih hari yang memiliki shift.')),
      );
      return;
    }
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) =>
            Scaffold(body: HalamanPengajuanPerubahanJadwal(jadwal: jadwal)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hari = _hari;
    final jadwalMinggu = [for (final d in hari) _untuk(d)];
    final kerja = jadwalMinggu.where((j) => !j.isDayOff).toList();
    final totalJam = kerja.fold<int>(0, (sum, j) => sum + j.durasiJam);
    final terpilih = _untuk(_terpilih);

    return SafeArea(
      child: Column(
        children: [
          const PageHeader(
            title: 'Jadwal Kerja',
            subtitle: 'Jadwal kerja mingguan Anda',
            icon: Icons.calendar_month_outlined,
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _muat,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
                children: [
                  _NavigatorMinggu(
                    label: formatRentangTanggalJadwal(hari.first, hari.last),
                    onPrev: () => _geser(-1),
                    onNext: () => _geser(1),
                  ),
                  const SizedBox(height: 13),
                  if (_memuat)
                    const Padding(
                      padding: EdgeInsets.all(40),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (_galat != null)
                    EmptyState(
                      icon: Icons.cloud_off_outlined,
                      title: 'Gagal memuat jadwal',
                      message: _galat!,
                    )
                  else ...[
                    _KartuShift(
                      jadwal: terpilih,
                      hariIni: _terpilih == tanggalWibSaatIni(),
                    ),
                    const SizedBox(height: 12),
                    _KartuRingkasan(
                      totalJam: totalJam,
                      hariKerja: kerja.length,
                      hariLibur: 7 - kerja.length,
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'MINGGU INI',
                      style: TextStyle(
                        color: kBlue,
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.5,
                      ),
                    ),
                    const SizedBox(height: 3),
                    const Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Daftar shift',
                            style: TextStyle(
                              color: kNavy,
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        Text('GMT+7', style: TextStyle(fontSize: 9)),
                      ],
                    ),
                    const SizedBox(height: 10),
                    for (var i = 0; i < 7; i++) ...[
                      _BarisHari(
                        jadwal: jadwalMinggu[i],
                        hari: i,
                        dipilih: hari[i] == _terpilih,
                        onTap: () => setState(() => _terpilih = hari[i]),
                      ),
                      const SizedBox(height: 7),
                    ],
                    const SizedBox(height: 8),
                    InkWell(
                      onTap: () => _ubahShift(terpilih),
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 13,
                        ),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF7A62C9), Color(0xFF5B49A8)],
                          ),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.swap_horiz, color: Colors.white),
                            SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Ubah Shift',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Text(
                                    'Ajukan perubahan jadwal kerja',
                                    style: TextStyle(
                                      color: Colors.white70,
                                      fontSize: 10,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(Icons.chevron_right, color: Colors.white70),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NavigatorMinggu extends StatelessWidget {
  const _NavigatorMinggu({
    required this.label,
    required this.onPrev,
    required this.onNext,
  });

  final String label;
  final VoidCallback onPrev;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    Widget tombol(IconData icon, VoidCallback onTap) => Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(11),
        side: const BorderSide(color: kBorder),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(11),
        child: SizedBox(
          width: 36,
          height: 36,
          child: Icon(icon, color: kNavy, size: 20),
        ),
      ),
    );
    return Row(
      children: [
        tombol(Icons.chevron_left, onPrev),
        Expanded(
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: kNavy,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        tombol(Icons.chevron_right, onNext),
      ],
    );
  }
}

class _KartuShift extends StatelessWidget {
  const _KartuShift({required this.jadwal, required this.hariIni});

  final JadwalKerja jadwal;
  final bool hariIni;

  @override
  Widget build(BuildContext context) {
    final libur = jadwal.isDayOff;
    final d = jadwal.date;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF2F80D1), Color(0xFF1E5FA8)],
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: kBlue.withAlpha(50),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.circle, color: Color(0xFF4ADE80), size: 7),
                    const SizedBox(width: 5),
                    Text(
                      hariIni ? 'Shift hari ini' : 'Shift terpilih',
                      style: const TextStyle(color: Colors.white, fontSize: 9),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              Text(
                '${hariKerja[d.weekday - 1]}, ${d.day} ${namaBulan[d.month - 1]}',
                style: const TextStyle(color: Colors.white70, fontSize: 10),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            libur ? 'LIBUR' : jadwal.name.toUpperCase(),
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 10,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            libur ? 'Tidak ada jadwal' : jadwal.time,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          if (!libur) ...[
            Text(
              '${jadwal.durasiJam} jam kerja · Istirahat 1 jam',
              style: const TextStyle(color: Colors.white70, fontSize: 10),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(
                  Icons.location_on_outlined,
                  color: Colors.white70,
                  size: 14,
                ),
                const SizedBox(width: 5),
                Text(
                  'Cabang ${jadwal.branch}',
                  style: const TextStyle(color: Colors.white, fontSize: 10),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _KartuRingkasan extends StatelessWidget {
  const _KartuRingkasan({
    required this.totalJam,
    required this.hariKerja,
    required this.hariLibur,
  });

  final int totalJam;
  final int hariKerja;
  final int hariLibur;

  @override
  Widget build(BuildContext context) {
    Widget item(String nilai, String label) => Expanded(
      child: Column(
        children: [
          Text(
            nilai,
            style: const TextStyle(
              color: kNavy,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 3),
          Text(label, style: const TextStyle(fontSize: 9)),
        ],
      ),
    );
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: kBorder),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          item('$totalJam jam', 'Total jam'),
          item('$hariKerja hari', 'Hari kerja'),
          item('$hariLibur hari', 'Hari libur'),
        ],
      ),
    );
  }
}

class _BarisHari extends StatelessWidget {
  const _BarisHari({
    required this.jadwal,
    required this.hari,
    required this.dipilih,
    required this.onTap,
  });

  final JadwalKerja jadwal;
  final int hari;
  final bool dipilih;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final libur = jadwal.isDayOff;
    final hariIni = jadwal.date == tanggalWibSaatIni();
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: dipilih || hariIni ? kLightBlue : Colors.white,
          border: Border.all(color: dipilih || hariIni ? kBlue : kBorder),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              padding: const EdgeInsets.symmetric(vertical: 6),
              decoration: BoxDecoration(
                color: hariIni ? kBlue : kGreySoft,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Column(
                children: [
                  Text(
                    singkatanHariKerja[hari],
                    style: TextStyle(
                      color: hariIni ? Colors.white70 : kMuted,
                      fontSize: 8,
                    ),
                  ),
                  Text(
                    '${jadwal.date.day}',
                    style: TextStyle(
                      color: hariIni ? Colors.white : kNavy,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    libur ? 'Libur' : jadwal.name,
                    style: const TextStyle(
                      color: kNavy,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    libur ? 'Tidak ada jadwal' : 'Cabang ${jadwal.branch}',
                    style: const TextStyle(fontSize: 9),
                  ),
                ],
              ),
            ),
            Text(
              libur ? '–' : jadwal.time,
              style: TextStyle(
                color: libur ? kMuted : _ungu,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

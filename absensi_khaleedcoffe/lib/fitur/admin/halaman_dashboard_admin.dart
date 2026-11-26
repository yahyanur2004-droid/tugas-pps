import 'package:flutter/material.dart';

import '../../core/api.dart';
import '../../core/app_colors.dart';
import '../data/halaman_data.dart';
import 'halaman_data_pegawai.dart';
import 'halaman_kelola_jadwal.dart';
import 'halaman_rekap_absensi.dart';
import 'halaman_surat_peringatan.dart';

const _bulan = [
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

class HalamanDashboardAdmin extends StatefulWidget {
  const HalamanDashboardAdmin({super.key});

  @override
  State<HalamanDashboardAdmin> createState() => _HalamanDashboardAdminState();
}

class _HalamanDashboardAdminState extends State<HalamanDashboardAdmin> {
  late Future<Map<String, dynamic>> _future = _muat();
  bool _memproses = false;

  Future<Map<String, dynamic>> _muat() async {
    final response = await Api.instance.request('admin_dashboard');
    final data = response['data'];
    if (data is! Map<String, dynamic>) {
      throw const ApiException('Respons dashboard tidak valid.');
    }
    return data;
  }

  Future<void> _segarkan() async {
    final baru = _muat();
    setState(() => _future = baru);
    try {
      await baru;
    } on ApiException {
      // Kesalahan ditampilkan oleh FutureBuilder.
    }
  }

  void _pesan(String teks) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(teks)));

  Future<void> _keluar() async {
    try {
      await Api.instance.logout();
    } on ApiException catch (e) {
      if (mounted) _pesan(e.message);
    }
  }

  Future<void> _putuskan(Map<String, dynamic> item, String keputusan) async {
    if (_memproses) return;
    setState(() => _memproses = true);
    try {
      final response = await Api.instance.request(
        'admin_keputusan',
        data: {'jenis': item['kode'], 'id': item['id'], 'keputusan': keputusan},
      );
      if (!mounted) return;
      _pesan('${response['message'] ?? 'Keputusan disimpan.'}');
      await _segarkan();
    } on ApiException catch (e) {
      if (mounted) _pesan(e.message);
    } finally {
      if (mounted) setState(() => _memproses = false);
    }
  }

  void _buka(String route, String judul, IconData ikon) {
    if (route == 'admin_jadwal' ||
        route == 'admin_pegawai' ||
        route == 'admin_absensi' ||
        route == 'admin_peringatan') {
      Navigator.of(context)
          .push(
            MaterialPageRoute<void>(
              builder: (_) => switch (route) {
                'admin_jadwal' => const HalamanKelolaJadwal(),
                'admin_absensi' => const HalamanRekapAbsensi(),
                'admin_peringatan' => const HalamanSuratPeringatan(),
                _ => const HalamanDataPegawai(),
              },
            ),
          )
          .then((_) => _segarkan());
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          appBar: AppBar(backgroundColor: kBackground),
          body: HalamanData(route: route, title: judul, icon: ikon),
        ),
      ),
    );
  }

  String _sapaan() {
    final jam = DateTime.now().hour;
    if (jam < 11) return 'Selamat pagi';
    if (jam < 15) return 'Selamat siang';
    if (jam < 18) return 'Selamat sore';
    return 'Selamat malam';
  }

  String _tanggal(String? iso) {
    final d = DateTime.tryParse(iso ?? '') ?? DateTime.now();
    return '${d.day} ${_bulan[d.month - 1]} ${d.year}';
  }

  String _jam(Object? nilai) {
    final teks = '$nilai';
    return teks.length >= 5 ? teks.substring(0, 5) : teks;
  }

  String _jamMasuk(Object? nilai) {
    final teks = nilai?.toString() ?? '';
    return teks.length >= 16 ? teks.substring(11, 16) : '--';
  }

  String _inisial(Object? nama) {
    final teks = '$nama';
    return teks.isEmpty ? '?' : teks[0].toUpperCase();
  }

  List<Map<String, dynamic>> _daftar(Object? nilai) =>
      nilai is List ? nilai.whereType<Map<String, dynamic>>().toList() : [];

  void _lihatPetugas(
    Map<String, dynamic> giliran,
    List<Map<String, dynamic>> semua,
  ) {
    final petugas = semua
        .where((k) => _jam(k['jam_mulai']) == _jam(giliran['jam_mulai']))
        .toList();
    final cabang = <String>{
      for (final p in petugas)
        if (p['cabang'] != null) '${p['cabang']}',
    }.toList();
    String? dipilih;
    const ungu = Color(0xFF6A56B5);
    showDialog<void>(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setDialog) {
          final tampil = petugas
              .where((p) => dipilih == null || p['cabang'] == dipilih)
              .toList();
          return Dialog(
            backgroundColor: Colors.white,
            insetPadding: const EdgeInsets.all(20),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(28),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 20, 20, 16),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'DETAIL PENUGASAN',
                                style: TextStyle(
                                  fontSize: 10,
                                  letterSpacing: 1.2,
                                  fontWeight: FontWeight.w700,
                                  color: ungu,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                '${giliran['nama']}',
                                style: const TextStyle(
                                  fontSize: 26,
                                  color: kNavy,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  const Icon(
                                    Icons.schedule,
                                    size: 16,
                                    color: kMuted,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    '${_jam(giliran['jam_mulai']).replaceAll(':', '.')}–${_jam(giliran['jam_selesai']).replaceAll(':', '.')}',
                                    style: const TextStyle(color: kMuted),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          style: TextButton.styleFrom(
                            backgroundColor: const Color(0xFFEFEAF8),
                            foregroundColor: ungu,
                          ),
                          child: const Text('Tutup'),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  Flexible(
                    child: ListView(
                      shrinkWrap: true,
                      padding: const EdgeInsets.all(16),
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF1EDF9),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.location_on_outlined,
                                size: 18,
                                color: ungu,
                              ),
                              const SizedBox(width: 8),
                              const Text(
                                'Pilih cabang',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12,
                                  color: ungu,
                                ),
                              ),
                              const Spacer(),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: kBorder),
                                ),
                                child: DropdownButtonHideUnderline(
                                  child: DropdownButton<String?>(
                                    value: dipilih,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: kNavy,
                                    ),
                                    items: [
                                      const DropdownMenuItem<String?>(
                                        value: null,
                                        child: Text('Semua cabang'),
                                      ),
                                      for (final c in cabang)
                                        DropdownMenuItem<String?>(
                                          value: c,
                                          child: Text(c),
                                        ),
                                    ],
                                    onChanged: (v) =>
                                        setDialog(() => dipilih = v),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Petugas dan jam masuk',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: ungu,
                          ),
                        ),
                        const SizedBox(height: 8),
                        if (tampil.isEmpty)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 16),
                            child: Text('Belum ada petugas terjadwal.'),
                          ),
                        for (final p in tampil)
                          Container(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            decoration: const BoxDecoration(
                              border: Border(
                                bottom: BorderSide(color: kBorder),
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 48,
                                  height: 48,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: kLightBlue,
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Text(
                                    _inisial(p['nama']),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: kBlue,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${p['nama']}',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          color: kNavy,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Row(
                                        children: [
                                          const Icon(
                                            Icons.location_on_outlined,
                                            size: 13,
                                            color: ungu,
                                          ),
                                          const SizedBox(width: 4),
                                          Flexible(
                                            child: Text(
                                              '${p['cabang'] ?? '-'}',
                                              style: const TextStyle(
                                                fontSize: 11,
                                                color: kMuted,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    const Text(
                                      'Masuk',
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: kMuted,
                                      ),
                                    ),
                                    Text(
                                      _jamMasuk(
                                        p['waktu_masuk'],
                                      ).replaceAll(':', '.'),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        color: kNavy,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _kotak({required Widget child, EdgeInsets? padding}) => Container(
    padding: padding ?? const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: kBorder),
    ),
    child: child,
  );

  Widget _judulBagian(String kecil, String besar, {Widget? aksi}) => Row(
    crossAxisAlignment: CrossAxisAlignment.end,
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              kecil,
              style: const TextStyle(
                fontSize: 10,
                letterSpacing: 1.2,
                fontWeight: FontWeight.w700,
                color: kBlue,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              besar,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w500,
                color: kNavy,
              ),
            ),
          ],
        ),
      ),
      ?aksi,
    ],
  );

  Widget _header(Map<String, dynamic> d) {
    final jumlah = (d['statistik'] as Map?)?['pengajuan'] ?? 0;
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: kPurple,
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Text(
            'K',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              fontSize: 18,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Panel Admin',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: kNavy,
                ),
              ),
              Text(
                '${d['cabang'] ?? 'Semua cabang'}',
                style: const TextStyle(fontSize: 11, color: kMuted),
              ),
            ],
          ),
        ),
        Badge(
          isLabelVisible: jumlah is int && jumlah > 0,
          label: Text('$jumlah'),
          child: _tombolIkon(
            Icons.notifications_none,
            kNavy,
            () => _pesan('$jumlah pengajuan menunggu keputusan.'),
          ),
        ),
        const SizedBox(width: 10),
        _tombolIkon(Icons.logout, kRed, _keluar),
      ],
    );
  }

  Widget _tombolIkon(IconData ikon, Color warna, VoidCallback aksi) => InkWell(
    borderRadius: BorderRadius.circular(12),
    onTap: aksi,
    child: Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: kBorder),
      ),
      child: Icon(ikon, color: warna, size: 20),
    ),
  );

  Widget _kartuShift(Map<String, dynamic> d) {
    final dariServer = _daftar(d['giliran']);
    final giliran = dariServer.isNotEmpty
        ? dariServer
        : <Map<String, dynamic>>[
            {'nama': 'Shift 1', 'jam_mulai': '08:00', 'jam_selesai': '16:00'},
            {'nama': 'Shift 2', 'jam_mulai': '16:00', 'jam_selesai': '00:00'},
            {'nama': 'Shift 3', 'jam_mulai': '00:00', 'jam_selesai': '08:00'},
          ];
    final kehadiran = _daftar(d['kehadiran']);
    final sekarang = DateTime.now();
    final jamSekarang =
        '${sekarang.hour.toString().padLeft(2, '0')}:${sekarang.minute.toString().padLeft(2, '0')} WIB';
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF4B3A8C), Color(0xFF6A56B5)],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'JADWAL SHIFT HARI INI',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 9,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  jamSekarang,
                  style: const TextStyle(color: Colors.white, fontSize: 10),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            _tanggal(d['tanggal'] as String?),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              for (var i = 0; i < giliran.length; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.white24),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.schedule,
                              color: Colors.white70,
                              size: 13,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Shift ${i + 1}',
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            '${_jam(giliran[i]['jam_mulai']).replaceAll(':', '.')}-${_jam(giliran[i]['jam_selesai']).replaceAll(':', '.')}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        InkWell(
                          onTap: () => _lihatPetugas(giliran[i], kehadiran),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: Colors.white38),
                            ),
                            child: const Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Flexible(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      'Lihat petugas',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 9,
                                      ),
                                    ),
                                  ),
                                ),
                                Icon(
                                  Icons.chevron_right,
                                  color: Colors.white,
                                  size: 14,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _kartuStatistik(
    IconData ikon,
    Color warna,
    Color latar,
    Object? angka,
    String label,
  ) => Expanded(
    child: _kotak(
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: latar,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(ikon, color: warna, size: 18),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${angka ?? 0}',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: kNavy,
                ),
              ),
              Text(label, style: const TextStyle(fontSize: 10, color: kMuted)),
            ],
          ),
        ],
      ),
    ),
  );

  Widget _statistik(Map<String, dynamic> d) {
    final s = (d['statistik'] as Map?) ?? {};
    return Column(
      children: [
        Row(
          children: [
            _kartuStatistik(
              Icons.groups_outlined,
              kBlue,
              kLightBlue,
              s['total_pegawai'],
              'Total pegawai',
            ),
            const SizedBox(width: 10),
            _kartuStatistik(
              Icons.access_time,
              kOrange,
              kOrangeSoft,
              s['hadir'],
              'Hadir hari ini',
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            _kartuStatistik(
              Icons.calendar_today_outlined,
              kGreen,
              kGreenSoft,
              s['shift_aktif'],
              'Shift aktif',
            ),
            const SizedBox(width: 10),
            _kartuStatistik(
              Icons.description_outlined,
              kPurple,
              kPurpleSoft,
              s['pengajuan'],
              'Pengajuan',
            ),
          ],
        ),
      ],
    );
  }

  Widget _itemMenu(
    IconData ikon,
    Color warna,
    Color latar,
    String judul,
    String sub,
    String route,
  ) => Expanded(
    child: InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => _buka(route, judul, ikon),
      child: _kotak(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: latar,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(ikon, color: warna, size: 18),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    judul,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: kNavy,
                    ),
                  ),
                  Text(sub, style: const TextStyle(fontSize: 9, color: kMuted)),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, size: 16, color: kMuted),
          ],
        ),
      ),
    ),
  );

  Widget _menuCepat() => Column(
    children: [
      Row(
        children: [
          _itemMenu(
            Icons.calendar_month_outlined,
            kBlue,
            kLightBlue,
            'Kelola Jadwal',
            'Atur shift pegawai',
            'admin_jadwal',
          ),
          const SizedBox(width: 10),
          _itemMenu(
            Icons.badge_outlined,
            kBlue,
            kLightBlue,
            'Data Pegawai',
            'Daftar pegawai',
            'admin_pegawai',
          ),
        ],
      ),
      const SizedBox(height: 10),
      Row(
        children: [
          _itemMenu(
            Icons.history,
            kPurple,
            kPurpleSoft,
            'Rekap Absensi',
            'Laporan kehadiran',
            'admin_absensi',
          ),
          const SizedBox(width: 10),
          _itemMenu(
            Icons.warning_amber_rounded,
            kRed,
            kRedSoft,
            'Surat Peringatan',
            'Kelola peringatan',
            'admin_peringatan',
          ),
        ],
      ),
    ],
  );

  Widget _kehadiran(List<Map<String, dynamic>> daftar) => _kotak(
    padding: EdgeInsets.zero,
    child: daftar.isEmpty
        ? const Padding(
            padding: EdgeInsets.all(16),
            child: Text('Belum ada pegawai terjadwal hari ini.'),
          )
        : Column(
            children: [
              for (final k in daftar.take(8))
                ListTile(
                  dense: true,
                  leading: CircleAvatar(
                    radius: 16,
                    backgroundColor: kLightBlue,
                    child: Text(
                      _inisial(k['nama']),
                      style: const TextStyle(fontSize: 12, color: kNavy),
                    ),
                  ),
                  title: Text(
                    '${k['nama']}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: Text(
                    '${k['giliran']}',
                    style: const TextStyle(fontSize: 10),
                  ),
                  trailing: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        _jamMasuk(k['waktu_masuk']),
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        k['status'] == null ? 'Belum masuk' : '${k['status']}',
                        style: TextStyle(
                          fontSize: 9,
                          color: switch (k['status']) {
                            'Hadir' => kGreen,
                            'Terlambat' => kOrange,
                            _ => kMuted,
                          },
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
  );

  Widget _kartuPengajuan(Map<String, dynamic> p) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: _kotak(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: kLightBlue,
                child: Text(
                  _inisial(p['nama']),
                  style: const TextStyle(fontSize: 12, color: kNavy),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${p['nama']}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      p['kode'] == 'izin'
                          ? 'Pengajuan izin'
                          : 'Perubahan jadwal',
                      style: const TextStyle(fontSize: 10, color: kMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: kBackground,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${p['detail']}'.toUpperCase(),
                  style: const TextStyle(
                    fontSize: 9,
                    letterSpacing: 1,
                    color: kMuted,
                  ),
                ),
                Text(
                  _tanggal(p['tanggal'] as String?),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  '${p['alasan']}',
                  style: const TextStyle(fontSize: 10, color: kMuted),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: kRed,
                    backgroundColor: kRedSoft,
                    side: const BorderSide(color: Color(0xFFF2C4C2)),
                    minimumSize: const Size.fromHeight(44),
                  ),
                  onPressed: _memproses ? null : () => _putuskan(p, 'Ditolak'),
                  child: const Text('Tolak'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: kGreen,
                    minimumSize: const Size.fromHeight(44),
                  ),
                  onPressed: _memproses
                      ? null
                      : () => _putuskan(p, 'Disetujui'),
                  icon: const Icon(Icons.check, size: 18),
                  label: const Text('Setujui'),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );

  Widget _persetujuan(List<Map<String, dynamic>> daftar) {
    if (daftar.isEmpty) {
      return _kotak(child: const Text('Tidak ada pengajuan yang menunggu.'));
    }
    return Column(children: [for (final p in daftar) _kartuPengajuan(p)]);
  }

  Widget _isi(Map<String, dynamic> d) {
    final jumlah = (d['statistik'] as Map?)?['pengajuan'] ?? 0;
    return RefreshIndicator(
      onRefresh: _segarkan,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _header(d),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${_sapaan()}, ${d['nama']}',
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w500,
                        color: kNavy,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Berikut ringkasan operasional hari ini.',
                      style: TextStyle(fontSize: 11, color: kMuted),
                    ),
                  ],
                ),
              ),
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: kPurpleSoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.verified_user_outlined, color: kPurple),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _kartuShift(d),
          const SizedBox(height: 12),
          _statistik(d),
          const SizedBox(height: 22),
          _judulBagian('AKSES PENGELOLAAN', 'Menu cepat'),
          const SizedBox(height: 12),
          _menuCepat(),
          const SizedBox(height: 22),
          _judulBagian(
            'PANTAUAN LANGSUNG',
            'Kehadiran tim',
            aksi: TextButton(
              onPressed: () =>
                  _buka('admin_absensi', 'Rekap Absensi', Icons.history),
              child: const Text('Lihat semua', style: TextStyle(fontSize: 11)),
            ),
          ),
          const SizedBox(height: 12),
          _kehadiran(_daftar(d['kehadiran'])),
          const SizedBox(height: 22),
          _judulBagian(
            'BUTUH KEPUTUSAN',
            'Persetujuan terbaru',
            aksi: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: kOrangeSoft,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '$jumlah menunggu',
                style: const TextStyle(fontSize: 10, color: kOrange),
              ),
            ),
          ),
          const SizedBox(height: 12),
          _persetujuan(_daftar(d['pengajuan'])),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: FutureBuilder<Map<String, dynamic>>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError || snapshot.data == null) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Gagal memuat dashboard: ${snapshot.error}'),
                TextButton(
                  onPressed: _segarkan,
                  child: const Text('Coba lagi'),
                ),
                TextButton(onPressed: _keluar, child: const Text('Keluar')),
              ],
            ),
          );
        }
        return _isi(snapshot.data!);
      },
    ),
  );
}

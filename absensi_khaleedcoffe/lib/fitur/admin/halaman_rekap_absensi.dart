import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/api.dart';
import '../../core/app_colors.dart';

const _ungu = Color(0xFF6A56B5);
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
const _hariSingkat = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
const _lebarKiri = 112.0;
const _lebarHari = 44.0;
const _tinggiBaris = 64.0;
const _tinggiHeader = 44.0;

class HalamanRekapAbsensi extends StatefulWidget {
  const HalamanRekapAbsensi({super.key, this.onKembali});

  final VoidCallback? onKembali;

  @override
  State<HalamanRekapAbsensi> createState() => _HalamanRekapAbsensiState();
}

class _HalamanRekapAbsensiState extends State<HalamanRekapAbsensi> {
  late DateTime _bulanIni = DateTime(DateTime.now().year, DateTime.now().month);
  late final List<DateTime> _pilihanBulan = [
    for (var i = 0; i < 12; i++)
      DateTime(DateTime.now().year, DateTime.now().month - i),
  ];
  List<Map<String, dynamic>> _pegawai = [];
  List<Map<String, dynamic>> _cabang = [];
  int? _cabangId;
  int _jumlahHari = 30;
  bool _memuat = true;
  String? _galat;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  List<Map<String, dynamic>> _daftar(Object? nilai) =>
      nilai is List ? nilai.whereType<Map<String, dynamic>>().toList() : [];

  String get _kunciBulan =>
      '${_bulanIni.year}-${_bulanIni.month.toString().padLeft(2, '0')}';

  String _namaBulan(DateTime d) => '${_bulan[d.month - 1]} ${d.year}';

  Future<void> _muat() async {
    setState(() {
      _memuat = true;
      _galat = null;
    });
    try {
      final r = await Api.instance.request(
        'admin_rekap',
        data: {'bulan': _kunciBulan, 'cabang_id': ?_cabangId},
      );
      final data = r['data'] as Map<String, dynamic>;
      if (!mounted) return;
      setState(() {
        _pegawai = _daftar(data['pegawai']);
        _cabang = _daftar(data['cabang']);
        _jumlahHari = (data['jumlah_hari'] as num).toInt();
        _memuat = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _galat = e.message;
        _memuat = false;
      });
    }
  }

  Future<void> _ekspor() async {
    const label = {
      'hadir': 'Hadir',
      'terlambat': 'Terlambat',
      'izin': 'Izin',
      'alfa': 'Tanpa kabar',
      'libur': 'Libur',
      '': '',
    };
    String sel(Object? v) => '"${'$v'.replaceAll('"', '""')}"';
    final baris = <String>[
      [
        'Nama',
        'Posisi',
        'Cabang',
        for (var d = 1; d <= _jumlahHari; d++) '$d',
      ].map(sel).join(','),
      for (final p in _pegawai)
        [
          p['nama'],
          p['posisi'] ?? '',
          p['cabang'] ?? '',
          for (final h in (p['hari'] as List)) label[h] ?? h,
        ].map(sel).join(','),
    ];
    await Clipboard.setData(ClipboardData(text: baris.join('\n')));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Rekap ${_namaBulan(_bulanIni)} disalin sebagai CSV. Tempel di Excel atau Sheets.',
        ),
      ),
    );
  }

  Widget _dropdown<T>({
    required String judul,
    required T? nilai,
    required List<DropdownMenuItem<T?>> item,
    required ValueChanged<T?> ubah,
  }) => Expanded(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          judul,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 9,
            letterSpacing: 1.2,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<T?>(
              isExpanded: true,
              value: nilai,
              style: const TextStyle(fontSize: 12, color: kNavy),
              items: item,
              onChanged: ubah,
            ),
          ),
        ),
      ],
    ),
  );

  Widget _legenda(String teks, String kode) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      _ikon(kode, 18),
      const SizedBox(width: 4),
      Text(teks, style: const TextStyle(fontSize: 9, color: kMuted)),
    ],
  );

  Widget _ikon(String kode, double ukuran) {
    if (kode.isEmpty) return SizedBox(width: ukuran, height: ukuran);
    final (Color warna, IconData ikon) = switch (kode) {
      'hadir' => (kGreen, Icons.check),
      'terlambat' => (kOrange, Icons.schedule),
      'izin' => (_ungu, Icons.description_outlined),
      'alfa' => (kRed, Icons.warning_amber_rounded),
      _ => (kMuted, Icons.remove),
    };
    final pudar = kode == 'libur';
    return Container(
      width: ukuran,
      height: ukuran,
      decoration: BoxDecoration(
        color: pudar ? kGreySoft : warna,
        borderRadius: BorderRadius.circular(ukuran / 4),
        border: pudar ? Border.all(color: kBorder) : null,
      ),
      child: Icon(
        ikon,
        size: ukuran * 0.62,
        color: pudar ? kMuted : Colors.white,
      ),
    );
  }

  Widget _tabel() {
    final tahun = _bulanIni.year;
    final bln = _bulanIni.month;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: _lebarKiri,
          child: Column(
            children: [
              Container(
                height: _tinggiHeader,
                alignment: Alignment.centerLeft,
                padding: const EdgeInsets.only(left: 10),
                color: const Color(0xFF2A5C8A),
                child: const Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Karyawan',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      'Nama & Cabang',
                      style: TextStyle(color: Colors.white70, fontSize: 8),
                    ),
                  ],
                ),
              ),
              for (final p in _pegawai)
                Container(
                  height: _tinggiBaris,
                  alignment: Alignment.centerLeft,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: const BoxDecoration(
                    border: Border(bottom: BorderSide(color: kBorder)),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${p['nama']}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: kNavy,
                        ),
                      ),
                      if (p['posisi'] != null)
                        Text(
                          '${p['posisi']}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 8, color: kMuted),
                        ),
                      if (p['cabang'] != null) ...[
                        const SizedBox(height: 3),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            color: kPurpleSoft,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            '${p['cabang']}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 8, color: _ungu),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Column(
              children: [
                Row(
                  children: [
                    for (var d = 1; d <= _jumlahHari; d++)
                      Container(
                        width: _lebarHari,
                        height: _tinggiHeader,
                        color: const Color(0xFF2A5C8A),
                        alignment: Alignment.center,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              '$d',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              _hariSingkat[DateTime(tahun, bln, d).weekday - 1],
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 8,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
                for (final p in _pegawai)
                  Row(
                    children: [
                      for (final h in (p['hari'] as List))
                        Container(
                          width: _lebarHari,
                          height: _tinggiBaris,
                          alignment: Alignment.center,
                          decoration: const BoxDecoration(
                            border: Border(
                              bottom: BorderSide(color: kBorder),
                              left: BorderSide(color: kGreySoft),
                            ),
                          ),
                          child: _ikon('$h', 24),
                        ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final nilaiCabang = _cabang.any((c) => int.parse('${c['id']}') == _cabangId)
        ? _cabangId
        : (_cabang.length == 1 ? int.parse('${_cabang.first['id']}') : null);
    return Scaffold(
      backgroundColor: kBackground,
      body: SafeArea(
        child: Column(
          children: [
            Container(
              color: Colors.white,
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  if (Navigator.canPop(context)) ...[
                    InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap:
                          widget.onKembali ?? () => Navigator.maybePop(context),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: kBorder),
                        ),
                        child: const Icon(Icons.chevron_left, color: kNavy),
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Rekap Absensi',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: kNavy,
                          ),
                        ),
                        Text(
                          'Analisa kehadiran tim',
                          style: TextStyle(fontSize: 10, color: kMuted),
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
                    child: const Icon(Icons.history, color: _ungu),
                  ),
                ],
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _muat,
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: const EdgeInsets.only(bottom: 4),
                                decoration: const BoxDecoration(
                                  border: Border(
                                    bottom: BorderSide(color: kBlue, width: 2),
                                  ),
                                ),
                                child: Text(
                                  _namaBulan(_bulanIni).toUpperCase(),
                                  style: const TextStyle(
                                    fontSize: 10,
                                    letterSpacing: 1.2,
                                    fontWeight: FontWeight.w700,
                                    color: kBlue,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              const Text(
                                'Rekap Absensi',
                                style: TextStyle(fontSize: 26, color: kNavy),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'Pantau status harian seluruh pegawai dalam satu tabel.',
                                style: TextStyle(fontSize: 11, color: kMuted),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        FilledButton(
                          onPressed: _pegawai.isEmpty ? null : _ekspor,
                          style: FilledButton.styleFrom(
                            backgroundColor: _ungu,
                            visualDensity: VisualDensity.compact,
                          ),
                          child: const Text(
                            'Ekspor',
                            style: TextStyle(fontSize: 11),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: kBorder),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                colors: [Color(0xFF4B3A8C), Color(0xFF6A56B5)],
                              ),
                            ),
                            child: Row(
                              children: [
                                _dropdown<DateTime>(
                                  judul: 'BULAN',
                                  nilai: _pilihanBulan.firstWhere(
                                    (b) =>
                                        b.year == _bulanIni.year &&
                                        b.month == _bulanIni.month,
                                  ),
                                  item: [
                                    for (final b in _pilihanBulan)
                                      DropdownMenuItem<DateTime?>(
                                        value: b,
                                        child: Text(_namaBulan(b)),
                                      ),
                                  ],
                                  ubah: (v) {
                                    if (v == null) return;
                                    _bulanIni = v;
                                    _muat();
                                  },
                                ),
                                const SizedBox(width: 12),
                                _dropdown<int>(
                                  judul: 'CABANG',
                                  nilai: nilaiCabang,
                                  item: [
                                    if (_cabang.length != 1)
                                      const DropdownMenuItem<int?>(
                                        value: null,
                                        child: Text('Semua cabang'),
                                      ),
                                    for (final c in _cabang)
                                      DropdownMenuItem<int?>(
                                        value: int.parse('${c['id']}'),
                                        child: Text(
                                          '${c['nama']}',
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                  ],
                                  ubah: (v) {
                                    _cabangId = v;
                                    _muat();
                                  },
                                ),
                              ],
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.only(
                                              bottom: 3,
                                            ),
                                            decoration: const BoxDecoration(
                                              border: Border(
                                                bottom: BorderSide(
                                                  color: kBlue,
                                                  width: 2,
                                                ),
                                              ),
                                            ),
                                            child: const Text(
                                              'KEHADIRAN BULANAN',
                                              style: TextStyle(
                                                fontSize: 9,
                                                letterSpacing: 1.2,
                                                fontWeight: FontWeight.w700,
                                                color: kBlue,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(height: 8),
                                          Text(
                                            _namaBulan(_bulanIni),
                                            style: const TextStyle(
                                              fontSize: 20,
                                              color: kNavy,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Text(
                                      '${_pegawai.length} pegawai',
                                      style: const TextStyle(
                                        fontSize: 10,
                                        color: kMuted,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Wrap(
                                  spacing: 12,
                                  runSpacing: 6,
                                  children: [
                                    _legenda('Hadir', 'hadir'),
                                    _legenda('Terlambat', 'terlambat'),
                                    _legenda('Izin', 'izin'),
                                    _legenda('Tanpa kabar', 'alfa'),
                                    _legenda('Libur', 'libur'),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          if (_memuat)
                            const Padding(
                              padding: EdgeInsets.all(32),
                              child: Center(child: CircularProgressIndicator()),
                            )
                          else if (_galat != null)
                            Padding(
                              padding: const EdgeInsets.all(14),
                              child: Text(
                                _galat!,
                                style: const TextStyle(color: kRed),
                              ),
                            )
                          else if (_pegawai.isEmpty)
                            const Padding(
                              padding: EdgeInsets.all(24),
                              child: Center(child: Text('Belum ada pegawai.')),
                            )
                          else ...[
                            _tabel(),
                            const Padding(
                              padding: EdgeInsets.all(10),
                              child: Center(
                                child: Text(
                                  'Geser tabel ke samping untuk melihat seluruh tanggal.',
                                  style: TextStyle(fontSize: 9, color: kMuted),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

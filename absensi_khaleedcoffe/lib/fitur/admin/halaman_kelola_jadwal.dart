import 'package:flutter/material.dart';

import '../../core/api.dart';
import '../../core/app_colors.dart';

const _kapasitas = 5;
const _hari = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];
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
const _ungu = Color(0xFF6A56B5);
const _warnaShift = [kBlue, _ungu, kNavy];

class HalamanKelolaJadwal extends StatefulWidget {
  const HalamanKelolaJadwal({super.key});

  @override
  State<HalamanKelolaJadwal> createState() => _HalamanKelolaJadwalState();
}

class _HalamanKelolaJadwalState extends State<HalamanKelolaJadwal> {
  DateTime _tanggal = DateTime.now();
  List<Map<String, dynamic>> _giliran = [];
  List<Map<String, dynamic>> _pegawai = [];
  List<Map<String, dynamic>> _cabang = [];
  int? _cabangId;
  bool _memuat = true;
  String? _galat;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  String get _iso =>
      '${_tanggal.year}-${_tanggal.month.toString().padLeft(2, '0')}-${_tanggal.day.toString().padLeft(2, '0')}';

  String get _ddmmyyyy =>
      '${_tanggal.day.toString().padLeft(2, '0')}/${_tanggal.month.toString().padLeft(2, '0')}/${_tanggal.year}';

  String get _panjang =>
      '${_hari[_tanggal.weekday - 1]}, ${_tanggal.day} ${_bulan[_tanggal.month - 1]} ${_tanggal.year}';

  List<Map<String, dynamic>> _daftar(Object? nilai) =>
      nilai is List ? nilai.whereType<Map<String, dynamic>>().toList() : [];

  String _jam(Object? nilai) {
    final teks = '$nilai';
    return (teks.length >= 5 ? teks.substring(0, 5) : teks).replaceAll(
      ':',
      '.',
    );
  }

  Future<void> _muat() async {
    setState(() {
      _memuat = true;
      _galat = null;
    });
    try {
      final r = await Api.instance.request(
        'admin_jadwal_hari',
        data: {'tanggal': _iso, 'cabang_id': ?_cabangId},
      );
      final data = r['data'] as Map<String, dynamic>;
      if (!mounted) return;
      setState(() {
        _giliran = _daftar(data['giliran']);
        _pegawai = _daftar(data['pegawai']);
        _cabang = _daftar(data['cabang']);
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

  Future<void> _pilihTanggal() async {
    final dipilih = await showDatePicker(
      context: context,
      initialDate: _tanggal,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (dipilih == null) return;
    _tanggal = dipilih;
    _muat();
  }

  void _pesan(String teks) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(teks)));

  Future<void> _atur(Map<String, dynamic> g, int indeks) async {
    int idG(Map<String, dynamic> x) => int.parse('${x['id']}');
    final awal = {
      for (final s in _giliran)
        idG(s): {for (final a in _daftar(s['anggota'])) a['id'] as int},
    };
    final pilihan = {
      for (final e in awal.entries) e.key: {...e.value},
    };
    var aktif = idG(g);
    final simpan = await showDialog<bool>(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setDialog) {
          final terpilih = pilihan[aktif]!;
          return Dialog(
            backgroundColor: Colors.white,
            insetPadding: const EdgeInsets.all(20),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(28),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440, maxHeight: 640),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 20, 16, 0),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'EDITOR JADWAL',
                                style: TextStyle(
                                  fontSize: 10,
                                  letterSpacing: 1.2,
                                  fontWeight: FontWeight.w700,
                                  color: kBlue,
                                ),
                              ),
                              const SizedBox(height: 6),
                              const Text(
                                'Atur Jadwal Manual',
                                style: TextStyle(fontSize: 24, color: kNavy),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'Pilih shift dan pegawai yang bertugas.',
                                style: TextStyle(fontSize: 11, color: kMuted),
                              ),
                            ],
                          ),
                        ),
                        InkWell(
                          borderRadius: BorderRadius.circular(20),
                          onTap: () => Navigator.pop(context, false),
                          child: Container(
                            width: 36,
                            height: 36,
                            decoration: const BoxDecoration(
                              color: kPurpleSoft,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.close,
                              size: 16,
                              color: _ungu,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Pilih shift',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: kNavy,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          decoration: BoxDecoration(
                            color: kPurpleSoft,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: kBorder),
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<int>(
                              isExpanded: true,
                              value: aktif,
                              style: const TextStyle(
                                fontSize: 12,
                                color: kNavy,
                              ),
                              items: [
                                for (var i = 0; i < _giliran.length; i++)
                                  DropdownMenuItem(
                                    value: idG(_giliran[i]),
                                    child: Text(
                                      'Shift ${i + 1} · ${_jam(_giliran[i]['jam_mulai'])}-${_jam(_giliran[i]['jam_selesai'])}',
                                    ),
                                  ),
                              ],
                              onChanged: (v) => setDialog(() => aktif = v!),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            const Expanded(
                              child: Text(
                                'Pilih nama pegawai',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: kNavy,
                                ),
                              ),
                            ),
                            Text(
                              '${terpilih.length} dipilih',
                              style: const TextStyle(
                                fontSize: 10,
                                color: _ungu,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: _pegawai.isEmpty
                        ? const Center(child: Text('Belum ada pegawai aktif.'))
                        : ListView(
                            padding: const EdgeInsets.fromLTRB(20, 10, 20, 10),
                            children: [
                              for (final p in _pegawai)
                                _barisPegawai(
                                  p,
                                  terpilih.contains(p['id'] as int),
                                  (v) => setDialog(() {
                                    final id = p['id'] as int;
                                    if (v) {
                                      for (final s in pilihan.values) {
                                        s.remove(id);
                                      }
                                      terpilih.add(id);
                                    } else {
                                      terpilih.remove(id);
                                    }
                                  }),
                                ),
                            ],
                          ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                    child: Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.pop(context, false),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size.fromHeight(48),
                              foregroundColor: kNavy,
                              side: const BorderSide(color: kBorder),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: const Text('Batal'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 2,
                          child: FilledButton.icon(
                            onPressed: () => Navigator.pop(context, true),
                            style: FilledButton.styleFrom(
                              minimumSize: const Size.fromHeight(48),
                              backgroundColor: _ungu,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            icon: const Icon(Icons.check, size: 18),
                            label: const Text('Simpan Jadwal'),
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
    if (simpan != true) return;
    try {
      for (final e in pilihan.entries) {
        if (e.value.length == awal[e.key]!.length &&
            e.value.containsAll(awal[e.key]!)) {
          continue;
        }
        await Api.instance.request(
          'admin_jadwal_atur',
          data: {
            'tanggal': _iso,
            'cabang_id': ?_cabangId,
            'giliran_id': e.key,
            'pegawai_ids': e.value.toList(),
          },
        );
      }
      if (!mounted) return;
      _pesan('Jadwal disimpan.');
      _muat();
    } on ApiException catch (e) {
      if (mounted) _pesan(e.message);
    }
  }

  Widget _barisPegawai(
    Map<String, dynamic> p,
    bool dipilih,
    ValueChanged<bool> ubah,
  ) {
    final nama = '${p['nama']}';
    final info = [
      if (p['posisi'] != null) '${p['posisi']}',
      if (p['nomor_pegawai'] != null) '${p['nomor_pegawai']}',
    ].join(' · ');
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => ubah(!dipilih),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: dipilih ? kPurpleSoft : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: dipilih ? _ungu : kBorder),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: kLightBlue,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  nama.isEmpty ? '?' : nama[0].toUpperCase(),
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: kBlue,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      nama,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        color: kNavy,
                      ),
                    ),
                    if (info.isNotEmpty)
                      Text(
                        info,
                        style: const TextStyle(fontSize: 10, color: kMuted),
                      ),
                  ],
                ),
              ),
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: dipilih ? _ungu : Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: dipilih ? _ungu : kBorder),
                ),
                child: dipilih
                    ? const Icon(Icons.check, size: 16, color: Colors.white)
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _pilihCabang() {
    final nilai = _cabang.any((c) => c['id'] == _cabangId)
        ? _cabangId
        : (_cabang.length == 1 ? int.parse('${_cabang.first['id']}') : null);
    return Container(
      width: 150,
      padding: const EdgeInsets.fromLTRB(10, 8, 6, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: kBorder),
      ),
      child: Row(
        children: [
          const Icon(Icons.location_on_outlined, color: _ungu, size: 20),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Pilih cabang',
                  style: TextStyle(fontSize: 9, color: kMuted),
                ),
                DropdownButtonHideUnderline(
                  child: DropdownButton<int?>(
                    isDense: true,
                    isExpanded: true,
                    value: nilai,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: kNavy,
                    ),
                    items: [
                      if (_cabang.length > 1)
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
                    onChanged: (v) {
                      _cabangId = v;
                      _muat();
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _kartuTanggal() => InkWell(
    borderRadius: BorderRadius.circular(18),
    onTap: _pilihTanggal,
    child: Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: kPurpleSoft,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: kBorder),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: _ungu,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.calendar_today, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Tanggal jadwal',
                  style: TextStyle(fontSize: 10, color: kMuted),
                ),
                Text(
                  _ddmmyyyy,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: kNavy,
                  ),
                ),
              ],
            ),
          ),
          Container(width: 1, height: 32, color: kBorder),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Jadwal untuk',
                style: TextStyle(fontSize: 10, color: kMuted),
              ),
              Text(
                _panjang,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: kNavy,
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );

  Widget _kartuShift(Map<String, dynamic> g, int i) {
    final warna = _warnaShift[i % _warnaShift.length];
    final anggota = _daftar(g['anggota']);
    final jumlah = anggota.length;
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: kBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(width: 4, color: warna),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: warna.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(Icons.schedule, color: warna),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Shift ${i + 1}',
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: kMuted,
                                ),
                              ),
                              Text(
                                '${_jam(g['jam_mulai'])}–${_jam(g['jam_selesai'])}',
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: kNavy,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: kOrangeSoft,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '$jumlah/$_kapasitas orang',
                            style: const TextStyle(
                              fontSize: 10,
                              color: kOrange,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: (jumlah / _kapasitas).clamp(0, 1).toDouble(),
                        minHeight: 5,
                        backgroundColor: kGreySoft,
                        color: kGreen,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        for (final a in anggota.take(3))
                          Container(
                            width: 26,
                            height: 26,
                            margin: const EdgeInsets.only(right: 4),
                            alignment: Alignment.center,
                            decoration: const BoxDecoration(
                              color: kLightBlue,
                              shape: BoxShape.circle,
                            ),
                            child: Text(
                              '${a['nama']}'.isEmpty
                                  ? '?'
                                  : '${a['nama']}'[0].toUpperCase(),
                              style: const TextStyle(
                                fontSize: 10,
                                color: kBlue,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            anggota.isEmpty
                                ? 'Belum ada anggota'
                                : anggota.map((a) => a['nama']).join(', '),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 11, color: kMuted),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => _atur(g, i),
                      child: Container(
                        height: 40,
                        decoration: BoxDecoration(
                          color: kBackground,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: kBorder),
                        ),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.swap_horiz, size: 16, color: kNavy),
                            SizedBox(width: 6),
                            Text(
                              'Atur Anggota Shift',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: kNavy,
                              ),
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
        ),
      ),
    );
  }

  Widget _publikasi() => InkWell(
    borderRadius: BorderRadius.circular(18),
    onTap: () =>
        _pesan('Jadwal $_panjang tersimpan dan terlihat oleh pegawai.'),
    child: Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: const LinearGradient(
          colors: [Color(0xFF4B3A8C), Color(0xFF6A56B5)],
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.white24,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.calendar_today, color: Colors.white),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Publikasikan Jadwal',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
                Text(
                  'Kirim jadwal kepada seluruh pegawai',
                  style: TextStyle(color: Colors.white70, fontSize: 10),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: Colors.white),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: kBackground,
    body: SafeArea(
      child: Column(
        children: [
          Container(
            color: Colors.white,
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => Navigator.maybePop(context),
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
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Kelola Jadwal',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: kNavy,
                        ),
                      ),
                      Text(
                        'Atur pembagian shift pegawai',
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
                  child: const Icon(Icons.calendar_today, color: _ungu),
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
                              child: const Text(
                                'JADWAL OPERASIONAL',
                                style: TextStyle(
                                  fontSize: 10,
                                  letterSpacing: 1.2,
                                  fontWeight: FontWeight.w700,
                                  color: kBlue,
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            const Text(
                              'Jadwal Shift',
                              style: TextStyle(fontSize: 28, color: kNavy),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Lihat pembagian shift dan anggota yang bertugas.',
                              style: TextStyle(fontSize: 11, color: kMuted),
                            ),
                          ],
                        ),
                      ),
                      if (_cabang.isNotEmpty) ...[
                        const SizedBox(width: 10),
                        _pilihCabang(),
                      ],
                    ],
                  ),
                  const SizedBox(height: 14),
                  _kartuTanggal(),
                  const SizedBox(height: 14),
                  if (_memuat)
                    const Padding(
                      padding: EdgeInsets.all(32),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (_galat != null)
                    Text(_galat!, style: const TextStyle(color: kRed))
                  else if (_giliran.isEmpty)
                    const Text(
                      'Belum ada shift. Isi tabel giliran_kerja terlebih dahulu.',
                    )
                  else ...[
                    for (var i = 0; i < _giliran.length; i++)
                      _kartuShift(_giliran[i], i),
                    _publikasi(),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

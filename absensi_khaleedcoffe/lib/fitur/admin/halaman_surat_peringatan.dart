import 'package:flutter/material.dart';

import '../../core/api.dart';
import '../../core/app_colors.dart';

const _ungu = Color(0xFF6A56B5);
const _bulan = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

class HalamanSuratPeringatan extends StatefulWidget {
  const HalamanSuratPeringatan({super.key});

  @override
  State<HalamanSuratPeringatan> createState() => _HalamanSuratPeringatanState();
}

class _HalamanSuratPeringatanState extends State<HalamanSuratPeringatan> {
  List<Map<String, dynamic>> _surat = [];
  List<Map<String, dynamic>> _pegawai = [];
  bool _memuat = true;
  String? _galat;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  List<Map<String, dynamic>> _daftar(Object? nilai) =>
      nilai is List ? nilai.whereType<Map<String, dynamic>>().toList() : [];

  bool _aktif(Map<String, dynamic> s) => '${s['aktif']}' == '1';

  Future<void> _muat() async {
    setState(() {
      _memuat = true;
      _galat = null;
    });
    try {
      final r = await Api.instance.request('admin_peringatan');
      if (!mounted) return;
      setState(() {
        _surat = _daftar(r['data']);
        _pegawai = _daftar(r['pegawai']);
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

  String _tanggal(Object? iso) {
    final d = DateTime.tryParse('$iso');
    if (d == null) return '-';
    return '${d.day} ${_bulan[d.month - 1]} ${d.year}';
  }

  Future<void> _buat() async {
    if (_pegawai.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Belum ada pegawai aktif.')));
      return;
    }
    final berhasil = await showDialog<bool>(
      context: context,
      builder: (_) => _DialogBuatSp(pegawai: _pegawai),
    );
    if (berhasil == true) _muat();
  }

  void _detail(Map<String, dynamic> s) {
    final aktif = _aktif(s);
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${s['nama']} · ${s['judul']}',
                      style: const TextStyle(
                        color: kNavy,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  _chip(aktif),
                ],
              ),
              const SizedBox(height: 14),
              _baris('Nomor surat', '${s['nomor_surat']}'),
              _baris('Diterbitkan', _tanggal(s['tanggal_terbit'])),
              _baris(
                'Berlaku hingga',
                s['tanggal_berakhir'] == null
                    ? 'Tidak ditentukan'
                    : _tanggal(s['tanggal_berakhir']),
              ),
              _baris(
                'Keterangan',
                (s['keterangan'] ?? '').toString().isEmpty
                    ? '-'
                    : '${s['keterangan']}',
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.pop(ctx),
                  style: FilledButton.styleFrom(
                    backgroundColor: _ungu,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text('Tutup'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _baris(String k, String v) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 110,
          child: Text(k, style: const TextStyle(color: kMuted, fontSize: 12)),
        ),
        Expanded(
          child: Text(
            v,
            style: const TextStyle(
              color: kNavy,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    ),
  );

  Widget _chip(bool aktif) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: aktif ? kRedSoft : kGreySoft,
      borderRadius: BorderRadius.circular(8),
    ),
    child: Text(
      aktif ? 'Aktif' : 'Selesai',
      style: TextStyle(
        color: aktif ? kRed : kMuted,
        fontSize: 10,
        fontWeight: FontWeight.w700,
      ),
    ),
  );

  Widget _statistik() {
    final aktif = _surat.where(_aktif).length;
    Widget sel(String angka, String label) => Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Column(
          children: [
            Text(
              angka,
              style: const TextStyle(
                color: kNavy,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(label, style: const TextStyle(color: kMuted, fontSize: 11)),
          ],
        ),
      ),
    );
    const garis = SizedBox(
      height: 40,
      child: VerticalDivider(width: 1, color: kBorder),
    );
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: kBorder),
      ),
      child: Row(
        children: [
          sel('$aktif', 'Aktif'),
          garis,
          sel('${_surat.length - aktif}', 'Selesai'),
          garis,
          sel('0', 'Sanding'),
        ],
      ),
    );
  }

  Widget _kartu(Map<String, dynamic> s) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => _detail(s),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: kBorder),
          ),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: kRedSoft,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.warning_amber_rounded,
                  color: kRed,
                  size: 28,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _chip(_aktif(s)),
                    const SizedBox(height: 4),
                    Text(
                      '${s['nama']} · ${s['judul']}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: kNavy,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      (s['keterangan'] ?? '-').toString(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: kMuted, fontSize: 11),
                    ),
                    Text(
                      'Diterbitkan ${_tanggal(s['tanggal_terbit'])}',
                      style: const TextStyle(color: kMuted, fontSize: 11),
                    ),
                  ],
                ),
              ),
              Container(
                width: 32,
                height: 32,
                decoration: const BoxDecoration(
                  color: kGreySoft,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.chevron_right, color: kMuted),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBackground,
      body: SafeArea(
        child: Column(
          children: [
            Container(
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
              child: Row(
                children: [
                  InkWell(
                    onTap: () => Navigator.maybePop(context),
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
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
                          'Surat Peringatan',
                          style: TextStyle(
                            color: kNavy,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          'Kelola dokumen kedisiplinan',
                          style: TextStyle(color: kMuted, fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: const Color(0xFFEDE9F8),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.warning_amber_rounded,
                      color: _ungu,
                    ),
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
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'KEDISIPLINAN TIM',
                                style: TextStyle(
                                  color: kBlue,
                                  fontSize: 10,
                                  letterSpacing: 1.4,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Surat Peringatan',
                                style: TextStyle(
                                  color: kNavy,
                                  fontSize: 26,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Terbitkan dan pantau dokumen peringatan.',
                                style: TextStyle(color: kMuted, fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        FilledButton(
                          onPressed: _memuat ? null : _buat,
                          style: FilledButton.styleFrom(
                            backgroundColor: _ungu,
                            visualDensity: VisualDensity.compact,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text(
                            '+ Buat SP',
                            style: TextStyle(fontSize: 11),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (_memuat)
                      const Padding(
                        padding: EdgeInsets.all(40),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (_galat != null)
                      Center(
                        child: Column(
                          children: [
                            Text(_galat!, textAlign: TextAlign.center),
                            TextButton(
                              onPressed: _muat,
                              child: const Text('Coba lagi'),
                            ),
                          ],
                        ),
                      )
                    else ...[
                      _statistik(),
                      const SizedBox(height: 16),
                      if (_surat.isEmpty)
                        const Padding(
                          padding: EdgeInsets.all(32),
                          child: Center(
                            child: Text(
                              'Belum ada surat peringatan.',
                              style: TextStyle(color: kMuted),
                            ),
                          ),
                        )
                      else
                        for (final s in _surat) _kartu(s),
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
}

class _DialogBuatSp extends StatefulWidget {
  const _DialogBuatSp({required this.pegawai});

  final List<Map<String, dynamic>> pegawai;

  @override
  State<_DialogBuatSp> createState() => _DialogBuatSpState();
}

class _DialogBuatSpState extends State<_DialogBuatSp> {
  static const _tingkat = ['SP-1', 'SP-2', 'SP-3'];
  int? _pegawaiId;
  String _judul = _tingkat.first;
  final _alasan = TextEditingController();
  DateTime? _berakhir;
  bool _menyimpan = false;
  String? _galat;

  @override
  void dispose() {
    _alasan.dispose();
    super.dispose();
  }

  Future<void> _pilihTanggal() async {
    final sekarang = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: _berakhir ?? sekarang.add(const Duration(days: 90)),
      firstDate: DateTime(sekarang.year, sekarang.month, sekarang.day),
      lastDate: DateTime(sekarang.year + 3),
    );
    if (d != null) setState(() => _berakhir = d);
  }

  Future<void> _simpan() async {
    if (_pegawaiId == null) {
      setState(() => _galat = 'Pilih pegawai.');
      return;
    }
    if (_alasan.text.trim().isEmpty) {
      setState(() => _galat = 'Isi keterangan pelanggaran.');
      return;
    }
    setState(() {
      _menyimpan = true;
      _galat = null;
    });
    try {
      final b = _berakhir;
      await Api.instance.request(
        'admin_peringatan_simpan',
        data: {
          'pegawai_id': _pegawaiId,
          'judul': _judul,
          'keterangan': _alasan.text.trim(),
          if (b != null)
            'tanggal_berakhir':
                '${b.year}-${b.month.toString().padLeft(2, '0')}-${b.day.toString().padLeft(2, '0')}',
        },
      );
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _galat = e.message;
          _menyimpan = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Buat Surat Peringatan',
              style: TextStyle(
                color: kNavy,
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<int>(
              initialValue: _pegawaiId,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Pegawai',
                border: OutlineInputBorder(),
              ),
              items: [
                for (final p in widget.pegawai)
                  DropdownMenuItem(
                    value: (p['id'] as num).toInt(),
                    child: Text(
                      '${p['nama']}',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: (v) => setState(() => _pegawaiId = v),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _judul,
              decoration: const InputDecoration(
                labelText: 'Tingkat',
                border: OutlineInputBorder(),
              ),
              items: [
                for (final t in _tingkat)
                  DropdownMenuItem(value: t, child: Text(t)),
              ],
              onChanged: (v) => setState(() => _judul = v ?? _judul),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _alasan,
              maxLength: 1000,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Keterangan (mis. Keterlambatan berulang)',
                border: OutlineInputBorder(),
              ),
            ),
            OutlinedButton.icon(
              onPressed: _pilihTanggal,
              icon: const Icon(Icons.event, size: 18),
              label: Text(
                _berakhir == null
                    ? 'Berlaku hingga (opsional)'
                    : 'Berlaku hingga ${_berakhir!.day}/${_berakhir!.month}/${_berakhir!.year}',
              ),
            ),
            if (_galat != null) ...[
              const SizedBox(height: 8),
              Text(_galat!, style: const TextStyle(color: kRed, fontSize: 12)),
            ],
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _menyimpan
                        ? null
                        : () => Navigator.pop(context, false),
                    child: const Text('Batal'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    onPressed: _menyimpan ? null : _simpan,
                    style: FilledButton.styleFrom(backgroundColor: _ungu),
                    child: _menyimpan
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Terbitkan'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

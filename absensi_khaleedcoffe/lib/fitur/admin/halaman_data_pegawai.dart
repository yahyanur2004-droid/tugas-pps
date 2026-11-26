import 'package:flutter/material.dart';

import '../../core/api.dart';
import '../../core/app_colors.dart';
import 'halaman_tambah_pegawai.dart';

const _ungu = Color(0xFF6A56B5);

class HalamanDataPegawai extends StatefulWidget {
  const HalamanDataPegawai({super.key, this.onKembali});

  final VoidCallback? onKembali;

  @override
  State<HalamanDataPegawai> createState() => _HalamanDataPegawaiState();
}

class _HalamanDataPegawaiState extends State<HalamanDataPegawai> {
  List<Map<String, dynamic>> _pegawai = [];
  List<Map<String, dynamic>> _cabang = [];
  int? _cabangId;
  String _cari = '';
  bool _memuat = true;
  String? _galat;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  List<Map<String, dynamic>> _daftar(Object? nilai) =>
      nilai is List ? nilai.whereType<Map<String, dynamic>>().toList() : [];

  Future<void> _muat() async {
    setState(() {
      _memuat = true;
      _galat = null;
    });
    try {
      final r = await Api.instance.request(
        'admin_pegawai_data',
        data: {'cabang_id': ?_cabangId},
      );
      final data = r['data'] as Map<String, dynamic>;
      if (!mounted) return;
      setState(() {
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

  void _pesan(String teks) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(teks)));

  int _hitung(String kata) => _pegawai
      .where((p) => '${p['posisi'] ?? ''}'.toLowerCase().contains(kata))
      .length;

  Future<void> _tambah() async {
    final ok = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            HalamanTambahPegawai(cabang: _cabang, cabangAwal: _cabangId),
      ),
    );
    if (ok != true || !mounted) return;
    _pesan('Pegawai ditambahkan.');
    _muat();
  }

  Future<void> _form([Map<String, dynamic>? p]) async {
    final nomor = TextEditingController(text: '${p?['nomor_pegawai'] ?? ''}');
    final nama = TextEditingController(text: '${p?['nama'] ?? ''}');
    final posisi = TextEditingController(text: '${p?['posisi'] ?? ''}');
    final telepon = TextEditingController(text: '${p?['nomor_telepon'] ?? ''}');
    int? cabang = p != null && p['cabang_id'] != null
        ? int.parse('${p['cabang_id']}')
        : _cabangId;
    final kunci = GlobalKey<FormState>();
    final simpan = await showDialog<bool>(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setDialog) => AlertDialog(
          title: Text(p == null ? 'Tambah Pegawai' : 'Ubah Pegawai'),
          content: SizedBox(
            width: 360,
            child: Form(
              key: kunci,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: nomor,
                      decoration: const InputDecoration(
                        labelText: 'Nomor pegawai',
                      ),
                      validator: (v) =>
                          (v ?? '').trim().isEmpty ? 'Wajib diisi' : null,
                    ),
                    TextFormField(
                      controller: nama,
                      decoration: const InputDecoration(labelText: 'Nama'),
                      validator: (v) =>
                          (v ?? '').trim().isEmpty ? 'Wajib diisi' : null,
                    ),
                    TextFormField(
                      controller: posisi,
                      decoration: const InputDecoration(
                        labelText: 'Posisi (Barista, Kasir, ...)',
                      ),
                    ),
                    TextFormField(
                      controller: telepon,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'Nomor telepon',
                      ),
                    ),
                    if (_cabang.length > 1)
                      DropdownButtonFormField<int?>(
                        initialValue: cabang,
                        decoration: const InputDecoration(labelText: 'Cabang'),
                        items: [
                          for (final c in _cabang)
                            DropdownMenuItem<int?>(
                              value: int.parse('${c['id']}'),
                              child: Text('${c['nama']}'),
                            ),
                        ],
                        onChanged: (v) => setDialog(() => cabang = v),
                      ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () {
                if (kunci.currentState!.validate()) {
                  Navigator.pop(context, true);
                }
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
    if (simpan != true) return;
    try {
      await Api.instance.request(
        'admin_pegawai_simpan',
        data: {
          'id': ?(p == null ? null : int.parse('${p['id']}')),
          'nomor_pegawai': nomor.text.trim(),
          'nama': nama.text.trim(),
          'posisi': posisi.text.trim(),
          'nomor_telepon': telepon.text.trim(),
          'cabang_id': ?cabang,
        },
      );
      if (!mounted) return;
      _pesan('Data pegawai disimpan.');
      _muat();
    } on ApiException catch (e) {
      if (mounted) _pesan(e.message);
    }
  }

  Future<void> _hapus(Map<String, dynamic> p) async {
    final ya = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus pegawai?'),
        content: Text(
          '${p['nama']} akan dinonaktifkan dan tidak bisa masuk lagi. Jadwal mendatangnya dihapus.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: kRed),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (ya != true) return;
    try {
      await Api.instance.request(
        'admin_pegawai_hapus',
        data: {'id': int.parse('${p['id']}')},
      );
      if (!mounted) return;
      _pesan('Pegawai dinonaktifkan.');
      _muat();
    } on ApiException catch (e) {
      if (mounted) _pesan(e.message);
    }
  }

  Widget _pilihCabang() {
    final nilai = _cabang.any((c) => int.parse('${c['id']}') == _cabangId)
        ? _cabangId
        : (_cabang.length == 1 ? int.parse('${_cabang.first['id']}') : null);
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 4, 6, 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: kBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.location_on_outlined, color: _ungu, size: 18),
          const SizedBox(width: 6),
          Flexible(
            child: DropdownButtonHideUnderline(
              child: DropdownButton<int?>(
                isDense: true,
                isExpanded: true,
                value: nilai,
                style: const TextStyle(
                  fontSize: 11,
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
          ),
        ],
      ),
    );
  }

  Widget _statistik(List<Map<String, dynamic>> semua) {
    final sel = [
      ('${semua.length}', 'Total', kNavy),
      ('${_hitung('barista')}', 'Barista', kGreen),
      ('${_hitung('kasir')}', 'Kasir', kBlue),
      (
        '${semua.length - _hitung('barista') - _hitung('kasir')}',
        'Lainnya',
        _ungu,
      ),
    ];
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: kBorder),
      ),
      child: Row(
        children: [
          for (var i = 0; i < sel.length; i++) ...[
            if (i > 0) Container(width: 1, height: 32, color: kBorder),
            Expanded(
              child: Column(
                children: [
                  Text(
                    sel[i].$1,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: sel[i].$3,
                    ),
                  ),
                  Text(
                    sel[i].$2,
                    style: const TextStyle(fontSize: 10, color: kMuted),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _tombolAksi(IconData ikon, Color warna, Color latar, VoidCallback a) =>
      InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: a,
        child: Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: latar,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(ikon, size: 16, color: warna),
        ),
      );

  Widget _kartu(Map<String, dynamic> p) {
    final nama = '${p['nama']}';
    final info = [
      '${p['nomor_pegawai']}',
      if (p['posisi'] != null) '${p['posisi']}',
    ].join(' · ');
    final cuti = p['cuti'] == true;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: kBorder),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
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
                fontSize: 16,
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
                const SizedBox(height: 2),
                Text(
                  info,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 10, color: kMuted),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                p['shift'] == null ? 'Tanpa shift' : 'Shift ${p['shift']}',
                style: const TextStyle(fontSize: 10, color: kMuted),
              ),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: cuti ? kPurpleSoft : kGreenSoft,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  cuti ? 'Cuti' : 'Aktif',
                  style: TextStyle(
                    fontSize: 9,
                    color: cuti ? _ungu : kGreen,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(width: 8),
          _tombolAksi(Icons.edit_outlined, kNavy, kGreySoft, () => _form(p)),
          const SizedBox(width: 6),
          _tombolAksi(Icons.delete_outline, kRed, kRedSoft, () => _hapus(p)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final kata = _cari.trim().toLowerCase();
    final tampil = _pegawai
        .where(
          (p) =>
              kata.isEmpty ||
              '${p['nama']} ${p['nomor_pegawai']} ${p['posisi'] ?? ''}'
                  .toLowerCase()
                  .contains(kata),
        )
        .toList();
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
                          'Data Pegawai',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: kNavy,
                          ),
                        ),
                        Text(
                          'Kelola anggota dan status tim',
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
                    child: const Icon(Icons.person_outline, color: _ungu),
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
                                  'TIM CABANG',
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
                                'Data Pegawai',
                                style: TextStyle(fontSize: 26, color: kNavy),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'Kelola informasi dan penempatan seluruh pegawai.',
                                style: TextStyle(fontSize: 11, color: kMuted),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            FilledButton(
                              onPressed: _tambah,
                              style: FilledButton.styleFrom(
                                backgroundColor: _ungu,
                                visualDensity: VisualDensity.compact,
                              ),
                              child: const Text(
                                '+ Tambah',
                                style: TextStyle(fontSize: 11),
                              ),
                            ),
                            if (_cabang.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              SizedBox(width: 150, child: _pilihCabang()),
                            ],
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: kBorder),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.person_outline, color: kMuted),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextField(
                              onChanged: (v) => setState(() => _cari = v),
                              style: const TextStyle(fontSize: 12),
                              decoration: const InputDecoration(
                                hintText: 'Cari nama, ID, atau posisi...',
                                hintStyle: TextStyle(
                                  fontSize: 12,
                                  color: kMuted,
                                ),
                                border: InputBorder.none,
                              ),
                            ),
                          ),
                          Text(
                            '${tampil.length} pegawai',
                            style: const TextStyle(fontSize: 10, color: kMuted),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    _statistik(_pegawai),
                    const SizedBox(height: 14),
                    if (_memuat)
                      const Padding(
                        padding: EdgeInsets.all(32),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (_galat != null)
                      Text(_galat!, style: const TextStyle(color: kRed))
                    else if (tampil.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(16),
                        child: Center(child: Text('Belum ada pegawai.')),
                      )
                    else
                      for (final p in tampil) _kartu(p),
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

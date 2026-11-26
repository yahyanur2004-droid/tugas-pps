import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../core/api.dart';
import '../../core/app_colors.dart';
import 'halaman_rekam_wajah.dart';

const _ungu = Color(0xFF6A56B5);
const _posisi = ['Barista', 'Kasir', 'Kitchen', 'Waiter', 'Supervisor'];

class HalamanTambahPegawai extends StatefulWidget {
  const HalamanTambahPegawai({
    super.key,
    required this.cabang,
    this.cabangAwal,
  });

  final List<Map<String, dynamic>> cabang;
  final int? cabangAwal;

  @override
  State<HalamanTambahPegawai> createState() => _HalamanTambahPegawaiState();
}

class _HalamanTambahPegawaiState extends State<HalamanTambahPegawai> {
  final _kunci = GlobalKey<FormState>();
  final _nama = TextEditingController();
  final _telepon = TextEditingController();
  final _email = TextEditingController();
  final _sandi = TextEditingController();
  String? _pilihPosisi;
  int? _cabangId;
  bool _lihatSandi = false;
  bool _menyimpan = false;
  Uint8List? _foto;

  Future<void> _scanWajah() async {
    final hasil = await Navigator.of(context).push<Uint8List>(
      MaterialPageRoute(builder: (_) => const HalamanRekamWajah()),
    );
    if (hasil != null && mounted) setState(() => _foto = hasil);
  }

  @override
  void initState() {
    super.initState();
    final ada = widget.cabang.any(
      (c) => int.parse('${c['id']}') == widget.cabangAwal,
    );
    _cabangId = ada
        ? widget.cabangAwal
        : (widget.cabang.length == 1
              ? int.parse('${widget.cabang.first['id']}')
              : null);
  }

  @override
  void dispose() {
    _nama.dispose();
    _telepon.dispose();
    _email.dispose();
    _sandi.dispose();
    super.dispose();
  }

  InputDecoration _hias(String hint, IconData ikon) => InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(color: kMuted, fontSize: 12),
    prefixIcon: Icon(ikon, color: kMuted, size: 20),
    filled: true,
    fillColor: kBackground,
    contentPadding: const EdgeInsets.symmetric(vertical: 14),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: kBorder),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: kBorder),
    ),
  );

  Widget _label(String teks) => Padding(
    padding: const EdgeInsets.only(top: 14, bottom: 6),
    child: Text(
      teks,
      style: const TextStyle(
        color: kNavy,
        fontSize: 12,
        fontWeight: FontWeight.w700,
      ),
    ),
  );

  Widget _seksi(String no, String judul, String sub, List<Widget> isi) =>
      Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: kBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: const Color(0xFFEDE9F8),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    no,
                    style: const TextStyle(
                      color: _ungu,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      judul,
                      style: const TextStyle(
                        color: kNavy,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      sub,
                      style: const TextStyle(color: kMuted, fontSize: 11),
                    ),
                  ],
                ),
              ],
            ),
            ...isi,
          ],
        ),
      );

  Future<void> _simpan() async {
    if (!_kunci.currentState!.validate()) return;
    setState(() => _menyimpan = true);
    try {
      await Api.instance.request(
        'admin_pegawai_simpan',
        data: {
          'nama': _nama.text.trim(),
          'posisi': ?_pilihPosisi,
          'nomor_telepon': _telepon.text.trim(),
          'cabang_id': ?_cabangId,
          'email': _email.text.trim(),
          'password': _sandi.text,
          if (_foto != null) 'foto_wajah': base64Encode(_foto!),
        },
      );
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _menyimpan = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  String? _wajib(String? v) => (v ?? '').trim().isEmpty ? 'Wajib diisi' : null;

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
                          'Tambah Pegawai',
                          style: TextStyle(
                            color: kNavy,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          'Daftarkan akun pegawai baru',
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
                    child: const Icon(Icons.person_outline, color: _ungu),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Form(
                key: _kunci,
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    const Text(
                      'REGISTRASI AKUN',
                      style: TextStyle(
                        color: kBlue,
                        fontSize: 10,
                        letterSpacing: 1.4,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            color: _ungu,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: const Icon(
                            Icons.person_outline,
                            color: Colors.white,
                            size: 28,
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Data Pegawai Baru',
                                style: TextStyle(
                                  color: kNavy,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              Text(
                                'Lengkapi data dan rekam wajah pegawai.',
                                style: TextStyle(color: kMuted, fontSize: 11),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _seksi('01', 'Informasi pribadi', 'Data diri pegawai', [
                      _label('Nama lengkap'),
                      TextFormField(
                        controller: _nama,
                        textCapitalization: TextCapitalization.words,
                        maxLength: 100,
                        decoration: _hias(
                          'Masukkan nama lengkap',
                          Icons.person_outline,
                        ).copyWith(counterText: ''),
                        validator: _wajib,
                      ),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _label('Posisi'),
                                DropdownButtonFormField<String>(
                                  initialValue: _pilihPosisi,
                                  isExpanded: true,
                                  decoration: _hias(
                                    'Pilih posisi',
                                    Icons.person_outline,
                                  ),
                                  items: [
                                    for (final p in _posisi)
                                      DropdownMenuItem(
                                        value: p,
                                        child: Text(
                                          p,
                                          style: const TextStyle(fontSize: 12),
                                        ),
                                      ),
                                  ],
                                  onChanged: (v) =>
                                      setState(() => _pilihPosisi = v),
                                  validator: (v) =>
                                      v == null ? 'Pilih posisi' : null,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _label('Nomor telepon'),
                                TextFormField(
                                  controller: _telepon,
                                  keyboardType: TextInputType.phone,
                                  maxLength: 30,
                                  decoration: _hias(
                                    '08xx xxxx',
                                    Icons.phone_outlined,
                                  ).copyWith(counterText: ''),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      _label('Cabang'),
                      DropdownButtonFormField<int>(
                        initialValue: _cabangId,
                        isExpanded: true,
                        decoration: _hias(
                          'Pilih cabang',
                          Icons.location_on_outlined,
                        ),
                        items: [
                          for (final c in widget.cabang)
                            DropdownMenuItem(
                              value: int.parse('${c['id']}'),
                              child: Text(
                                '${c['nama']}',
                                style: const TextStyle(fontSize: 12),
                              ),
                            ),
                        ],
                        onChanged: (v) => setState(() => _cabangId = v),
                        validator: (v) => v == null ? 'Pilih cabang' : null,
                      ),
                    ]),
                    _seksi(
                      '02',
                      'Akun untuk login',
                      'Email dan password pegawai',
                      [
                        _label('Email'),
                        TextFormField(
                          controller: _email,
                          keyboardType: TextInputType.emailAddress,
                          decoration: _hias(
                            'nama@khaleed.id',
                            Icons.mail_outline,
                          ),
                          validator: (v) {
                            final e = (v ?? '').trim();
                            if (e.isEmpty) return 'Wajib diisi';
                            return RegExp(
                                  r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                                ).hasMatch(e)
                                ? null
                                : 'Format email tidak valid';
                          },
                        ),
                        _label('Password sementara'),
                        TextFormField(
                          controller: _sandi,
                          obscureText: !_lihatSandi,
                          decoration:
                              _hias(
                                'Minimal 8 karakter',
                                Icons.lock_outline,
                              ).copyWith(
                                suffixIcon: IconButton(
                                  icon: Icon(
                                    _lihatSandi
                                        ? Icons.visibility_off_outlined
                                        : Icons.visibility_outlined,
                                    size: 20,
                                  ),
                                  onPressed: () => setState(
                                    () => _lihatSandi = !_lihatSandi,
                                  ),
                                ),
                              ),
                          validator: (v) => (v ?? '').length < 8
                              ? 'Minimal 8 karakter'
                              : null,
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Pegawai dapat mengganti password setelah login pertama.',
                          style: TextStyle(color: kMuted, fontSize: 10),
                        ),
                      ],
                    ),
                    _seksi('03', 'Scan wajah', 'Data untuk verifikasi absensi', [
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Container(
                            width: 110,
                            height: 130,
                            clipBehavior: Clip.antiAlias,
                            decoration: BoxDecoration(
                              color: kNavy,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: _foto == null
                                ? const Icon(
                                    Icons.face_outlined,
                                    color: Colors.white54,
                                    size: 56,
                                  )
                                : Image.memory(
                                    _foto!,
                                    fit: BoxFit.cover,
                                    gaplessPlayback: true,
                                  ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _foto == null
                                      ? 'Wajah belum direkam'
                                      : 'Wajah berhasil direkam',
                                  style: const TextStyle(
                                    color: kNavy,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                const Text(
                                  'Pastikan wajah terlihat jelas dan menghadap ke arah kamera.',
                                  style: TextStyle(color: kMuted, fontSize: 11),
                                ),
                                const SizedBox(height: 10),
                                SizedBox(
                                  width: double.infinity,
                                  child: FilledButton.icon(
                                    onPressed: _menyimpan ? null : _scanWajah,
                                    icon: Icon(
                                      _foto == null
                                          ? Icons.person_outline
                                          : Icons.refresh,
                                      size: 18,
                                    ),
                                    label: Text(
                                      _foto == null
                                          ? 'Mulai Scan'
                                          : 'Scan Ulang',
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                    style: FilledButton.styleFrom(
                                      backgroundColor: _ungu,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ]),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF6E5),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFF4DDA8)),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            _foto == null
                                ? Icons.warning_amber_rounded
                                : Icons.check_circle_outline,
                            color: _foto == null ? kOrange : kGreen,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _foto == null
                                  ? 'Scan wajah belum dilakukan; data pegawai tetap dapat disimpan.'
                                  : 'Foto wajah siap. Data wajah akan dipakai untuk verifikasi absensi.',
                              style: const TextStyle(
                                color: kMuted,
                                fontSize: 11,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: _menyimpan
                                ? null
                                : () => Navigator.pop(context, false),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size.fromHeight(52),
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
                            onPressed: _menyimpan ? null : _simpan,
                            icon: _menyimpan
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(Icons.check, size: 18),
                            label: const Text('Simpan Pegawai'),
                            style: FilledButton.styleFrom(
                              backgroundColor: _ungu,
                              minimumSize: const Size.fromHeight(52),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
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

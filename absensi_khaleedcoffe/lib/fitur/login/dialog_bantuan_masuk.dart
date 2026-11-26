import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/api.dart';
import '../../core/app_colors.dart';
import 'dialog_lupa_sandi.dart';

const _biru = Color(0xFF1F6AA5);
const _abu = Color(0xFF6B7785);

Future<void> tampilkanBantuanMasuk(BuildContext context) async {
  final aturUlang = await showDialog<bool>(
    context: context,
    builder: (_) => const _DialogBantuan(),
  );
  if (aturUlang == true && context.mounted) tampilkanLupaSandi(context);
}

class _DialogBantuan extends StatefulWidget {
  const _DialogBantuan();

  @override
  State<_DialogBantuan> createState() => _DialogBantuanState();
}

class _DialogBantuanState extends State<_DialogBantuan> {
  static const _masalah = [
    ('Lupa kata sandi', 'Atur ulang menggunakan email pegawai terdaftar.'),
    (
      'Email tidak dikenali',
      'Pastikan email sama dengan data dari admin cabang.',
    ),
    ('Akun tidak dapat dibuka', 'Hubungi admin untuk memeriksa status akun.'),
  ];

  List<Map<String, dynamic>> _cabang = [];
  Map<String, dynamic>? _dipilih;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    try {
      final response = await Api.instance.request('bantuan');
      final data = response['data'];
      final daftar = data is List
          ? data.whereType<Map<String, dynamic>>().toList()
          : <Map<String, dynamic>>[];
      if (!mounted) return;
      setState(() {
        _cabang = daftar;
        _dipilih = daftar.isEmpty ? null : daftar.first;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _buka(Uri uri, String gagal) async {
    var berhasil = false;
    try {
      berhasil = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } on Exception {
      berhasil = false;
    }
    if (!berhasil && mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(gagal)));
    }
  }

  void _whatsapp() {
    var nomor = (_dipilih?['admin_telepon'] as String? ?? '').replaceAll(
      RegExp(r'[^\d+]'),
      '',
    );
    if (nomor.startsWith('+')) {
      nomor = nomor.substring(1);
    } else if (nomor.startsWith('0')) {
      nomor = '62${nomor.substring(1)}';
    }
    if (nomor.length < 8) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nomor WhatsApp admin belum tersedia.')),
      );
      return;
    }
    _buka(
      Uri.https('wa.me', '/$nomor', {
        'text':
            'Halo Admin, saya butuh bantuan untuk masuk ke Portal Karyawan.',
      }),
      'WhatsApp tidak dapat dibuka.',
    );
  }

  Widget _aksi(String teks, IconData ikon, VoidCallback onTap) => Expanded(
    child: OutlinedButton.icon(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(54),
        foregroundColor: _biru,
        side: const BorderSide(color: Color(0xFFCFE0EE)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      onPressed: onTap,
      icon: Icon(ikon, size: 20),
      label: Text(teks, style: const TextStyle(fontWeight: FontWeight.w700)),
    ),
  );

  Widget _kartuAdmin() {
    final d = _dipilih;
    final nama = d?['admin_nama'];
    final telepon = d?['admin_telepon'];
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFEAF2FA),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(Icons.person_outline, color: _biru, size: 28),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Admin cabang',
                  style: TextStyle(fontSize: 10, color: _abu),
                ),
                Text(
                  nama is String ? nama : 'Belum ada admin',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: kNavy,
                  ),
                ),
                if (telepon is String)
                  Text(
                    telepon,
                    style: const TextStyle(fontSize: 10, color: _abu),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _isi() {
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.all(32),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (_error != null) {
      return Text(_error!, style: const TextStyle(color: Colors.red));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Pilih cabang Anda untuk mendapatkan kontak admin yang sesuai.',
          style: TextStyle(color: _abu, fontSize: 13),
        ),
        const SizedBox(height: 16),
        const Text(
          'Cabang pegawai',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: _abu,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFDCE6EF)),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<Map<String, dynamic>>(
              isExpanded: true,
              value: _dipilih,
              hint: const Text('Belum ada cabang'),
              icon: const Icon(Icons.keyboard_arrow_down, color: kNavy),
              items: [
                for (final c in _cabang)
                  DropdownMenuItem(
                    value: c,
                    child: Row(
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          size: 20,
                          color: _abu,
                        ),
                        const SizedBox(width: 12),
                        Text('${c['nama']}'),
                      ],
                    ),
                  ),
              ],
              onChanged: (v) => setState(() => _dipilih = v),
            ),
          ),
        ),
        const SizedBox(height: 14),
        _kartuAdmin(),
        const SizedBox(height: 12),
        Row(
          children: [_aksi('Telepon admin', Icons.phone_outlined, _whatsapp)],
        ),
        const SizedBox(height: 20),
        const Text(
          'Masalah yang sering terjadi',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: kNavy,
          ),
        ),
        const SizedBox(height: 8),
        for (var i = 0; i < _masalah.length; i++)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: Color(0xFFE5ECF3))),
            ),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: const Color(0xFFEAF2FA),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '0${i + 1}',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: kNavy,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _masalah[i].$1,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: kNavy,
                        ),
                      ),
                      Text(
                        _masalah[i].$2,
                        style: const TextStyle(fontSize: 10, color: _abu),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 16),
        SizedBox(
          height: 54,
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: _biru,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            onPressed: () => Navigator.of(context).pop(true),
            icon: const Icon(Icons.lock_outline, size: 20),
            label: const Text(
              'Atur ulang kata sandi',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => Dialog(
    backgroundColor: Colors.white,
    insetPadding: const EdgeInsets.all(16),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 440),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: const Color(0xFFEAF2FA),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: const Icon(
                      Icons.verified_user_outlined,
                      color: _biru,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 14),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'PUSAT BANTUAN',
                          style: TextStyle(
                            fontSize: 10,
                            letterSpacing: 1.2,
                            fontWeight: FontWeight.w700,
                            color: _biru,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Bantuan masuk akun',
                          style: TextStyle(fontSize: 22, color: kNavy),
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    style: TextButton.styleFrom(
                      backgroundColor: const Color(0xFFEAF2FA),
                      foregroundColor: _biru,
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Tutup'),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: Color(0xFFDCE6EF)),
            Padding(padding: const EdgeInsets.all(20), child: _isi()),
          ],
        ),
      ),
    ),
  );
}

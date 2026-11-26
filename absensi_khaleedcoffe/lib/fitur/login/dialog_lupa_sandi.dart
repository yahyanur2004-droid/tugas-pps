import 'package:flutter/material.dart';

import '../../core/api.dart';
import '../../core/app_colors.dart';

const _biru = Color(0xFF1F6AA5);
const _abu = Color(0xFF6B7785);

Future<void> tampilkanLupaSandi(BuildContext context) => showDialog<void>(
  context: context,
  builder: (_) => const _DialogLupaSandi(),
);

class _DialogLupaSandi extends StatefulWidget {
  const _DialogLupaSandi();

  @override
  State<_DialogLupaSandi> createState() => _DialogLupaSandiState();
}

class _DialogLupaSandiState extends State<_DialogLupaSandi> {
  final _email = TextEditingController();
  final _baru = TextEditingController();
  final _konfirmasi = TextEditingController();
  final _kode = TextEditingController();
  bool _langkahDua = false;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _baru.dispose();
    _konfirmasi.dispose();
    _kode.dispose();
    super.dispose();
  }

  Future<void> _verifikasi() async {
    final email = _email.text.trim();
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      setState(() => _error = 'Masukkan email yang valid.');
      return;
    }
    setState(() {
      _error = null;
      _loading = true;
    });
    try {
      final pesan = await Api.instance.mintaOtp(email);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(pesan)));
      setState(() => _langkahDua = true);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _simpan() async {
    if (!RegExp(r'^\d{6}$').hasMatch(_kode.text.trim())) {
      setState(() => _error = 'Masukkan kode OTP 6 digit.');
      return;
    }
    if (_baru.text.length < 6) {
      setState(() => _error = 'Kata sandi minimal 6 karakter.');
      return;
    }
    if (_baru.text != _konfirmasi.text) {
      setState(() => _error = 'Konfirmasi kata sandi tidak sama.');
      return;
    }
    setState(() {
      _error = null;
      _loading = true;
    });
    try {
      final pesan = await Api.instance.resetSandi(
        _email.text.trim(),
        _kode.text.trim(),
        _baru.text,
      );
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop();
      messenger.showSnackBar(SnackBar(content: Text(pesan)));
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  InputDecoration _dekorasi(String hint, IconData icon) => InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(color: Color(0xFF9AA5B1), fontSize: 14),
    prefixIcon: Icon(icon, color: _abu, size: 20),
    contentPadding: const EdgeInsets.symmetric(vertical: 20),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: Color(0xFFDCE6EF)),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: _biru, width: 1.5),
    ),
  );

  Widget _label(String teks) => Padding(
    padding: const EdgeInsets.only(bottom: 8, top: 4),
    child: Text(
      teks,
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: _abu,
      ),
    ),
  );

  Widget _tombol(String teks, IconData ikon, VoidCallback aksi) => SizedBox(
    height: 54,
    child: FilledButton(
      style: FilledButton.styleFrom(
        backgroundColor: _biru,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      onPressed: _loading ? null : aksi,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(teks, style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(width: 10),
          Icon(ikon, size: 20),
        ],
      ),
    ),
  );

  Widget _header(String judul) => Padding(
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
          child: const Icon(Icons.lock_outline, color: _biru, size: 28),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'PEMULIHAN AKUN',
                style: TextStyle(
                  fontSize: 10,
                  letterSpacing: 1.2,
                  fontWeight: FontWeight.w700,
                  color: _biru,
                ),
              ),
              const SizedBox(height: 4),
              Text(judul, style: const TextStyle(fontSize: 22, color: kNavy)),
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
  );

  List<Widget> _isiEmail() => [
    const Text(
      'Masukkan email yang terdaftar pada akun pegawai untuk melanjutkan.',
      style: TextStyle(color: _abu, fontSize: 13),
    ),
    const SizedBox(height: 16),
    _label('Email pegawai'),
    TextField(
      controller: _email,
      keyboardType: TextInputType.emailAddress,
      onSubmitted: (_) => _verifikasi(),
      decoration: _dekorasi('nama@khaleed.id', Icons.mail_outline),
    ),
    if (_error != null) _pesanError(),
    const SizedBox(height: 16),
    _tombol('Verifikasi email', Icons.chevron_right, _verifikasi),
  ];

  Widget _pesanError() => Padding(
    padding: const EdgeInsets.only(top: 10),
    child: Text(
      _error!,
      style: const TextStyle(color: Colors.red, fontSize: 12),
    ),
  );

  List<Widget> _isiSandiBaru() => [
    Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFEAF2FA),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const Icon(Icons.person_outline, color: _biru),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Akun pegawai',
                  style: TextStyle(fontSize: 10, color: _abu),
                ),
                Text(
                  _email.text.trim(),
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: kNavy,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
    const SizedBox(height: 14),
    const Text(
      'Masukkan kode OTP 6 digit yang dikirim ke email Anda, lalu buat kata sandi baru.',
      style: TextStyle(color: _abu, fontSize: 13),
    ),
    const SizedBox(height: 14),
    _label('Kode OTP'),
    TextField(
      controller: _kode,
      keyboardType: TextInputType.number,
      maxLength: 6,
      decoration: _dekorasi(
        '6 digit kode OTP',
        Icons.pin_outlined,
      ).copyWith(counterText: ''),
    ),
    const SizedBox(height: 10),
    _label('Kata sandi baru'),
    TextField(
      controller: _baru,
      obscureText: true,
      decoration: _dekorasi('Minimal 6 karakter', Icons.lock_outline),
    ),
    const SizedBox(height: 10),
    _label('Konfirmasi kata sandi'),
    TextField(
      controller: _konfirmasi,
      obscureText: true,
      onSubmitted: (_) => _simpan(),
      decoration: _dekorasi(
        'Ulangi kata sandi baru',
        Icons.verified_user_outlined,
      ),
    ),
    if (_error != null) _pesanError(),
    const SizedBox(height: 16),
    _tombol('Simpan kata sandi', Icons.check, _simpan),
    TextButton(
      onPressed: () => setState(() {
        _langkahDua = false;
        _error = null;
      }),
      child: const Text(
        'Ganti email pegawai',
        style: TextStyle(
          color: _biru,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
  ];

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
            _header(_langkahDua ? 'Buat kata sandi baru' : 'Lupa kata sandi'),
            const Divider(height: 1, color: Color(0xFFDCE6EF)),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: _langkahDua ? _isiSandiBaru() : _isiEmail(),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

import 'package:flutter/material.dart';

import '../../core/api.dart';
import '../../core/app_colors.dart';
import 'dialog_lupa_sandi.dart';
import 'dialog_bantuan_masuk.dart';

class HalamanLogin extends StatefulWidget {
  const HalamanLogin({super.key});

  @override
  State<HalamanLogin> createState() => _HalamanLoginState();
}

class _HalamanLoginState extends State<HalamanLogin> {
  final _username = TextEditingController();
  final _password = TextEditingController();
  static const _biru = Color(0xFF1F6AA5);
  bool _loading = false;
  bool _ingat = false;
  String? _error;

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (_username.text.trim().isEmpty || _password.text.isEmpty) {
      setState(() => _error = 'Username dan kata sandi wajib diisi.');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await Api.instance.login(_username.text.trim(), _password.text);
      _password.clear();
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  InputDecoration _dekorasi(String hint, IconData icon) => InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(color: Color(0xFF9AA5B1), fontSize: 14),
    prefixIcon: Icon(icon, color: const Color(0xFF6B7785), size: 20),
    filled: true,
    fillColor: const Color(0xFFF7FAFC),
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
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      teks,
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: kNavy,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.bottomLeft,
          end: Alignment.topRight,
          colors: [Colors.white, Color(0xFFEEF3F8)],
        ),
      ),
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: kNavy,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Text(
                          'K',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Toko Kopi Khaleed',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: kNavy,
                            ),
                          ),
                          Text(
                            'PORTAL OPERASIONAL',
                            style: TextStyle(
                              fontSize: 9,
                              letterSpacing: 1.2,
                              color: Color(0xFF6B7785),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 90),
                  const Text(
                    'SELAMAT DATANG KEMBALI',
                    style: TextStyle(
                      fontSize: 10,
                      letterSpacing: 1.4,
                      fontWeight: FontWeight.w700,
                      color: _biru,
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Masuk ke akun Anda',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w500,
                      color: kNavy,
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Masukkan email dan password untuk melanjutkan.',
                    style: TextStyle(fontSize: 12, color: Color(0xFF6B7785)),
                  ),
                  const SizedBox(height: 24),
                  _label('Email'),
                  TextField(
                    controller: _username,
                    keyboardType: TextInputType.emailAddress,
                    decoration: _dekorasi(
                      'Masukkan email',
                      Icons.person_outline,
                    ),
                  ),
                  const SizedBox(height: 18),
                  _label('Kata sandi'),
                  TextField(
                    controller: _password,
                    obscureText: true,
                    onSubmitted: (_) => _loading ? null : _login(),
                    decoration: _dekorasi(
                      'Masukkan kata sandi',
                      Icons.lock_outline,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      SizedBox(
                        width: 20,
                        height: 20,
                        child: Checkbox(
                          value: _ingat,
                          onChanged: (v) => setState(() => _ingat = v ?? false),
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'Ingat saya',
                        style: TextStyle(
                          fontSize: 11,
                          color: Color(0xFF6B7785),
                        ),
                      ),
                      const Spacer(),
                      GestureDetector(
                        onTap: () => tampilkanLupaSandi(context),
                        child: const Text(
                          'Lupa kata sandi?',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: _biru,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      _error!,
                      style: const TextStyle(color: Colors.red, fontSize: 12),
                    ),
                  ],
                  const SizedBox(height: 24),
                  Material(
                    borderRadius: BorderRadius.circular(18),
                    elevation: 6,
                    shadowColor: _biru.withValues(alpha: 0.4),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: _loading ? null : _login,
                      child: Ink(
                        height: 56,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(18),
                          gradient: const LinearGradient(
                            colors: [Color(0xFF2872AE), Color(0xFF1A5C94)],
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(
                                Icons.login,
                                color: Colors.white,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                _loading ? 'Memproses...' : 'Masuk ke Portal',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                            const Icon(
                              Icons.chevron_right,
                              color: Colors.white,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => tampilkanBantuanMasuk(context),
                    child: Ink(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFF4F9),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Row(
                        children: [
                          CircleAvatar(
                            radius: 16,
                            backgroundColor: Colors.white,
                            child: Icon(
                              Icons.verified_user_outlined,
                              size: 18,
                              color: kNavy,
                            ),
                          ),
                          SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Butuh bantuan untuk masuk?',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: kNavy,
                                  ),
                                ),
                                Text(
                                  'Hubungi admin atau supervisor cabang Anda.',
                                  style: TextStyle(fontSize: 10, color: _biru),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    '© 2026 Toko Kopi Khaleed · Portal Karyawan v1.0',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 9, color: Color(0xFF9AA5B1)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

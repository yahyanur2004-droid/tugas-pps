import 'package:flutter/material.dart';

import '../../core/api.dart';
import '../../core/app_colors.dart';
import '../../core/widgets/page_header.dart';
import '../izin/komponen_formulir_izin.dart';
import 'model_jadwal_kerja.dart';

class HalamanPengajuanPerubahanJadwal extends StatefulWidget {
  const HalamanPengajuanPerubahanJadwal({super.key, required this.jadwal});

  final JadwalKerja jadwal;

  @override
  State<HalamanPengajuanPerubahanJadwal> createState() =>
      _StatusHalamanPengajuanPerubahanJadwal();
}

class _StatusHalamanPengajuanPerubahanJadwal
    extends State<HalamanPengajuanPerubahanJadwal> {
  final _alasan = TextEditingController();
  List<Map<String, dynamic>> _giliran = [];
  List<Map<String, dynamic>> _rekan = [];
  int? _giliranId;
  int? _rekanId;
  bool _memuat = true;
  bool _mengirim = false;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  @override
  void dispose() {
    _alasan.dispose();
    super.dispose();
  }

  static String _jam(Object? value) {
    final text = '$value';
    return text.length >= 5 ? text.substring(0, 5) : text;
  }

  Future<List<Map<String, dynamic>>> _ambil(String route) async =>
      ((await Api.instance.request(route))['data'] as List<dynamic>)
          .cast<Map<String, dynamic>>();

  Future<void> _muat() async {
    try {
      final giliran = await _ambil('giliran');
      final rekan = await _ambil('rekan');
      if (!mounted) return;
      setState(() {
        _giliran = giliran
            .where((g) => '${g['nama']}' != widget.jadwal.name)
            .toList();
        _rekan = rekan;
      });
    } on ApiException catch (error) {
      _pesan(error.message);
    } finally {
      if (mounted) setState(() => _memuat = false);
    }
  }

  void _pesan(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _kirim() async {
    if (_giliranId == null) {
      _pesan('Pilih shift pengganti.');
      return;
    }
    if (_alasan.text.trim().isEmpty) {
      _pesan('Alasan perubahan wajib diisi.');
      return;
    }
    setState(() => _mengirim = true);
    try {
      await Api.instance.request(
        'perubahan_jadwal',
        data: {
          'jadwal_kerja_id': widget.jadwal.id,
          'giliran_pengganti_id': _giliranId,
          'alasan': _alasan.text.trim(),
          'rekan_pegawai_id': ?_rekanId,
        },
      );
      if (!mounted) return;
      _pesan('Permintaan perubahan shift berhasil dikirim.');
      Navigator.of(context).pop();
    } on ApiException catch (error) {
      _pesan(error.message);
    } finally {
      if (mounted) setState(() => _mengirim = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final j = widget.jadwal;
    return SafeArea(
      child: Column(
        children: [
          const PageHeader(
            title: 'Jadwal Shift',
            subtitle: 'Jadwal kerja mingguan Anda',
            icon: Icons.calendar_month_outlined,
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
              children: [
                const Text(
                  'PENGAJUAN PERUBAHAN',
                  style: TextStyle(
                    color: kBlue,
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.5,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Ubah Shift',
                  style: TextStyle(
                    color: kNavy,
                    fontSize: 20,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 5),
                const Text(
                  'Pilih jadwal baru yang Anda inginkan.',
                  style: TextStyle(fontSize: 10),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF2F80D1), Color(0xFF1E5FA8)],
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.event, color: Colors.white),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Jadwal yang akan diubah',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 9,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              formatTanggalJadwal(j.date),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${j.name} · ${j.time.replaceAll('–', '-')}',
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                const LabelFormulir('Shift pengganti'),
                const SizedBox(height: 7),
                DropdownButtonFormField<int>(
                  initialValue: _giliranId,
                  isExpanded: true,
                  decoration: dekorasiMasukanIzin(
                    hint: _memuat ? 'Memuat...' : 'Pilih shift pengganti',
                  ),
                  items: [
                    for (final g in _giliran)
                      DropdownMenuItem(
                        value: (g['id'] as num).toInt(),
                        child: Text(
                          '${g['nama']} · ${_jam(g['jam_mulai'])}-${_jam(g['jam_selesai'])}',
                          style: const TextStyle(fontSize: 11),
                        ),
                      ),
                  ],
                  onChanged: (v) => setState(() => _giliranId = v),
                ),
                const SizedBox(height: 13),
                const LabelFormulir('Alasan perubahan'),
                const SizedBox(height: 7),
                TextField(
                  controller: _alasan,
                  maxLength: 250,
                  maxLines: 4,
                  decoration: dekorasiMasukanIzin(
                    hint: 'Tuliskan alasan perubahan shift...',
                  ),
                ),
                const SizedBox(height: 5),
                const LabelFormulir('Rekan bertukar shift (opsional)'),
                const SizedBox(height: 7),
                DropdownButtonFormField<int?>(
                  initialValue: _rekanId,
                  isExpanded: true,
                  decoration: dekorasiMasukanIzin(),
                  items: [
                    const DropdownMenuItem<int?>(
                      value: null,
                      child: Text(
                        'Tidak ada rekan',
                        style: TextStyle(fontSize: 11),
                      ),
                    ),
                    for (final r in _rekan)
                      DropdownMenuItem<int?>(
                        value: (r['id'] as num).toInt(),
                        child: Text(
                          '${r['nama']}',
                          style: const TextStyle(fontSize: 11),
                        ),
                      ),
                  ],
                  onChanged: (v) => setState(() => _rekanId = v),
                ),
                const SizedBox(height: 13),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: kLightBlue,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.info_outline, color: kBlue, size: 15),
                      SizedBox(width: 7),
                      Expanded(
                        child: Text(
                          'Permintaan akan ditinjau oleh atasan sebelum jadwal diperbarui.',
                          style: TextStyle(fontSize: 8),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 13),
                FilledButton(
                  onPressed: _mengirim ? null : _kirim,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    backgroundColor: kBlue,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                  ),
                  child: const Text(
                    'Kirim Permintaan',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../../core/api.dart';
import '../../core/app_colors.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/page_header.dart';
import '../../core/widgets/page_section_title.dart';
import '../jadwal/model_jadwal_kerja.dart';

class HalamanSuratPeringatan extends StatefulWidget {
  const HalamanSuratPeringatan({super.key});

  @override
  State<HalamanSuratPeringatan> createState() =>
      _StatusHalamanSuratPeringatan();
}

class _StatusHalamanSuratPeringatan extends State<HalamanSuratPeringatan> {
  List<Map<String, dynamic>> _surat = [];
  int _disiplin = 100;
  bool _memuat = true;
  String? _galat;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<List<Map<String, dynamic>>> _ambil(String route) async =>
      ((await Api.instance.request(route))['data'] as List<dynamic>)
          .cast<Map<String, dynamic>>();

  Future<void> _muat() async {
    setState(() {
      _memuat = true;
      _galat = null;
    });
    try {
      final surat = await _ambil('peringatan');
      final absensi = await _ambil('absensi');
      if (!mounted) return;
      final tepat = absensi.where((a) => a['status'] == 'Hadir').length;
      setState(() {
        _surat = surat;
        _disiplin = absensi.isEmpty
            ? 100
            : (tepat * 100 / absensi.length).round();
      });
    } on ApiException catch (error) {
      if (mounted) setState(() => _galat = error.message);
    } finally {
      if (mounted) setState(() => _memuat = false);
    }
  }

  static DateTime? _tanggal(Object? value) {
    final d = DateTime.tryParse('$value');
    return d == null ? null : DateTime(d.year, d.month, d.day);
  }

  static bool _aktif(Map<String, dynamic> row) {
    final akhir = row['tanggal_berakhir'] == null
        ? null
        : _tanggal(row['tanggal_berakhir']);
    return akhir == null || !akhir.isBefore(tanggalWibSaatIni());
  }

  @override
  Widget build(BuildContext context) {
    final aktif = _surat.where(_aktif).length;
    return SafeArea(
      child: Column(
        children: [
          const PageHeader(
            title: 'Surat Peringatan',
            subtitle: 'Dokumen dan pemberitahuan kerja',
            icon: Icons.warning_amber_rounded,
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _muat,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
                children: [
                  _SpandukStatus(aktif: aktif),
                  const SizedBox(height: 11),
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
                            'Surat peringatan diterbitkan oleh atasan atau HRD sesuai kebijakan perusahaan.',
                            style: TextStyle(fontSize: 8),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Expanded(
                        child: PageSectionTitle(
                          eyebrow: 'DOKUMEN TERSIMPAN',
                          title: 'Riwayat surat',
                        ),
                      ),
                      Text(
                        '${_surat.length} arsip',
                        style: const TextStyle(fontSize: 9),
                      ),
                    ],
                  ),
                  const SizedBox(height: 11),
                  if (_memuat)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (_galat != null)
                    EmptyState(
                      icon: Icons.cloud_off_outlined,
                      title: 'Gagal memuat surat',
                      message: _galat!,
                    )
                  else if (_surat.isEmpty)
                    const EmptyState(
                      icon: Icons.description_outlined,
                      title: 'Belum ada surat peringatan',
                      message:
                          'Surat peringatan yang diterbitkan akan muncul di sini.',
                    )
                  else
                    for (final row in _surat) ...[
                      _KartuSurat(row: row, aktif: _aktif(row)),
                      const SizedBox(height: 8),
                    ],
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border.all(color: kBorder),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: kLightBlue,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.trending_up, color: kBlue),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          '$_disiplin%',
                          style: const TextStyle(
                            color: kNavy,
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Text(
                            'tingkat kedisiplinan',
                            style: TextStyle(fontSize: 10),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 15),
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.verified_user_outlined,
                        color: kBlue,
                        size: 13,
                      ),
                      SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          'Dokumen bersifat rahasia dan dilindungi sesuai kebijakan perusahaan.',
                          style: TextStyle(fontSize: 8),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _KartuSurat extends StatelessWidget {
  const _KartuSurat({required this.row, required this.aktif});

  final Map<String, dynamic> row;
  final bool aktif;

  @override
  Widget build(BuildContext context) {
    final tanggal = _StatusHalamanSuratPeringatan._tanggal(
      row['tanggal_terbit'],
    );
    final warna = aktif ? kRed : kGreen;
    final latar = aktif ? kRedSoft : kGreenSoft;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: kBorder),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: latar,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Icons.description_outlined, color: warna, size: 20),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: latar,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    aktif ? 'Aktif' : 'Selesai',
                    style: TextStyle(
                      color: warna,
                      fontSize: 8,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  '${row['judul']}',
                  style: const TextStyle(
                    color: kNavy,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${row['nomor_surat']}'
                  '${tanggal == null ? '' : ' · ${tanggal.day} ${namaBulan[tanggal.month - 1]} ${tanggal.year}'}',
                  style: const TextStyle(fontSize: 9),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: kMuted, size: 20),
        ],
      ),
    );
  }
}

class _SpandukStatus extends StatelessWidget {
  const _SpandukStatus({required this.aktif});

  final int aktif;

  @override
  Widget build(BuildContext context) {
    final baik = aktif == 0;
    final warna = baik ? kGreen : kRed;
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: baik
              ? const [Color(0xFFE8F5EC), Color(0xFFDFF0E6)]
              : const [Color(0xFFFDECEC), Color(0xFFFBE0E0)],
        ),
        border: Border.all(
          color: baik ? const Color(0xFFC9E5D3) : const Color(0xFFF2C6C6),
        ),
        borderRadius: BorderRadius.circular(17),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: warna,
              borderRadius: BorderRadius.circular(13),
              boxShadow: [
                BoxShadow(
                  color: warna.withAlpha(40),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Icon(
              baik ? Icons.verified_user_outlined : Icons.warning_amber_rounded,
              color: Colors.white,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'STATUS SAAT INI',
                  style: TextStyle(color: warna, fontSize: 8, letterSpacing: 1),
                ),
                const SizedBox(height: 5),
                Text(
                  baik
                      ? 'Tidak ada peringatan aktif'
                      : '$aktif peringatan aktif',
                  style: const TextStyle(
                    color: kNavy,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  baik
                      ? 'Pertahankan kedisiplinan dan kinerja baik Anda.'
                      : 'Perbaiki kedisiplinan Anda agar tidak bertambah.',
                  style: const TextStyle(fontSize: 9),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              baik ? 'Baik' : 'Perhatian',
              style: TextStyle(
                color: warna,
                fontSize: 9,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

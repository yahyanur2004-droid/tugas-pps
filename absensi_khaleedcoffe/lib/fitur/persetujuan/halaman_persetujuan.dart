import 'package:flutter/material.dart';

import '../../core/api.dart';
import '../../core/app_colors.dart';
import '../../core/widgets/count_card.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/filter_bar.dart';
import '../../core/widgets/page_header.dart';
import '../../core/widgets/page_section_title.dart';
import '../izin/halaman_pengajuan_izin.dart';
import '../jadwal/model_jadwal_kerja.dart';
import 'data_pengajuan.dart';
import 'kartu_pengajuan.dart';

class HalamanPersetujuan extends StatefulWidget {
  const HalamanPersetujuan({super.key});

  @override
  State<HalamanPersetujuan> createState() => _StatusHalamanPersetujuan();
}

class _StatusHalamanPersetujuan extends State<HalamanPersetujuan> {
  static const _filters = ['Semua', 'Menunggu', 'Disetujui', 'Ditolak'];

  int _filter = 0;
  List<DataPengajuan> _semua = const [];
  bool _memuat = true;
  String? _galat;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    setState(() {
      _memuat = true;
      _galat = null;
    });
    try {
      final rows =
          ((await Api.instance.request('pengajuan'))['data'] as List<dynamic>)
              .cast<Map<String, dynamic>>();
      if (!mounted) return;
      setState(() => _semua = rows.map(_ubah).toList());
    } on ApiException catch (error) {
      if (mounted) setState(() => _galat = error.message);
    } finally {
      if (mounted) setState(() => _memuat = false);
    }
  }

  static DataPengajuan _ubah(Map<String, dynamic> row) {
    final status = row['status'] as String? ?? 'Menunggu';
    final (color, background) = switch (status) {
      'Disetujui' => (kGreen, kGreenSoft),
      'Ditolak' => (kRed, kRedSoft),
      _ => (kOrange, kOrangeSoft),
    };
    final jenis = row['jenis'] as String? ?? '';
    final detail = row['detail'] as String? ?? '';
    final tanggal = DateTime.tryParse('${row['tanggal']}');
    final id = (row['id'] as num?)?.toInt() ?? 0;
    final (judul, awalan, ikon) = jenis == 'Izin'
        ? switch (detail) {
            'Cuti tahunan' => ('Cuti Tahunan', 'CTI', Icons.beach_access),
            'Izin sakit' => ('Izin Sakit', 'SKT', Icons.medical_services),
            _ => ('Izin Tidak Masuk', 'IZN', Icons.login),
          }
        : ('Tukar Shift', 'TKS', Icons.swap_horiz);
    final nomor = id.toString().padLeft(2, '0');
    final kode = tanggal == null
        ? '$awalan-$nomor'
        : '$awalan-${tanggal.day.toString().padLeft(2, '0')}'
              '${tanggal.month.toString().padLeft(2, '0')}'
              '${(tanggal.year % 100).toString().padLeft(2, '0')}-$nomor';
    return DataPengajuan(
      judul,
      '${tanggal == null ? '-' : formatTanggalJadwal(tanggal)} · $kode',
      status,
      color,
      background,
      ikon,
    );
  }

  int _hitung(String status) => _semua.where((r) => r.status == status).length;

  @override
  Widget build(BuildContext context) {
    final requests = _filter == 0
        ? _semua
        : _semua.where((r) => r.status == _filters[_filter]).toList();
    final menunggu = _hitung('Menunggu');

    return SafeArea(
      child: Column(
        children: [
          const PageHeader(
            title: 'Persetujuan',
            subtitle: 'Pantau status pengajuan Anda',
            icon: Icons.verified_user_outlined,
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _muat,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Expanded(
                        child: PageSectionTitle(
                          eyebrow: 'PUSAT PENGAJUAN',
                          title: 'Status Persetujuan',
                          subtitle:
                              'Semua pengajuan dan keputusan atasan dalam satu tempat',
                        ),
                      ),
                      if (menunggu > 0)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: kOrangeSoft,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '$menunggu menunggu',
                            style: const TextStyle(
                              color: kOrange,
                              fontSize: 9,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 17),
                  Row(
                    children: [
                      Expanded(
                        child: CountCard(
                          icon: Icons.access_time,
                          count: '$menunggu',
                          label: 'Menunggu',
                          color: kOrange,
                          background: kOrangeSoft,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: CountCard(
                          icon: Icons.check,
                          count: '${_hitung('Disetujui')}',
                          label: 'Disetujui',
                          color: kGreen,
                          background: kGreenSoft,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: CountCard(
                          icon: Icons.warning_amber_rounded,
                          count: '${_hitung('Ditolak')}',
                          label: 'Ditolak',
                          color: kRed,
                          background: kRedSoft,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 17),
                  FilterBar(
                    labels: _filters,
                    selectedIndex: _filter,
                    onSelected: (index) => setState(() => _filter = index),
                  ),
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Daftar pengajuan',
                          style: TextStyle(
                            color: kNavy,
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      Text(
                        '${requests.length} pengajuan',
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
                      title: 'Gagal memuat pengajuan',
                      message: _galat!,
                    )
                  else if (requests.isEmpty)
                    const EmptyState(
                      icon: Icons.inbox_outlined,
                      title: 'Belum ada pengajuan',
                      message: 'Pengajuan yang dibuat akan muncul di sini.',
                    )
                  else
                    for (final request in requests) ...[
                      KartuPengajuan(request: request),
                      const SizedBox(height: 8),
                    ],
                  const SizedBox(height: 4),
                  OutlinedButton.icon(
                    onPressed: () async {
                      await Navigator.of(context).push<void>(
                        MaterialPageRoute(
                          builder: (_) =>
                              const Scaffold(body: HalamanPengajuanIzin()),
                        ),
                      );
                      if (mounted) _muat();
                    },
                    icon: const Icon(Icons.add, size: 17),
                    label: const Text('Buat Pengajuan Baru'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(46),
                      foregroundColor: kBlue,
                      side: const BorderSide(color: Color(0xFF9EC5E4)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(13),
                      ),
                      textStyle: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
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

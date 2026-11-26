import 'package:flutter/material.dart';

import '../../core/app_colors.dart';
import '../../core/widgets/count_card.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/filter_bar.dart';
import '../../core/widgets/page_header.dart';
import 'kartu_absensi.dart';
import 'data_absensi.dart';

class HalamanRiwayatAbsensi extends StatefulWidget {
  const HalamanRiwayatAbsensi({super.key});

  @override
  State<HalamanRiwayatAbsensi> createState() => _StatusHalamanRiwayatAbsensi();
}

class _StatusHalamanRiwayatAbsensi extends State<HalamanRiwayatAbsensi> {
  static const _filters = ['Semua', 'Hadir', 'Terlambat', 'Izin'];

  int _filter = 0;

  @override
  Widget build(BuildContext context) {
    final records = _filter == 0
        ? contohDataAbsensi
        : contohDataAbsensi
              .where((record) => record.status == _filters[_filter])
              .toList();
    final presentCount = contohDataAbsensi
        .where((record) => record.status == 'Hadir')
        .length;
    final lateCount = contohDataAbsensi
        .where((record) => record.status == 'Terlambat')
        .length;
    final leaveCount = contohDataAbsensi
        .where((record) => record.status == 'Izin')
        .length;

    return SafeArea(
      child: Column(
        children: [
          const PageHeader(
            title: 'Riwayat Kehadiran',
            subtitle: 'Rekap aktivitas kerja Anda',
            icon: Icons.history,
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Riwayat Kehadiran',
                        style: TextStyle(
                          color: kNavy,
                          fontSize: 18,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                const Text(
                  'Pantau kehadiran dan ketepatan waktu Anda.',
                  style: TextStyle(fontSize: 9),
                ),
                const SizedBox(height: 15),
                Row(
                  children: [
                    Expanded(
                      child: CountCard(
                        icon: Icons.check,
                        count: '$presentCount',
                        label: 'Hadir',
                        color: kGreen,
                        background: kGreenSoft,
                      ),
                    ),
                    SizedBox(width: 7),
                    Expanded(
                      child: CountCard(
                        icon: Icons.access_time,
                        count: '$lateCount',
                        label: 'Terlambat',
                        color: kOrange,
                        background: kOrangeSoft,
                      ),
                    ),
                    SizedBox(width: 7),
                    Expanded(
                      child: CountCard(
                        icon: Icons.description_outlined,
                        count: '$leaveCount',
                        label: 'Izin',
                        color: kBlue,
                        background: kLightBlue,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                FilterBar(
                  labels: _filters,
                  selectedIndex: _filter,
                  onSelected: (index) => setState(() => _filter = index),
                ),
                const SizedBox(height: 21),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Kehadiran terbaru',
                        style: TextStyle(
                          color: kNavy,
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    Text(
                      '${records.length} catatan ditampilkan',
                      style: const TextStyle(fontSize: 8),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (records.isEmpty)
                  const EmptyState(
                    icon: Icons.history,
                    title: 'Belum ada riwayat kehadiran',
                    message: 'Catatan absensi akan muncul di sini.',
                  )
                else
                  for (final record in records) ...[
                    KartuAbsensi(record: record),
                    const SizedBox(height: 7),
                  ],
                const SizedBox(height: 7),
                const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.verified_user_outlined, color: kBlue, size: 12),
                    SizedBox(width: 5),
                    Text(
                      'Data diperbarui otomatis setelah proses absensi selesai.',
                      style: TextStyle(fontSize: 8),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

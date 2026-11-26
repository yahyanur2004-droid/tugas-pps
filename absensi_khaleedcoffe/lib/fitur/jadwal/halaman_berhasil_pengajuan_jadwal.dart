import 'package:flutter/material.dart';

import '../../core/app_colors.dart';
import '../../core/navigation.dart';
import '../../core/widgets/page_header.dart';
import '../persetujuan/halaman_persetujuan.dart';
import 'model_jadwal_kerja.dart';

class HalamanBerhasilPengajuanJadwal extends StatelessWidget {
  const HalamanBerhasilPengajuanJadwal({super.key, required this.request});

  final PengajuanPerubahanJadwal request;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          const PageHeader(
            title: 'Jadwal Kerja',
            subtitle: 'Jadwal kerja mingguan Anda',
            icon: Icons.calendar_month_outlined,
          ),
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 68,
                      height: 68,
                      decoration: BoxDecoration(
                        color: kGreen,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: kGreen.withAlpha(40),
                            blurRadius: 16,
                            offset: const Offset(0, 7),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.check,
                        color: Colors.white,
                        size: 34,
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'Pengajuan terkirim',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: kNavy,
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Permintaan perubahan jadwal kerja Anda telah diteruskan kepada supervisor.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: kMuted, fontSize: 10),
                    ),
                    const SizedBox(height: 20),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        border: Border.all(color: kBorder),
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: Column(
                        children: [
                          const Text(
                            'Nomor pengajuan',
                            style: TextStyle(color: kMuted, fontSize: 8),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            request.id,
                            style: const TextStyle(
                              color: kNavy,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: () =>
                            gantiHalaman(context, const HalamanPersetujuan()),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(44),
                          backgroundColor: kBlue,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text('Pantau Persetujuan'),
                      ),
                    ),
                    const SizedBox(height: 9),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(context).pop(),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(44),
                          foregroundColor: kNavy,
                          side: const BorderSide(color: kBorder),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text('Kembali ke Jadwal'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

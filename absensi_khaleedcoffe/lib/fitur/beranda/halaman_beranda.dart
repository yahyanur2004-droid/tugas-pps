import 'package:flutter/material.dart';

import '../../core/app_colors.dart';
import '../../core/navigation.dart';
import '../absensi/halaman_validasi_lokasi.dart';
import '../izin/halaman_pengajuan_izin.dart';
import '../jadwal/halaman_jadwal_kerja.dart';
import '../peringatan/halaman_surat_peringatan.dart';
import '../persetujuan/halaman_persetujuan.dart';
import 'widgets/kartu_pemeriksaan.dart';
import 'widgets/menu_layanan.dart';

class HalamanBeranda extends StatelessWidget {
  const HalamanBeranda({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 18),
        children: [
          const _KepalaBeranda(),
          const SizedBox(height: 20),
          const Text(
            'Selamat datang di portal karyawan.',
            style: TextStyle(color: kNavy, fontSize: 18),
          ),
          const SizedBox(height: 10),
          const _TombolAbsensi(),
          const SizedBox(height: 21),
          const _KepalaBagian(
            eyebrow: 'LAYANAN KARYAWAN',
            title: 'Akses cepat',
            trailing: '4 layanan',
          ),
          const SizedBox(height: 10),
          MenuLayanan(
            icon: Icons.login,
            title: 'Izin Tidak Masuk',
            subtitle: 'Ajukan izin atau cuti kerja',
            color: kOrange,
            background: kOrangeSoft,
            onTap: () => bukaHalaman(context, const HalamanPengajuanIzin()),
          ),
          const SizedBox(height: 7),
          MenuLayanan(
            icon: Icons.verified_outlined,
            title: 'Persetujuan',
            subtitle: 'Lihat status pengajuan',
            color: kGreen,
            background: kGreenSoft,
            onTap: () => bukaHalaman(context, const HalamanPersetujuan()),
          ),
          const SizedBox(height: 7),
          MenuLayanan(
            icon: Icons.warning_amber_rounded,
            title: 'Surat Peringatan',
            subtitle: 'Dokumen dan pemberitahuan',
            color: kRed,
            background: kRedSoft,
            onTap: () => bukaHalaman(context, const HalamanSuratPeringatan()),
          ),
          const SizedBox(height: 7),
          MenuLayanan(
            icon: Icons.calendar_month_outlined,
            title: 'Jadwal Kerja',
            subtitle: 'Lihat jadwal dan ajukan perubahan',
            color: kPurple,
            background: kPurpleSoft,
            onTap: () => bukaHalaman(context, const HalamanJadwalKerja()),
          ),
          const SizedBox(height: 20),
          const _KepalaBagian(
            eyebrow: 'KESIAPAN KERJA',
            title: 'Status pemeriksaan',
          ),
          const SizedBox(height: 10),
          const Row(
            children: [
              Expanded(
                child: KartuPemeriksaan(
                  icon: Icons.location_on_outlined,
                  label: 'Lokasi',
                  status: 'Belum diperiksa',
                  color: kMuted,
                  background: kGreySoft,
                ),
              ),
              SizedBox(width: 7),
              Expanded(
                child: KartuPemeriksaan(
                  icon: Icons.person_outline,
                  label: 'Wajah',
                  status: 'Belum diperiksa',
                  color: kMuted,
                  background: kGreySoft,
                ),
              ),
              SizedBox(width: 7),
              Expanded(
                child: KartuPemeriksaan(
                  icon: Icons.signal_cellular_alt,
                  label: 'Internet',
                  status: 'Belum diperiksa',
                  color: kMuted,
                  background: kGreySoft,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _KepalaBeranda extends StatelessWidget {
  const _KepalaBeranda();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: kNavy,
            borderRadius: BorderRadius.circular(12),
          ),
          alignment: Alignment.center,
          child: const Text(
            'K',
            style: TextStyle(
              color: Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(width: 10),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Toko Kopi Khaleed',
                style: TextStyle(
                  color: kNavy,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
              SizedBox(height: 3),
              Text('Portal karyawan', style: TextStyle(fontSize: 10)),
            ],
          ),
        ),
        const CircleAvatar(
          radius: 17,
          backgroundColor: kLightBlue,
          child: Icon(Icons.person_outline, color: kBlue),
        ),
      ],
    );
  }
}

class _TombolAbsensi extends StatelessWidget {
  const _TombolAbsensi();

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => bukaHalaman(context, const HalamanValidasiLokasi()),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: kBlue,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: kBlue.withAlpha(45),
              blurRadius: 12,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: const Row(
          children: [
            Icon(Icons.access_time, color: Colors.white, size: 20),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Absensi',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    'Catat kehadiran masuk',
                    style: TextStyle(color: Colors.white70, fontSize: 10),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: Colors.white70),
          ],
        ),
      ),
    );
  }
}

class _KepalaBagian extends StatelessWidget {
  const _KepalaBagian({
    required this.eyebrow,
    required this.title,
    this.trailing,
  });

  final String eyebrow;
  final String title;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          eyebrow,
          style: const TextStyle(
            color: kBlue,
            fontSize: 9,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.4,
          ),
        ),
        const SizedBox(height: 3),
        Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  color: kNavy,
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            if (trailing != null)
              Text(trailing!, style: const TextStyle(fontSize: 9)),
          ],
        ),
      ],
    );
  }
}

import 'package:flutter/material.dart';

import '../../core/app_colors.dart';
import '../../core/widgets/app_pill.dart';
import '../../core/widgets/page_header.dart';
import 'komponen_profil.dart';

class HalamanProfil extends StatefulWidget {
  const HalamanProfil({super.key});

  @override
  State<HalamanProfil> createState() => _StatusHalamanProfil();
}

class _StatusHalamanProfil extends State<HalamanProfil> {
  bool _notificationsEnabled = true;

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          const PageHeader(
            title: 'Profil Saya',
            subtitle: 'Kelola informasi akun Anda',
            icon: Icons.person_outline,
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 15, 16, 20),
              children: [
                const _KartuProfil(),
                const SizedBox(height: 9),
                const _KartuStatistik(),
                const SizedBox(height: 19),
                BagianProfil(
                  eyebrow: 'INFORMASI AKUN',
                  title: 'Data pribadi',
                  trailing: TextButton(
                    onPressed: () =>
                        _showMessage('Fitur ubah data belum tersedia.'),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 9),
                      minimumSize: const Size(0, 28),
                    ),
                    child: const Text(
                      'Ubah data',
                      style: TextStyle(fontSize: 9),
                    ),
                  ),
                ),
                const SizedBox(height: 7),
                const KelompokInformasi(
                  items: [
                    DataInformasi(
                      Icons.person_outline,
                      'Nama lengkap',
                      'Yahya',
                    ),
                    DataInformasi(
                      Icons.call_outlined,
                      'Nomor telepon',
                      '0812 3456 7890',
                    ),
                    DataInformasi(
                      Icons.mail_outline,
                      'Email',
                      'yahya@khaleed.id',
                    ),
                  ],
                ),
                const SizedBox(height: 17),
                const BagianProfil(
                  eyebrow: 'PENEMPATAN',
                  title: 'Informasi pekerjaan',
                ),
                const SizedBox(height: 7),
                const KelompokInformasi(
                  items: [
                    DataInformasi(Icons.person_outline, 'Posisi', 'Barista'),
                    DataInformasi(
                      Icons.location_on_outlined,
                      'Cabang',
                      'Khaleed Kemang',
                    ),
                    DataInformasi(
                      Icons.calendar_month,
                      'Bergabung sejak',
                      '12 Februari 2024',
                    ),
                  ],
                ),
                const SizedBox(height: 17),
                const BagianProfil(
                  eyebrow: 'PREFERENSI',
                  title: 'Pengaturan akun',
                ),
                const SizedBox(height: 7),
                _KartuPengaturan(
                  notificationsEnabled: _notificationsEnabled,
                  onNotificationsChanged: (value) =>
                      setState(() => _notificationsEnabled = value),
                  onSecurityTap: () =>
                      _showMessage('Pengaturan keamanan akun.'),
                ),
                const SizedBox(height: 17),
                OutlinedButton.icon(
                  onPressed: () => _showMessage('Anda telah keluar dari akun.'),
                  icon: const Icon(Icons.logout, size: 15),
                  label: const Text('Keluar dari Akun'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: kRed,
                    backgroundColor: const Color(0xFFFFF6F5),
                    side: const BorderSide(color: Color(0xFFF1D1CE)),
                    minimumSize: const Size.fromHeight(40),
                    textStyle: const TextStyle(fontSize: 9),
                  ),
                ),
                const SizedBox(height: 12),
                const Center(
                  child: Text(
                    'Toko Kopi Khaleed · Portal Karyawan v1.0',
                    style: TextStyle(color: kMuted, fontSize: 7),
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

class _KartuProfil extends StatelessWidget {
  const _KartuProfil();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF2475B7), Color(0xFF185B92)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(17),
      ),
      child: Row(
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              const CircleAvatar(
                radius: 25,
                backgroundColor: Color(0xFFE3F1FC),
                child: Text(
                  'Y',
                  style: TextStyle(
                    color: kBlue,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Positioned(
                right: -3,
                bottom: -1,
                child: Container(
                  padding: const EdgeInsets.all(3),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.camera_alt, color: kBlue, size: 11),
                ),
              ),
            ],
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Yahya',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                SizedBox(height: 5),
                AppPill(
                  label: 'Barista',
                  color: Color(0x33FFFFFF),
                  textColor: Colors.white,
                  icon: Icons.person_outline,
                ),
                SizedBox(height: 5),
                Text(
                  'ID Pegawai · KHL-2024-018',
                  style: TextStyle(color: Colors.white70, fontSize: 8),
                ),
              ],
            ),
          ),
          const AppPill(
            label: 'Aktif',
            color: kGreenSoft,
            textColor: kGreen,
            icon: Icons.circle,
          ),
        ],
      ),
    );
  }
}

class _KartuStatistik extends StatelessWidget {
  const _KartuStatistik();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 11),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: kBorder),
        borderRadius: BorderRadius.circular(13),
      ),
      child: const Row(
        children: [
          Expanded(
            child: StatistikProfil(value: '2 thn', label: 'Masa kerja'),
          ),
          PemisahStatistik(),
          Expanded(
            child: StatistikProfil(value: '98%', label: 'Kedisiplinan'),
          ),
          PemisahStatistik(),
          Expanded(
            child: StatistikProfil(value: '21', label: 'Hadir bulan ini'),
          ),
        ],
      ),
    );
  }
}

class _KartuPengaturan extends StatelessWidget {
  const _KartuPengaturan({
    required this.notificationsEnabled,
    required this.onNotificationsChanged,
    required this.onSecurityTap,
  });

  final bool notificationsEnabled;
  final ValueChanged<bool> onNotificationsChanged;
  final VoidCallback onSecurityTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: kBorder),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(11, 3, 5, 3),
            child: Row(
              children: [
                const IkonInformasi(Icons.notifications_none),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Notifikasi',
                        style: TextStyle(
                          color: kNavy,
                          fontSize: 9,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      SizedBox(height: 3),
                      Text(
                        'Pengingat jadwal kerja dan status pengajuan',
                        style: TextStyle(fontSize: 8),
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: notificationsEnabled,
                  onChanged: onNotificationsChanged,
                  activeThumbColor: Colors.white,
                  activeTrackColor: kBlue,
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: kBorder),
          InkWell(
            onTap: onSecurityTap,
            child: const Padding(
              padding: EdgeInsets.all(11),
              child: Row(
                children: [
                  IkonInformasi(Icons.verified_user_outlined),
                  SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Keamanan akun',
                          style: TextStyle(
                            color: kNavy,
                            fontSize: 9,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        SizedBox(height: 3),
                        Text(
                          'Kata sandi dan privasi data',
                          style: TextStyle(fontSize: 8),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right, color: kMuted, size: 18),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

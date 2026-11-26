import 'package:flutter/material.dart';

import '../../core/app_colors.dart';
import 'halaman_dashboard_admin.dart';
import 'halaman_data_pegawai.dart';
import 'halaman_pengaturan_admin.dart';
import 'halaman_rekap_absensi.dart';

class NavigasiAdmin extends StatefulWidget {
  const NavigasiAdmin({super.key});

  @override
  State<NavigasiAdmin> createState() => _NavigasiAdminState();
}

class _NavigasiAdminState extends State<NavigasiAdmin> {
  int _index = 0;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: IndexedStack(
      index: _index,
      children: [
        const HalamanDashboardAdmin(),
        HalamanDataPegawai(onKembali: () => setState(() => _index = 0)),
        HalamanRekapAbsensi(onKembali: () => setState(() => _index = 0)),
        HalamanPengaturanAdmin(onKembali: () => setState(() => _index = 0)),
      ],
    ),
    bottomNavigationBar: NavigationBar(
      selectedIndex: _index,
      onDestinationSelected: (i) => setState(() => _index = i),
      backgroundColor: Colors.white,
      indicatorColor: kLightBlue,
      height: 66,
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.home_outlined),
          selectedIcon: Icon(Icons.home, color: kBlue),
          label: 'Dashboard',
        ),
        NavigationDestination(
          icon: Icon(Icons.person_outline),
          selectedIcon: Icon(Icons.person, color: kBlue),
          label: 'Pegawai',
        ),
        NavigationDestination(
          icon: Icon(Icons.description_outlined),
          selectedIcon: Icon(Icons.description, color: kBlue),
          label: 'Laporan',
        ),
        NavigationDestination(
          icon: Icon(Icons.settings_outlined),
          selectedIcon: Icon(Icons.settings, color: kBlue),
          label: 'Pengaturan',
        ),
      ],
    ),
  );
}

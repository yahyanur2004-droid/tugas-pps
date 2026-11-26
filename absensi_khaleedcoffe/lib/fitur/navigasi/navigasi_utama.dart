import 'package:flutter/material.dart';

import '../../core/app_colors.dart';
import '../beranda/halaman_beranda.dart';
import '../data/halaman_data.dart';

class NavigasiUtama extends StatefulWidget {
  const NavigasiUtama({super.key});

  @override
  State<NavigasiUtama> createState() => _StatusNavigasiUtama();
}

class _StatusNavigasiUtama extends State<NavigasiUtama> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      const HalamanBeranda(),
      const HalamanData(
        route: 'absensi',
        title: 'Riwayat Kehadiran',
        icon: Icons.history,
      ),
      const HalamanData(
        route: 'profil',
        title: 'Profil Saya',
        icon: Icons.person_outline,
      ),
    ];

    return Scaffold(
      body: IndexedStack(index: _selectedIndex, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) =>
            setState(() => _selectedIndex = index),
        backgroundColor: Colors.white,
        indicatorColor: kLightBlue,
        height: 66,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home, color: kBlue),
            label: 'Beranda',
          ),
          NavigationDestination(
            icon: Icon(Icons.history),
            selectedIcon: Icon(Icons.history, color: kBlue),
            label: 'Riwayat',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person, color: kBlue),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}

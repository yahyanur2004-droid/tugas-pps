import 'package:flutter/material.dart';

import 'core/app_colors.dart';
import 'core/api.dart';
import 'fitur/admin/navigasi_admin.dart';
import 'fitur/login/halaman_login.dart';
import 'fitur/navigasi/navigasi_utama.dart';

class AplikasiAbsensiKhaleed extends StatelessWidget {
  const AplikasiAbsensiKhaleed({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Portal Karyawan Khaleed',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: kBackground,
        colorScheme: ColorScheme.fromSeed(
          seedColor: kBlue,
          primary: kBlue,
          surface: kBackground,
        ),
        fontFamily: 'Roboto',
        textTheme: const TextTheme(
          bodyMedium: TextStyle(color: kNavy, fontSize: 13),
          bodySmall: TextStyle(color: kMuted, fontSize: 11),
          titleMedium: TextStyle(
            color: kNavy,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      home: ListenableBuilder(
        listenable: Api.instance,
        builder: (context, _) => !Api.instance.masuk
            ? const HalamanLogin()
            : Api.instance.admin
            ? const NavigasiAdmin()
            : const NavigasiUtama(),
      ),
    );
  }
}

import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/app_colors.dart';
import '../../../core/widgets/app_pill.dart';

class KartuWaktuKerja extends StatefulWidget {
  const KartuWaktuKerja({super.key});

  @override
  State<KartuWaktuKerja> createState() => _StatusKartuWaktuKerja();
}

class _StatusKartuWaktuKerja extends State<KartuWaktuKerja> {
  static const _weekdays = [
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu',
  ];
  static const _months = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  late DateTime _now = _currentWibTime();
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(() => _now = _currentWibTime());
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String get _formattedDate {
    final weekday = _weekdays[_now.weekday - 1];
    final month = _months[_now.month - 1];
    return '$weekday, ${_now.day} $month ${_now.year}';
  }

  String get _formattedTime {
    final hour = _now.hour.toString().padLeft(2, '0');
    final minute = _now.minute.toString().padLeft(2, '0');
    final second = _now.second.toString().padLeft(2, '0');
    return '$hour:$minute:$second';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 176,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF36ACD6), Color(0xFF1680B4)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(19),
        boxShadow: [
          BoxShadow(
            color: kBlue.withAlpha(50),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -24,
            top: -34,
            child: Container(
              width: 116,
              height: 116,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white.withAlpha(30)),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        _formattedDate,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 10,
                        ),
                      ),
                    ),
                    AppPill(
                      label: 'GMT+7',
                      color: Colors.white.withAlpha(45),
                      textColor: Colors.white,
                    ),
                  ],
                ),
                const SizedBox(height: 1),
                Text(
                  _formattedTime,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 34,
                    fontWeight: FontWeight.w300,
                    letterSpacing: 1,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withAlpha(220),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.calendar_today, size: 11, color: kBlue),
                      SizedBox(width: 5),
                      Text(
                        'Jadwal Kerja Saya   •   08:00 – 16:00',
                        style: TextStyle(
                          color: kBlue,
                          fontSize: 9,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                const Row(
                  children: [
                    Expanded(
                      child: _InformasiWaktu(label: 'MASUK', value: '--:--'),
                    ),
                    SizedBox(
                      height: 22,
                      child: VerticalDivider(color: Colors.white38, width: 16),
                    ),
                    Expanded(
                      child: _InformasiWaktu(label: 'PULANG', value: '16:00'),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                const Row(
                  children: [
                    Icon(
                      Icons.location_on_outlined,
                      size: 11,
                      color: Colors.white70,
                    ),
                    SizedBox(width: 4),
                    Text(
                      'Khaleed Kemang',
                      style: TextStyle(color: Colors.white70, fontSize: 9),
                    ),
                    Spacer(),
                    AppPill(
                      label: 'Belum absensi',
                      color: Color(0xFFFFE6B7),
                      textColor: Color(0xFF97640A),
                      icon: Icons.circle,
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

DateTime _currentWibTime() =>
    DateTime.now().toUtc().add(const Duration(hours: 7));

class _InformasiWaktu extends StatelessWidget {
  const _InformasiWaktu({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(label, style: const TextStyle(color: Colors.white70, fontSize: 9)),
        const SizedBox(width: 6),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

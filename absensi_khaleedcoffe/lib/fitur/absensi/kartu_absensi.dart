import 'package:flutter/material.dart';

import '../../core/app_colors.dart';
import '../../core/widgets/app_pill.dart';
import 'data_absensi.dart';

class KartuAbsensi extends StatelessWidget {
  const KartuAbsensi({super.key, required this.record});

  final DataAbsensi record;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(9),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: kBorder),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 44,
            decoration: BoxDecoration(
              color: record.background,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  record.day,
                  style: TextStyle(
                    color: record.color,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  record.weekday,
                  style: TextStyle(
                    color: record.color,
                    fontSize: 7,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      record.status,
                      style: const TextStyle(
                        color: kNavy,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 5),
                    AppPill(
                      label: record.tag,
                      color: record.background,
                      textColor: record.color,
                      icon: Icons.circle,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(record.note, style: const TextStyle(fontSize: 8)),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                record.time,
                style: const TextStyle(
                  color: kNavy,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 3),
              const Text('Pulang 16:00', style: TextStyle(fontSize: 7)),
            ],
          ),
        ],
      ),
    );
  }
}

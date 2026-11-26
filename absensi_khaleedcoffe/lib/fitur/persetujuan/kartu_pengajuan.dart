import 'package:flutter/material.dart';

import '../../core/app_colors.dart';
import '../../core/widgets/app_pill.dart';
import 'data_pengajuan.dart';

class KartuPengajuan extends StatelessWidget {
  const KartuPengajuan({super.key, required this.request});

  final DataPengajuan request;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: kBorder),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: request.background,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(request.icon, color: request.color, size: 20),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppPill(
                  label: request.status,
                  color: request.background,
                  textColor: request.color,
                  icon: Icons.circle,
                ),
                const SizedBox(height: 5),
                Text(
                  request.title,
                  style: const TextStyle(
                    color: kNavy,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 3),
                Text(request.detail, style: const TextStyle(fontSize: 9)),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: kMuted, size: 20),
        ],
      ),
    );
  }
}

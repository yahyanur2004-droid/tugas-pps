import 'package:flutter/material.dart';

import '../../../core/app_colors.dart';

class KartuPemeriksaan extends StatelessWidget {
  const KartuPemeriksaan({
    super.key,
    required this.icon,
    required this.label,
    required this.status,
    required this.color,
    required this.background,
  });

  final IconData icon;
  final String label;
  final String status;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: kBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 10,
            backgroundColor: background,
            child: Icon(icon, size: 12, color: color),
          ),
          const SizedBox(height: 5),
          Text(label, style: const TextStyle(fontSize: 8, color: kMuted)),
          const SizedBox(height: 3),
          Text(
            status,
            style: TextStyle(
              color: color == kGreen ? kGreen : kNavy,
              fontSize: 8,
              fontWeight: FontWeight.w600,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

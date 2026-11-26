import 'package:flutter/material.dart';

import '../app_colors.dart';

class CountCard extends StatelessWidget {
  const CountCard({
    super.key,
    required this.icon,
    required this.count,
    required this.label,
    required this.color,
    required this.background,
  });

  final IconData icon;
  final String count;
  final String label;
  final Color color;
  final Color background;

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
          CircleAvatar(
            radius: 14,
            backgroundColor: background,
            child: Icon(icon, color: color, size: 15),
          ),
          const SizedBox(width: 7),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                count,
                style: const TextStyle(
                  color: kNavy,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(label, style: const TextStyle(fontSize: 8)),
            ],
          ),
        ],
      ),
    );
  }
}

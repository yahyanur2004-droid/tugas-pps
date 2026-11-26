import 'package:flutter/material.dart';

import '../../core/app_colors.dart';

class BagianProfil extends StatelessWidget {
  const BagianProfil({
    super.key,
    required this.eyebrow,
    required this.title,
    this.trailing,
  });

  final String eyebrow;
  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          eyebrow,
          style: const TextStyle(
            color: kBlue,
            fontSize: 8,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.5,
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
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            ?trailing,
          ],
        ),
      ],
    );
  }
}

class DataInformasi {
  const DataInformasi(this.icon, this.label, this.value);

  final IconData icon;
  final String label;
  final String value;
}

class KelompokInformasi extends StatelessWidget {
  const KelompokInformasi({super.key, required this.items});

  final List<DataInformasi> items;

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
          for (var index = 0; index < items.length; index++) ...[
            Padding(
              padding: const EdgeInsets.all(9),
              child: Row(
                children: [
                  IkonInformasi(items[index].icon),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          items[index].label,
                          style: const TextStyle(fontSize: 8),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          items[index].value,
                          style: const TextStyle(
                            color: kNavy,
                            fontSize: 9,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (index < items.length - 1)
              const Divider(height: 1, color: kBorder),
          ],
        ],
      ),
    );
  }
}

class IkonInformasi extends StatelessWidget {
  const IkonInformasi(this.icon, {super.key});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        color: kLightBlue,
        borderRadius: BorderRadius.circular(9),
      ),
      child: Icon(icon, color: kBlue, size: 15),
    );
  }
}

class StatistikProfil extends StatelessWidget {
  const StatistikProfil({super.key, required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            color: kNavy,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 3),
        Text(label, style: const TextStyle(fontSize: 7)),
      ],
    );
  }
}

class PemisahStatistik extends StatelessWidget {
  const PemisahStatistik({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(width: 1, height: 25, color: kBorder);
  }
}

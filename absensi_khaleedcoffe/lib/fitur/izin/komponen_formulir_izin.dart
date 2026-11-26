import 'package:flutter/material.dart';

import '../../core/app_colors.dart';

InputDecoration dekorasiMasukanIzin({String? hint}) {
  return InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(color: kMuted, fontSize: 10),
    filled: true,
    fillColor: Colors.white,
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: kBorder),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: kBorder),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: kBlue),
    ),
    errorStyle: const TextStyle(fontSize: 9),
  );
}

class LabelFormulir extends StatelessWidget {
  const LabelFormulir(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: kNavy,
        fontSize: 10,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}

class KolomTanggal extends StatelessWidget {
  const KolomTanggal({super.key, required this.value, required this.onTap});

  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: kBorder),
          borderRadius: BorderRadius.circular(12),
        ),
        alignment: Alignment.centerLeft,
        child: Row(
          children: [
            Expanded(
              child: Text(
                value,
                style: const TextStyle(color: kNavy, fontSize: 10),
              ),
            ),
            const Icon(Icons.calendar_today, size: 14, color: kMuted),
          ],
        ),
      ),
    );
  }
}

class KartuSisaCuti extends StatelessWidget {
  const KartuSisaCuti({
    super.key,
    required this.sisa,
    required this.total,
    required this.tahun,
  });

  final double sisa;
  final double total;
  final int tahun;

  static const _caption = Color(0xFFAC7442);

  static String _hari(double value) =>
      value == value.roundToDouble() ? '${value.round()}' : '$value';

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFFF6E9), Color(0xFFFFF0DC)],
        ),
        border: Border.all(color: const Color(0xFFF4D9B6)),
        borderRadius: BorderRadius.circular(17),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: kOrange,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: kOrange.withAlpha(45),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: const Icon(Icons.calendar_month, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'SISA CUTI TAHUNAN',
                  style: TextStyle(
                    color: _caption,
                    fontSize: 8,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${_hari(sisa)} hari',
                  style: const TextStyle(
                    color: kNavy,
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Dari total ${_hari(total)} hari pada tahun $tahun',
                  style: const TextStyle(color: _caption, fontSize: 8),
                ),
              ],
            ),
          ),
          Container(
            width: 54,
            height: 5,
            decoration: BoxDecoration(
              color: const Color(0xFFF4D9B6),
              borderRadius: BorderRadius.circular(5),
            ),
            alignment: Alignment.centerLeft,
            child: Container(
              width: total <= 0 ? 0 : 54 * (sisa / total).clamp(0.0, 1.0),
              decoration: BoxDecoration(
                color: kOrange,
                borderRadius: BorderRadius.circular(5),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

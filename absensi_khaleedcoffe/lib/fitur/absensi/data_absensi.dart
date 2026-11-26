import 'package:flutter/material.dart';

class DataAbsensi {
  const DataAbsensi({
    required this.day,
    required this.weekday,
    required this.status,
    required this.tag,
    required this.note,
    required this.time,
    required this.color,
    required this.background,
  });

  final String day;
  final String weekday;
  final String status;
  final String tag;
  final String note;
  final String time;
  final Color color;
  final Color background;
}

const contohDataAbsensi = <DataAbsensi>[];

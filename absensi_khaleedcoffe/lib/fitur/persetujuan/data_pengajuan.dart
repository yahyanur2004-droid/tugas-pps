import 'package:flutter/material.dart';

class DataPengajuan {
  const DataPengajuan(
    this.title,
    this.detail,
    this.status,
    this.color,
    this.background,
    this.icon,
  );

  final String title;
  final String detail;
  final String status;
  final Color color;
  final Color background;
  final IconData icon;
}

const contohDataPengajuan = <DataPengajuan>[];

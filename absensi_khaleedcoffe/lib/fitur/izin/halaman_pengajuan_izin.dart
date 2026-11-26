import 'package:flutter/material.dart';

import '../../core/app_colors.dart';
import '../../core/api.dart';
import '../../core/widgets/page_header.dart';
import '../../core/widgets/page_section_title.dart';
import 'komponen_formulir_izin.dart';

class HalamanPengajuanIzin extends StatefulWidget {
  const HalamanPengajuanIzin({super.key});

  @override
  State<HalamanPengajuanIzin> createState() => _StatusHalamanPengajuanIzin();
}

class _StatusHalamanPengajuanIzin extends State<HalamanPengajuanIzin> {
  final _formKey = GlobalKey<FormState>();
  final _reasonController = TextEditingController();
  String _leaveType = 'Izin keperluan pribadi';
  DateTime? _startDate;
  DateTime? _endDate;
  bool _sending = false;
  double _sisaCuti = 12;
  double _totalCuti = 12;
  int _tahunCuti = DateTime.now().year;

  @override
  void initState() {
    super.initState();
    _muatSisaCuti();
  }

  Future<void> _muatSisaCuti() async {
    try {
      final data =
          (await Api.instance.request('sisa_cuti'))['data']
              as Map<String, dynamic>;
      if (!mounted) return;
      setState(() {
        _sisaCuti = (data['sisa'] as num).toDouble();
        _totalCuti = (data['total'] as num).toDouble();
        _tahunCuti = (data['tahun'] as num).toInt();
      });
    } on Object {
      // Kartu tetap memakai nilai bawaan bila data cuti gagal dimuat.
    }
  }

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _selectDate({required bool isStart}) async {
    final selected = await showDatePicker(
      context: context,
      initialDate: isStart
          ? (_startDate ?? DateTime.now())
          : (_endDate ?? _startDate ?? DateTime.now()),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (selected == null) return;
    setState(() {
      if (isStart) {
        _startDate = selected;
        if (_endDate != null && _endDate!.isBefore(selected)) {
          _endDate = selected;
        }
      } else {
        _endDate = selected;
      }
    });
  }

  String _formatDate(DateTime? date) {
    if (date == null) return '';
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day/$month/${date.year}';
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_startDate == null || _endDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilih tanggal mulai dan selesai.')),
      );
      return;
    }
    if (_endDate!.isBefore(_startDate!)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tanggal selesai tidak boleh sebelum tanggal mulai.'),
        ),
      );
      return;
    }
    String isoDate(DateTime date) =>
        '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    setState(() => _sending = true);
    try {
      await Api.instance.request(
        'izin',
        data: {
          'jenis': _leaveType,
          'tanggal_mulai': isoDate(_startDate!),
          'tanggal_selesai': isoDate(_endDate!),
          'alasan': _reasonController.text.trim(),
        },
      );
      if (!mounted) return;
      _reasonController.clear();
      setState(() {
        _startDate = null;
        _endDate = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pengajuan izin berhasil dikirim.')),
      );
      _muatSisaCuti();
    } on ApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.message)));
        if (!Api.instance.masuk) {
          Navigator.of(context).popUntil((route) => route.isFirst);
        }
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          const PageHeader(
            title: 'Izin Tidak Masuk',
            subtitle: 'Ajukan izin atau cuti kerja',
            icon: Icons.login,
          ),
          Expanded(
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 24),
                children: [
                  KartuSisaCuti(
                    sisa: _sisaCuti,
                    total: _totalCuti,
                    tahun: _tahunCuti,
                  ),
                  const SizedBox(height: 21),
                  const PageSectionTitle(
                    eyebrow: 'FORMULIR PENGAJUAN',
                    title: 'Ajukan izin',
                    subtitle: 'Semua data wajib diisi',
                  ),
                  const SizedBox(height: 17),
                  const LabelFormulir('Jenis izin'),
                  const SizedBox(height: 7),
                  DropdownButtonFormField<String>(
                    initialValue: _leaveType,
                    decoration: dekorasiMasukanIzin(),
                    items: const [
                      DropdownMenuItem(
                        value: 'Izin keperluan pribadi',
                        child: Text('Izin keperluan pribadi'),
                      ),
                      DropdownMenuItem(
                        value: 'Cuti tahunan',
                        child: Text('Cuti tahunan'),
                      ),
                      DropdownMenuItem(
                        value: 'Izin sakit',
                        child: Text('Izin sakit'),
                      ),
                    ],
                    onChanged: (value) {
                      if (value != null) setState(() => _leaveType = value);
                    },
                  ),
                  const SizedBox(height: 13),
                  const Row(
                    children: [
                      Expanded(child: LabelFormulir('Tanggal mulai')),
                      SizedBox(width: 10),
                      Expanded(child: LabelFormulir('Tanggal selesai')),
                    ],
                  ),
                  const SizedBox(height: 7),
                  Row(
                    children: [
                      Expanded(
                        child: KolomTanggal(
                          value: _formatDate(_startDate),
                          onTap: () => _selectDate(isStart: true),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: KolomTanggal(
                          value: _formatDate(_endDate),
                          onTap: () => _selectDate(isStart: false),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 13),
                  const LabelFormulir('Alasan tidak masuk'),
                  const SizedBox(height: 7),
                  TextFormField(
                    controller: _reasonController,
                    maxLength: 250,
                    maxLines: 4,
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Alasan wajib diisi'
                        : null,
                    decoration:
                        dekorasiMasukanIzin(
                          hint:
                              'Tuliskan alasan pengajuan secara singkat dan jelas...',
                        ).copyWith(
                          counterStyle: const TextStyle(
                            fontSize: 8,
                            color: kMuted,
                          ),
                          alignLabelWithHint: true,
                        ),
                  ),
                  const SizedBox(height: 1),
                  const _TombolLampiran(),
                  const SizedBox(height: 11),
                  const _PemberitahuanPenerusan(),
                  const SizedBox(height: 13),
                  FilledButton(
                    onPressed: _sending ? null : _submit,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      backgroundColor: kBlue,
                      elevation: 5,
                      shadowColor: kBlue.withAlpha(60),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(13),
                      ),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.description_outlined, size: 18),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Kirim Pengajuan',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Icon(Icons.chevron_right),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TombolLampiran extends StatelessWidget {
  const _TombolLampiran();

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lampiran dokumen belum tersedia.')),
      ),
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        side: const BorderSide(color: Color(0xFFB7D2E8)),
        backgroundColor: const Color(0xFFF3F8FC),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
      ),
      child: const Row(
        children: [
          Icon(Icons.description_outlined, color: kBlue),
          SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Lampirkan dokumen',
                  style: TextStyle(
                    color: kNavy,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  'PDF, JPG, atau PNG · Maks. 5 MB',
                  style: TextStyle(fontSize: 8),
                ),
              ],
            ),
          ),
          Text(
            'Pilih file',
            style: TextStyle(
              color: kBlue,
              fontSize: 9,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _PemberitahuanPenerusan extends StatelessWidget {
  const _PemberitahuanPenerusan();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: kLightBlue,
        borderRadius: BorderRadius.circular(11),
      ),
      child: const Row(
        children: [
          Icon(Icons.shield_outlined, color: kBlue, size: 15),
          SizedBox(width: 7),
          Expanded(
            child: Text(
              'Pengajuan akan diteruskan kepada supervisor untuk diperiksa.',
              style: TextStyle(fontSize: 8),
            ),
          ),
        ],
      ),
    );
  }
}

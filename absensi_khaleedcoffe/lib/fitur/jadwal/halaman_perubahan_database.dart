import 'package:flutter/material.dart';

import '../../core/api.dart';

class HalamanPerubahanDatabase extends StatefulWidget {
  const HalamanPerubahanDatabase({super.key, required this.jadwal});
  final List<Map<String, dynamic>> jadwal;

  @override
  State<HalamanPerubahanDatabase> createState() =>
      _HalamanPerubahanDatabaseState();
}

class _HalamanPerubahanDatabaseState extends State<HalamanPerubahanDatabase> {
  final _alasan = TextEditingController();
  late final Future<Map<String, dynamic>> _giliran = Api.instance.request(
    'giliran',
  );
  int? _jadwalId;
  int? _giliranId;
  bool _sending = false;

  @override
  void dispose() {
    _alasan.dispose();
    super.dispose();
  }

  int? _id(dynamic value) => int.tryParse(value.toString());

  Future<void> _submit() async {
    if (_jadwalId == null ||
        _giliranId == null ||
        _alasan.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pilih jadwal dan giliran serta isi alasan.'),
        ),
      );
      return;
    }
    setState(() => _sending = true);
    try {
      await Api.instance.request(
        'perubahan_jadwal',
        data: {
          'jadwal_kerja_id': _jadwalId,
          'giliran_pengganti_id': _giliranId,
          'alasan': _alasan.text.trim(),
        },
      );
      if (mounted) Navigator.of(context).pop(true);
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
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Ubah Giliran Kerja')),
    body: FutureBuilder<Map<String, dynamic>>(
      future: _giliran,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(child: Text('Gagal memuat giliran: ${snapshot.error}'));
        }
        final data = snapshot.data?['data'];
        if (data is! List ||
            data.any(
              (item) =>
                  item is! Map<String, dynamic> || _id(item['id']) == null,
            )) {
          return const Center(child: Text('Respons giliran tidak valid.'));
        }
        final shifts = data.cast<Map<String, dynamic>>();
        final schedules = widget.jadwal
            .where((item) => item['nama'] != null && _id(item['id']) != null)
            .toList();
        if (shifts.isEmpty || schedules.isEmpty) {
          return const Center(
            child: Text('Jadwal kerja atau giliran belum tersedia.'),
          );
        }
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            DropdownButtonFormField<int>(
              initialValue: _jadwalId,
              decoration: const InputDecoration(labelText: 'Jadwal kerja'),
              items: [
                for (final item in schedules)
                  DropdownMenuItem(
                    value: _id(item['id']),
                    child: Text('${item['tanggal']} · ${item['nama']}'),
                  ),
              ],
              onChanged: _sending
                  ? null
                  : (value) => setState(() => _jadwalId = value),
            ),
            DropdownButtonFormField<int>(
              initialValue: _giliranId,
              decoration: const InputDecoration(labelText: 'Giliran pengganti'),
              items: [
                for (final item in shifts)
                  DropdownMenuItem(
                    value: _id(item['id']),
                    child: Text(
                      '${item['nama']} · ${item['jam_mulai']} - ${item['jam_selesai']}',
                    ),
                  ),
              ],
              onChanged: _sending
                  ? null
                  : (value) => setState(() => _giliranId = value),
            ),
            TextField(
              controller: _alasan,
              maxLength: 250,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Alasan perubahan'),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _sending ? null : _submit,
              child: const Text('Kirim Permintaan'),
            ),
          ],
        );
      },
    ),
  );
}

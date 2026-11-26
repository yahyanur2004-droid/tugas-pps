import 'package:flutter/material.dart';

import '../../core/api.dart';
import '../../core/widgets/page_header.dart';
import '../jadwal/halaman_perubahan_database.dart';

class HalamanData extends StatefulWidget {
  const HalamanData({
    super.key,
    required this.route,
    required this.title,
    required this.icon,
  });

  final String route;
  final String title;
  final IconData icon;

  @override
  State<HalamanData> createState() => _HalamanDataState();
}

class _HalamanDataState extends State<HalamanData> {
  late Future<Map<String, dynamic>> _future = Api.instance.request(
    widget.route,
  );

  void _reload() =>
      setState(() => _future = Api.instance.request(widget.route));

  Future<void> _logout() async {
    try {
      await Api.instance.logout();
    } on ApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.message)));
      }
    }
  }

  String _value(Map<String, dynamic> item, String key) {
    final value = item[key];
    return value == null || value.toString().isEmpty ? '-' : value.toString();
  }

  Widget _item(Map<String, dynamic> item) {
    switch (widget.route) {
      case 'profil':
        return Card(
          child: Column(
            children: [
              for (final (label, key) in [
                ('Nomor pegawai', 'nomor_pegawai'),
                ('Nama', 'nama'),
                ('Email', 'email'),
                ('Telepon', 'nomor_telepon'),
                ('Posisi', 'posisi'),
                ('Cabang', 'cabang'),
                ('Bergabung', 'tanggal_bergabung'),
              ])
                ListTile(title: Text(label), subtitle: Text(_value(item, key))),
            ],
          ),
        );
      case 'absensi':
        return Card(
          child: ListTile(
            title: Text(
              '${_value(item, 'tanggal')} · ${_value(item, 'status')}',
            ),
            subtitle: Text(
              'Masuk: ${_value(item, 'waktu_masuk')}\nPulang: ${_value(item, 'waktu_pulang')}\n${_value(item, 'catatan')}',
            ),
            isThreeLine: true,
          ),
        );
      case 'jadwal':
        return Card(
          child: ListTile(
            title: Text(
              '${_value(item, 'tanggal')} · ${item['nama'] ?? 'Libur'}',
            ),
            subtitle: Text(
              '${_value(item, 'jam_mulai')} - ${_value(item, 'jam_selesai')} · ${_value(item, 'cabang')}',
            ),
          ),
        );
      case 'pengajuan':
        return Card(
          child: ListTile(
            title: Text('${_value(item, 'jenis')} · ${_value(item, 'status')}'),
            subtitle: Text(
              '${_value(item, 'tanggal')} · ${_value(item, 'detail')}',
            ),
          ),
        );
      case 'peringatan':
        return Card(
          child: ListTile(
            title: Text(_value(item, 'judul')),
            subtitle: Text(
              '${_value(item, 'nomor_surat')} · ${_value(item, 'tanggal_terbit')}\n${_value(item, 'keterangan')}',
            ),
          ),
        );
      case 'admin_pegawai':
        return Card(
          child: ListTile(
            title: Text(_value(item, 'nama')),
            subtitle: Text(
              '${_value(item, 'nomor_pegawai')} · ${_value(item, 'posisi')}\n${_value(item, 'cabang')} · ${_value(item, 'nomor_telepon')}',
            ),
            isThreeLine: true,
          ),
        );
      case 'admin_absensi':
        return Card(
          child: ListTile(
            title: Text('${_value(item, 'nama')} · ${_value(item, 'status')}'),
            subtitle: Text(
              '${_value(item, 'tanggal')}\nMasuk: ${_value(item, 'waktu_masuk')} · Pulang: ${_value(item, 'waktu_pulang')}',
            ),
            isThreeLine: true,
          ),
        );
      case 'admin_jadwal':
        return Card(
          child: ListTile(
            title: Text(
              '${_value(item, 'nama')} · ${item['giliran'] ?? 'Libur'}',
            ),
            subtitle: Text(
              '${_value(item, 'tanggal')} · ${_value(item, 'jam_mulai')} - ${_value(item, 'jam_selesai')}',
            ),
          ),
        );
      case 'admin_peringatan':
        return Card(
          child: ListTile(
            title: Text('${_value(item, 'nama')} · ${_value(item, 'judul')}'),
            subtitle: Text(
              '${_value(item, 'nomor_surat')} · ${_value(item, 'tanggal_terbit')}\n${_value(item, 'keterangan')}',
            ),
            isThreeLine: true,
          ),
        );
      default:
        return const Text('Jenis data tidak didukung.');
    }
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Column(
      children: [
        PageHeader(
          title: widget.title,
          subtitle: 'Data karyawan',
          icon: widget.icon,
        ),
        Expanded(
          child: FutureBuilder<Map<String, dynamic>>(
            future: _future,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Gagal memuat data: ${snapshot.error}',
                        textAlign: TextAlign.center,
                      ),
                      TextButton(
                        onPressed: _reload,
                        child: const Text('Coba lagi'),
                      ),
                      if (!Api.instance.masuk)
                        TextButton(
                          onPressed: () => Navigator.of(
                            context,
                          ).popUntil((route) => route.isFirst),
                          child: const Text('Kembali ke login'),
                        ),
                    ],
                  ),
                );
              }
              final data = snapshot.data?['data'];
              final List<dynamic> items;
              if (data is List) {
                items = data;
              } else if (data is Map<String, dynamic>) {
                items = [data];
              } else {
                return const Center(
                  child: Text('Respons data server tidak valid.'),
                );
              }
              if (items.any((item) => item is! Map<String, dynamic>)) {
                return const Center(
                  child: Text('Respons data server tidak valid.'),
                );
              }
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (items.isEmpty)
                    const Text('Belum ada data.')
                  else
                    for (final item in items)
                      _item(item as Map<String, dynamic>),
                  if (widget.route == 'jadwal')
                    FilledButton(
                      onPressed: () async {
                        final sent = await Navigator.of(context).push<bool>(
                          MaterialPageRoute(
                            builder: (_) => HalamanPerubahanDatabase(
                              jadwal: items.cast<Map<String, dynamic>>(),
                            ),
                          ),
                        );
                        if (sent == true && context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Pengajuan perubahan jadwal berhasil dikirim.',
                              ),
                            ),
                          );
                        }
                      },
                      child: const Text('Ubah Giliran Kerja'),
                    ),
                  if (widget.route == 'profil')
                    OutlinedButton.icon(
                      onPressed: _logout,
                      icon: const Icon(Icons.logout),
                      label: const Text('Keluar dari Akun'),
                    ),
                  TextButton(
                    onPressed: _reload,
                    child: const Text('Muat ulang'),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    ),
  );
}

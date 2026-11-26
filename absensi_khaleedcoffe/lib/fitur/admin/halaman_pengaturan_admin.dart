import 'package:flutter/material.dart';

import '../../core/api.dart';
import '../../core/app_colors.dart';

const _ungu = Color(0xFF6A56B5);
const _unguMuda = Color(0xFFEDE9F8);

class HalamanPengaturanAdmin extends StatefulWidget {
  const HalamanPengaturanAdmin({super.key, this.onKembali});

  final VoidCallback? onKembali;

  @override
  State<HalamanPengaturanAdmin> createState() => _HalamanPengaturanAdminState();
}

class _HalamanPengaturanAdminState extends State<HalamanPengaturanAdmin> {
  List<Map<String, dynamic>> _jam = [];
  int _radius = 100;
  bool _notifikasi = true;
  List<String> _izin = [];
  bool _memuat = true;
  String? _galat;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  void _pesan(String teks) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(teks)));

  Future<void> _muat() async {
    setState(() {
      _memuat = true;
      _galat = null;
    });
    try {
      final r = await Api.instance.request('admin_pengaturan');
      final d = r['data'] as Map<String, dynamic>;
      if (!mounted) return;
      setState(() {
        _jam = (d['jam'] as List).whereType<Map<String, dynamic>>().toList();
        _radius = (d['radius'] as num).toInt();
        _notifikasi = d['notifikasi'] == true;
        _izin = (d['izin'] as List).map((e) => '$e').toList();
        _memuat = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _galat = e.message;
        _memuat = false;
      });
    }
  }

  Future<void> _ubahNotifikasi(bool nilai) async {
    final lama = _notifikasi;
    setState(() => _notifikasi = nilai);
    try {
      await Api.instance.request(
        'admin_pengaturan_notifikasi',
        data: {'aktif': nilai},
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _notifikasi = lama);
      _pesan(e.message);
    }
  }

  Future<void> _keluar() async {
    try {
      await Api.instance.logout();
    } on ApiException catch (e) {
      if (mounted) _pesan(e.message);
    }
  }

  Future<void> _dialog(Widget Function(BuildContext) isi) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => isi(ctx),
    );
    if (ok == true) _muat();
  }

  Widget _baris(
    IconData ikon,
    String judul,
    String sub, {
    VoidCallback? ketuk,
    Widget? akhir,
  }) => InkWell(
    onTap: ketuk,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: _unguMuda,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(ikon, color: _ungu, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  judul,
                  style: const TextStyle(
                    color: kNavy,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(sub, style: const TextStyle(color: kMuted, fontSize: 10)),
              ],
            ),
          ),
          akhir ?? const Icon(Icons.chevron_right, color: kMuted),
        ],
      ),
    ),
  );

  Widget _kartu(List<Widget> anak) => Container(
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: kBorder),
    ),
    clipBehavior: Clip.antiAlias,
    child: Column(
      children: [
        for (var i = 0; i < anak.length; i++) ...[
          if (i > 0) const Divider(height: 1, color: kBorder),
          anak[i],
        ],
      ],
    ),
  );

  Widget _judulBagian(String teks) => Padding(
    padding: const EdgeInsets.only(top: 18, bottom: 10),
    child: Text(
      teks,
      style: const TextStyle(
        color: kNavy,
        fontSize: 15,
        fontWeight: FontWeight.w700,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBackground,
      body: SafeArea(
        child: Column(
          children: [
            Container(
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
              child: Row(
                children: [
                  InkWell(
                    onTap:
                        widget.onKembali ?? () => Navigator.maybePop(context),
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: kBorder),
                      ),
                      child: const Icon(Icons.chevron_left, color: kNavy),
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Pengaturan Admin',
                          style: TextStyle(
                            color: kNavy,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          'Konfigurasi cabang dan akun',
                          style: TextStyle(color: kMuted, fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: _unguMuda,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(Icons.person_outline, color: _ungu),
                  ),
                ],
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _muat,
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    const Text(
                      'KONFIGURASI',
                      style: TextStyle(
                        color: kBlue,
                        fontSize: 10,
                        letterSpacing: 1.4,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Pengaturan Admin',
                      style: TextStyle(color: kNavy, fontSize: 26),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Kelola informasi cabang dan preferensi sistem.',
                      style: TextStyle(color: kMuted, fontSize: 12),
                    ),
                    if (_memuat)
                      const Padding(
                        padding: EdgeInsets.all(40),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (_galat != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 24),
                        child: Center(
                          child: Column(
                            children: [
                              Text(_galat!, textAlign: TextAlign.center),
                              TextButton(
                                onPressed: _muat,
                                child: const Text('Coba lagi'),
                              ),
                            ],
                          ),
                        ),
                      )
                    else ...[
                      _judulBagian('Operasional'),
                      _kartu([
                        _baris(
                          Icons.schedule,
                          'Jam operasional',
                          '${_jam.length} jadwal · dapat ditambah dan diedit',
                          ketuk: () =>
                              _dialog((_) => _DialogJamOperasional(jam: _jam)),
                        ),
                        _baris(
                          Icons.location_on_outlined,
                          'Radius absensi',
                          '$_radius meter dari lokasi cabang',
                          ketuk: () =>
                              _dialog((_) => _DialogRadius(radius: _radius)),
                        ),
                        _baris(
                          Icons.notifications_none,
                          'Notifikasi admin',
                          'Pengajuan dan keterlambatan',
                          akhir: Switch(
                            value: _notifikasi,
                            onChanged: _ubahNotifikasi,
                            activeThumbColor: Colors.white,
                            activeTrackColor: kBlue,
                          ),
                        ),
                      ]),
                      _judulBagian('Keamanan'),
                      _kartu([
                        _baris(
                          Icons.verified_user_outlined,
                          'Hak akses admin',
                          '${_izin.length} izin aktif',
                          ketuk: () =>
                              _dialog((_) => _DialogHakAkses(aktif: _izin)),
                        ),
                        _baris(
                          Icons.lock_outline,
                          'Ubah kata sandi',
                          'Perbarui keamanan akun admin',
                          ketuk: () => _dialog((_) => const _DialogSandi()),
                        ),
                      ]),
                      const SizedBox(height: 22),
                      InkWell(
                        onTap: _keluar,
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          decoration: BoxDecoration(
                            color: kRedSoft,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: kBorder),
                          ),
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.logout, color: kRed, size: 18),
                              SizedBox(width: 8),
                              Text(
                                'Keluar dari Menu Admin',
                                style: TextStyle(
                                  color: kRed,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Kerangka extends StatelessWidget {
  const _Kerangka({required this.judul, required this.anak});

  final String judul;
  final Widget anak;

  @override
  Widget build(BuildContext context) => Dialog(
    backgroundColor: Colors.white,
    insetPadding: const EdgeInsets.all(16),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
    child: ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 20, 18, 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'PENGATURAN ADMIN',
                        style: TextStyle(
                          color: _ungu,
                          fontSize: 9,
                          letterSpacing: 1.2,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        judul,
                        style: const TextStyle(color: kNavy, fontSize: 24),
                      ),
                    ],
                  ),
                ),
                InkWell(
                  onTap: () => Navigator.pop(context, false),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: _unguMuda,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      'Tutup',
                      style: TextStyle(
                        color: _ungu,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: kBorder),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(22),
              child: anak,
            ),
          ),
        ],
      ),
    ),
  );
}

Widget _tombolUtama(String teks, VoidCallback? ketuk, bool sibuk) => SizedBox(
  width: double.infinity,
  child: FilledButton(
    onPressed: sibuk ? null : ketuk,
    style: FilledButton.styleFrom(
      backgroundColor: _ungu,
      minimumSize: const Size.fromHeight(50),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    child: sibuk
        ? const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: Colors.white,
            ),
          )
        : Text(teks),
  ),
);

Widget _teksGalat(String? g) => g == null
    ? const SizedBox.shrink()
    : Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(g, style: const TextStyle(color: kRed, fontSize: 12)),
      );

class _BarisJam {
  _BarisJam({
    this.id,
    String nama = '',
    this.mulai = '08:00',
    this.selesai = '16:00',
  }) : nama = TextEditingController(text: nama);

  final int? id;
  final TextEditingController nama;
  String mulai;
  String selesai;
}

class _DialogJamOperasional extends StatefulWidget {
  const _DialogJamOperasional({required this.jam});

  final List<Map<String, dynamic>> jam;

  @override
  State<_DialogJamOperasional> createState() => _DialogJamOperasionalState();
}

class _DialogJamOperasionalState extends State<_DialogJamOperasional> {
  late final List<_BarisJam> _baris = [
    for (final j in widget.jam)
      _BarisJam(
        id: (j['id'] as num).toInt(),
        nama: '${j['nama']}',
        mulai: '${j['mulai']}',
        selesai: '${j['selesai']}',
      ),
  ];
  bool _sibuk = false;
  String? _galat;

  @override
  void initState() {
    super.initState();
    if (_baris.isEmpty) _baris.add(_BarisJam(nama: 'Shift 1'));
  }

  @override
  void dispose() {
    for (final b in _baris) {
      b.nama.dispose();
    }
    super.dispose();
  }

  Future<void> _pilihJam(_BarisJam b, bool mulai) async {
    final awal = (mulai ? b.mulai : b.selesai).split(':');
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: int.tryParse(awal[0]) ?? 0,
        minute: int.tryParse(awal[1]) ?? 0,
      ),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (t == null) return;
    final teks =
        '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
    setState(() => mulai ? b.mulai = teks : b.selesai = teks);
  }

  Future<void> _simpan() async {
    final nama = _baris.map((b) => b.nama.text.trim().toLowerCase()).toList();
    if (nama.any((n) => n.isEmpty)) {
      setState(() => _galat = 'Nama jadwal wajib diisi.');
      return;
    }
    if (nama.toSet().length != nama.length) {
      setState(() => _galat = 'Nama jadwal tidak boleh sama.');
      return;
    }
    setState(() {
      _sibuk = true;
      _galat = null;
    });
    try {
      await Api.instance.request(
        'admin_pengaturan_jam',
        data: {
          'jam': [
            for (final b in _baris)
              {
                'id': ?b.id,
                'nama': b.nama.text.trim(),
                'mulai': b.mulai,
                'selesai': b.selesai,
              },
          ],
        },
      );
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _galat = e.message;
          _sibuk = false;
        });
      }
    }
  }

  Widget _kolom(String label, Widget isi) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: const TextStyle(color: kMuted, fontSize: 9)),
      const SizedBox(height: 4),
      isi,
    ],
  );

  Widget _jamField(_BarisJam b, bool mulai) => InkWell(
    onTap: () => _pilihJam(b, mulai),
    borderRadius: BorderRadius.circular(12),
    child: Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: kBorder),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              mulai ? b.mulai : b.selesai,
              style: const TextStyle(color: kNavy, fontSize: 12),
            ),
          ),
          const Icon(Icons.access_time, size: 15, color: kNavy),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => _Kerangka(
    judul: 'Jam operasional',
    anak: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Atur waktu mulai dan selesai, atau tambahkan jadwal operasional baru.',
          style: TextStyle(color: kMuted, fontSize: 11),
        ),
        const SizedBox(height: 14),
        for (var i = 0; i < _baris.length; i++)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: kBackground,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: kBorder),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  flex: 5,
                  child: _kolom(
                    'Nama jadwal',
                    SizedBox(
                      height: 44,
                      child: TextField(
                        controller: _baris[i].nama,
                        maxLength: 100,
                        style: const TextStyle(fontSize: 12),
                        decoration: InputDecoration(
                          counterText: '',
                          filled: true,
                          fillColor: Colors.white,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 10,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: kBorder),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  flex: 3,
                  child: _kolom('Mulai', _jamField(_baris[i], true)),
                ),
                const SizedBox(width: 6),
                Expanded(
                  flex: 3,
                  child: _kolom('Selesai', _jamField(_baris[i], false)),
                ),
                const SizedBox(width: 6),
                InkWell(
                  onTap: _baris.length == 1
                      ? null
                      : () => setState(() => _baris.removeAt(i).nama.dispose()),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    width: 40,
                    height: 44,
                    decoration: BoxDecoration(
                      color: kRedSoft,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.delete_outline,
                      color: _baris.length == 1 ? kMuted : kRed,
                      size: 20,
                    ),
                  ),
                ),
              ],
            ),
          ),
        if (_baris.length < 10)
          InkWell(
            onTap: () => setState(
              () => _baris.add(_BarisJam(nama: 'Shift ${_baris.length + 1}')),
            ),
            borderRadius: BorderRadius.circular(14),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 14),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: const Color(0xFFF7F4FC),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFCFC4EA)),
              ),
              child: const Text(
                '+ Tambah jam operasional',
                style: TextStyle(
                  color: _ungu,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        const SizedBox(height: 14),
        _teksGalat(_galat),
        _tombolUtama('Simpan perubahan', _simpan, _sibuk),
      ],
    ),
  );
}

class _DialogRadius extends StatefulWidget {
  const _DialogRadius({required this.radius});

  final int radius;

  @override
  State<_DialogRadius> createState() => _DialogRadiusState();
}

class _DialogRadiusState extends State<_DialogRadius> {
  late int _nilai = widget.radius.clamp(10, 1000);
  bool _sibuk = false;
  String? _galat;

  Future<void> _simpan() async {
    setState(() {
      _sibuk = true;
      _galat = null;
    });
    try {
      await Api.instance.request(
        'admin_pengaturan_radius',
        data: {'radius': _nilai},
      );
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _galat = e.message;
          _sibuk = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => _Kerangka(
    judul: 'Radius absensi',
    anak: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Tentukan jarak maksimal pegawai dapat melakukan absensi dari lokasi cabang.',
          style: TextStyle(color: kMuted, fontSize: 11),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFF7F4FC),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFE3DCF3)),
          ),
          child: Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: _unguMuda,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  Icons.location_on_outlined,
                  color: _ungu,
                  size: 28,
                ),
              ),
              const SizedBox(width: 14),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Radius dari cabang',
                    style: TextStyle(color: kMuted, fontSize: 9),
                  ),
                  Text(
                    '$_nilai',
                    style: const TextStyle(
                      color: kNavy,
                      fontSize: 32,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 10),
              const Text(
                'meter',
                style: TextStyle(
                  color: kMuted,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        Slider(
          value: _nilai.toDouble(),
          min: 10,
          max: 1000,
          divisions: 99,
          activeColor: _ungu,
          onChanged: (v) => setState(() => _nilai = v.round()),
        ),
        Row(
          children: [
            for (final p in const [50, 100, 200, 500]) ...[
              Expanded(
                child: InkWell(
                  onTap: () => setState(() => _nilai = p),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: _nilai == p ? _unguMuda : Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: _nilai == p ? _ungu : kBorder),
                    ),
                    child: Text(
                      '$p m',
                      style: const TextStyle(
                        color: kNavy,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
              if (p != 500) const SizedBox(width: 8),
            ],
          ],
        ),
        const SizedBox(height: 16),
        _teksGalat(_galat),
        _tombolUtama('Simpan radius', _simpan, _sibuk),
      ],
    ),
  );
}

class _DialogHakAkses extends StatefulWidget {
  const _DialogHakAkses({required this.aktif});

  final List<String> aktif;

  @override
  State<_DialogHakAkses> createState() => _DialogHakAksesState();
}

class _DialogHakAksesState extends State<_DialogHakAkses> {
  static const _menu = [
    (
      'pegawai',
      Icons.person_outline,
      'Data pegawai',
      'Tambah, lihat, dan hapus pegawai',
    ),
    (
      'jadwal',
      Icons.calendar_today_outlined,
      'Jadwal kerja',
      'Atur pembagian shift pegawai',
    ),
    ('rekap', Icons.history, 'Rekap absensi', 'Lihat dan ekspor laporan'),
    (
      'peringatan',
      Icons.warning_amber_rounded,
      'Surat peringatan',
      'Buat dan kelola dokumen SP',
    ),
  ];
  late final Set<String> _pilih = {...widget.aktif};
  bool _sibuk = false;
  String? _galat;

  Future<void> _simpan() async {
    setState(() {
      _sibuk = true;
      _galat = null;
    });
    try {
      await Api.instance.request(
        'admin_pengaturan_izin',
        data: {'izin': _pilih.toList()},
      );
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _galat = e.message;
          _sibuk = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => _Kerangka(
    judul: 'Hak akses admin',
    anak: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Pilih menu dan tindakan yang dapat dikelola oleh akun admin.',
          style: TextStyle(color: kMuted, fontSize: 11),
        ),
        const SizedBox(height: 14),
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: kBorder),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (var i = 0; i < _menu.length; i++) ...[
                if (i > 0) const Divider(height: 1, color: kBorder),
                InkWell(
                  onTap: () => setState(
                    () => _pilih.contains(_menu[i].$1)
                        ? _pilih.remove(_menu[i].$1)
                        : _pilih.add(_menu[i].$1),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: _unguMuda,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(_menu[i].$2, color: _ungu, size: 20),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _menu[i].$3,
                                style: const TextStyle(
                                  color: kNavy,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                _menu[i].$4,
                                style: const TextStyle(
                                  color: kMuted,
                                  fontSize: 10,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Checkbox(
                          value: _pilih.contains(_menu[i].$1),
                          activeColor: _ungu,
                          onChanged: (v) => setState(
                            () => v == true
                                ? _pilih.add(_menu[i].$1)
                                : _pilih.remove(_menu[i].$1),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        _teksGalat(_galat),
        _tombolUtama('Simpan hak akses', _simpan, _sibuk),
      ],
    ),
  );
}

class _DialogSandi extends StatefulWidget {
  const _DialogSandi();

  @override
  State<_DialogSandi> createState() => _DialogSandiState();
}

class _DialogSandiState extends State<_DialogSandi> {
  final _lama = TextEditingController();
  final _baru = TextEditingController();
  final _ulang = TextEditingController();
  bool _sibuk = false;
  String? _galat;

  @override
  void dispose() {
    _lama.dispose();
    _baru.dispose();
    _ulang.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    if (_lama.text.isEmpty) {
      setState(() => _galat = 'Masukkan kata sandi saat ini.');
      return;
    }
    if (_baru.text.length < 8) {
      setState(() => _galat = 'Kata sandi baru minimal 8 karakter.');
      return;
    }
    if (_baru.text != _ulang.text) {
      setState(() => _galat = 'Konfirmasi kata sandi tidak sama.');
      return;
    }
    setState(() {
      _sibuk = true;
      _galat = null;
    });
    try {
      await Api.instance.request(
        'admin_ubah_sandi',
        data: {'lama': _lama.text, 'baru': _baru.text},
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Kata sandi berhasil diubah.')),
      );
      Navigator.pop(context, false);
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _galat = e.message;
          _sibuk = false;
        });
      }
    }
  }

  Widget _isian(
    String label,
    String hint,
    IconData ikon,
    TextEditingController c,
  ) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: kMuted, fontSize: 10)),
        const SizedBox(height: 6),
        TextField(
          controller: c,
          obscureText: true,
          maxLength: 72,
          style: const TextStyle(fontSize: 12),
          decoration: InputDecoration(
            counterText: '',
            hintText: hint,
            hintStyle: const TextStyle(color: kMuted, fontSize: 12),
            prefixIcon: Icon(ikon, color: kMuted, size: 20),
            contentPadding: const EdgeInsets.symmetric(vertical: 16),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: kBorder),
            ),
          ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => _Kerangka(
    judul: 'Ubah kata sandi',
    anak: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Gunakan kata sandi kuat yang belum pernah digunakan sebelumnya.',
          style: TextStyle(color: kMuted, fontSize: 11),
        ),
        const SizedBox(height: 14),
        _isian(
          'Kata sandi saat ini',
          'Masukkan kata sandi saat ini',
          Icons.lock_outline,
          _lama,
        ),
        _isian(
          'Kata sandi baru',
          'Minimal 8 karakter',
          Icons.lock_outline,
          _baru,
        ),
        _isian(
          'Konfirmasi kata sandi baru',
          'Ulangi kata sandi baru',
          Icons.verified_user_outlined,
          _ulang,
        ),
        _teksGalat(_galat),
        _tombolUtama('Ubah kata sandi', _simpan, _sibuk),
      ],
    ),
  );
}

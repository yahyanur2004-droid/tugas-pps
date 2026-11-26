import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../../core/api.dart';
import '../../core/app_colors.dart';
import '../../core/widgets/app_pill.dart';
import '../../core/widgets/page_header.dart';
import 'halaman_pemindaian_wajah.dart';

class _LokasiAbsensi {
  const _LokasiAbsensi({
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.radius,
    required this.jenis,
    required this.tanggalMasuk,
  });

  final String name;
  final double latitude;
  final double longitude;
  final double radius;
  final String jenis;
  final String? tanggalMasuk;

  LatLng get point => LatLng(latitude, longitude);
}

enum _StatusLokasi {
  checking,
  inRadius,
  outsideRadius,
  serviceDisabled,
  permissionDenied,
  permissionPermanentlyDenied,
  unavailable,
}

class HalamanValidasiLokasi extends StatefulWidget {
  const HalamanValidasiLokasi({super.key});

  @override
  State<HalamanValidasiLokasi> createState() => _StatusHalamanValidasiLokasi();
}

class _StatusHalamanValidasiLokasi extends State<HalamanValidasiLokasi>
    with WidgetsBindingObserver {
  _StatusLokasi _status = _StatusLokasi.checking;
  Position? _position;
  _LokasiAbsensi? _nearestLocation;
  double? _distanceMeters;
  String? _failureMessage;
  bool _openingSettings = false;

  bool get _locationIsValid => _status == _StatusLokasi.inRadius;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkLocation();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _openingSettings) {
      _openingSettings = false;
      _checkLocation();
    }
  }

  Future<void> _checkLocation() async {
    if (!mounted) return;
    setState(() {
      _status = _StatusLokasi.checking;
      _position = null;
      _nearestLocation = null;
      _distanceMeters = null;
      _failureMessage = null;
    });

    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        _setStatus(_StatusLokasi.serviceDisabled);
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.unableToDetermine) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied) {
        _setStatus(_StatusLokasi.permissionDenied);
        return;
      }
      if (permission == LocationPermission.deniedForever) {
        _setStatus(_StatusLokasi.permissionPermanentlyDenied);
        return;
      }

      final response = await Api.instance.request('lokasi_absensi');
      final data = response['data'];
      if (data is! Map<String, dynamic> ||
          data['nama'] is! String ||
          data['latitude'] is! num ||
          data['longitude'] is! num ||
          data['radius'] is! num ||
          (data['jenis'] != 'masuk' && data['jenis'] != 'pulang')) {
        throw const ApiException('Data lokasi cabang tidak valid.');
      }
      final location = _LokasiAbsensi(
        name: data['nama'] as String,
        latitude: (data['latitude'] as num).toDouble(),
        longitude: (data['longitude'] as num).toDouble(),
        radius: (data['radius'] as num).toDouble(),
        jenis: data['jenis'] as String,
        tanggalMasuk: data['tanggal_masuk'] is String
            ? data['tanggal_masuk'] as String
            : null,
      );
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.best,
        ),
      ).timeout(const Duration(seconds: 20));
      if (position.isMocked) {
        _setFailure('Lokasi tiruan terdeteksi. Matikan aplikasi fake GPS.');
        return;
      }
      if (!position.accuracy.isFinite ||
          position.accuracy <= 0 ||
          position.accuracy > 50) {
        _setFailure('Akurasi GPS kurang baik. Coba lagi di area terbuka.');
        return;
      }
      final distance = Geolocator.distanceBetween(
        position.latitude,
        position.longitude,
        location.latitude,
        location.longitude,
      );
      if (!mounted) return;
      setState(() {
        _position = position;
        _nearestLocation = location;
        _distanceMeters = distance;
        _status = distance <= location.radius
            ? _StatusLokasi.inRadius
            : _StatusLokasi.outsideRadius;
      });
    } on ApiException catch (error) {
      _setFailure(error.message);
    } on LocationServiceDisabledException {
      _setStatus(_StatusLokasi.serviceDisabled);
    } on PermissionDeniedException {
      _setStatus(_StatusLokasi.permissionDenied);
    } on TimeoutException {
      _setFailure('GPS tidak merespons. Coba periksa lokasi lagi.');
    } on MissingPluginException {
      _setFailure('Layanan lokasi tidak tersedia pada platform ini.');
    } on UnsupportedError {
      _setFailure('Platform ini tidak mendukung pembacaan lokasi.');
    } on PlatformException catch (error) {
      _setFailure(
        error.message ?? 'Lokasi tidak dapat dibaca oleh perangkat ini.',
      );
    }
  }

  void _setStatus(_StatusLokasi status) {
    if (!mounted) return;
    setState(() => _status = status);
  }

  void _setFailure(String message) {
    if (!mounted) return;
    setState(() {
      _status = _StatusLokasi.unavailable;
      _failureMessage = message;
    });
  }

  Future<void> _openSettings() async {
    if (kIsWeb) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Aktifkan layanan lokasi perangkat dan izin lokasi untuk situs ini, lalu coba lagi.',
          ),
        ),
      );
      return;
    }

    _openingSettings = true;
    try {
      final opened = _status == _StatusLokasi.serviceDisabled
          ? await Geolocator.openLocationSettings()
          : await Geolocator.openAppSettings();
      if (!opened && mounted) {
        _openingSettings = false;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Pengaturan lokasi tidak dapat dibuka otomatis.'),
          ),
        );
      }
    } on PlatformException {
      _openingSettings = false;
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Buka pengaturan perangkat untuk mengaktifkan lokasi.',
            ),
          ),
        );
      }
    } on MissingPluginException {
      _openingSettings = false;
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Pengaturan lokasi tidak tersedia pada platform ini.',
            ),
          ),
        );
      }
    } on UnsupportedError {
      _openingSettings = false;
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Pengaturan lokasi tidak tersedia pada platform ini.',
            ),
          ),
        );
      }
    }
  }

  String get _actionLabel => switch (_status) {
    _StatusLokasi.serviceDisabled => 'Aktifkan GPS',
    _StatusLokasi.permissionPermanentlyDenied => 'Buka pengaturan aplikasi',
    _StatusLokasi.checking => 'Memeriksa lokasi...',
    _ => 'Coba lagi',
  };

  VoidCallback? get _statusAction {
    if (_status == _StatusLokasi.checking) return null;
    if (_status == _StatusLokasi.serviceDisabled ||
        _status == _StatusLokasi.permissionPermanentlyDenied) {
      return _openSettings;
    }
    return _checkLocation;
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          const PageHeader(
            title: 'Validasi lokasi',
            subtitle: 'Langkah 1 dari 2',
            icon: Icons.verified_user_outlined,
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 17, 16, 22),
              children: [
                const Row(
                  children: [
                    CircleAvatar(
                      radius: 17,
                      backgroundColor: kLightBlue,
                      child: Icon(
                        Icons.location_on_outlined,
                        color: kBlue,
                        size: 18,
                      ),
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Pastikan lokasi Anda',
                            style: TextStyle(
                              color: kNavy,
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Lokasi perangkat dibandingkan dengan titik absensi terdaftar.',
                            style: TextStyle(color: kMuted, fontSize: 8),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 15),
                _PetaLokasi(position: _position, location: _nearestLocation),
                const SizedBox(height: 10),
                _KartuStatusLokasi(
                  status: _status,
                  distanceMeters: _distanceMeters,
                  nearestLocationName: _nearestLocation?.name,
                  failureMessage: _failureMessage,
                  radius: _nearestLocation?.radius,
                ),
                const SizedBox(height: 9),
                _MetrikLokasi(distanceMeters: _distanceMeters),
                if (!_locationIsValid) ...[
                  const SizedBox(height: 9),
                  OutlinedButton.icon(
                    onPressed: _statusAction,
                    icon: _status == _StatusLokasi.checking
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.gps_fixed, size: 16),
                    label: Text(_actionLabel),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(42),
                      foregroundColor: kBlue,
                      side: const BorderSide(color: kBorder),
                    ),
                  ),
                ],
                const SizedBox(height: 9),
                if (_nearestLocation?.jenis == 'pulang')
                  Text(
                    'Absensi pulang untuk tanggal masuk ${_nearestLocation!.tanggalMasuk}.',
                    style: const TextStyle(color: kMuted, fontSize: 9),
                  ),
                FilledButton(
                  onPressed: _locationIsValid
                      ? () async {
                          await Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => Scaffold(
                                body: HalamanPemindaianWajah(
                                  jenis: _nearestLocation!.jenis,
                                ),
                              ),
                            ),
                          );
                          if (mounted) _checkLocation();
                        }
                      : null,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(50),
                    backgroundColor: kBlue,
                    disabledBackgroundColor: kMuted,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.face_retouching_natural, size: 19),
                      SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Lanjutkan Pemindaian Wajah',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              'Deteksi wajah untuk melanjutkan absensi',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 7,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(Icons.chevron_right, size: 18),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                if (_nearestLocation case final location?)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 3),
                    child: Text(
                      '${location.name}: '
                      '${location.latitude.toStringAsFixed(6)}, '
                      '${location.longitude.toStringAsFixed(6)} · radius '
                      '${location.radius.round()} meter.',
                      style: const TextStyle(color: kMuted, fontSize: 7),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PetaLokasi extends StatefulWidget {
  const _PetaLokasi({required this.position, required this.location});

  final Position? position;
  final _LokasiAbsensi? location;

  @override
  State<_PetaLokasi> createState() => _StatusPetaLokasi();
}

class _StatusPetaLokasi extends State<_PetaLokasi> {
  final MapController _mapController = MapController();

  @override
  void didUpdateWidget(covariant _PetaLokasi oldWidget) {
    super.didUpdateWidget(oldWidget);
    final position = widget.position;
    if (position == null ||
        widget.location == null ||
        (oldWidget.position?.latitude == position.latitude &&
            oldWidget.position?.longitude == position.longitude &&
            oldWidget.location?.latitude == widget.location?.latitude &&
            oldWidget.location?.longitude == widget.location?.longitude)) {
      return;
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _showStoreAndUser(position);
    });
  }

  void _showStoreAndUser(Position position) {
    final userPoint = LatLng(position.latitude, position.longitude);
    _mapController.fitCamera(
      CameraFit.bounds(
        bounds: LatLngBounds.fromPoints([widget.location!.point, userPoint]),
        padding: const EdgeInsets.all(40),
        maxZoom: 17,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final position = widget.position;
    final location = widget.location;
    final markers = [
      if (location != null)
        Marker(
          point: location.point,
          width: 42,
          height: 42,
          alignment: Alignment.topCenter,
          child: Tooltip(
            message: location.name,
            child: const Icon(Icons.storefront, color: kGreen, size: 36),
          ),
        ),
      if (position != null)
        Marker(
          point: LatLng(position.latitude, position.longitude),
          width: 42,
          height: 42,
          alignment: Alignment.topCenter,
          child: const Tooltip(
            message: 'Posisi Anda',
            child: Icon(Icons.my_location, color: kBlue, size: 32),
          ),
        ),
    ];

    return Column(
      children: [
        SizedBox(
          height: 224,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(17),
            child: FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: location?.point ?? const LatLng(-2.5, 118),
                initialZoom: 13,
                minZoom: 3,
                maxZoom: 19,
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.example.absensi_khaleedcoffe',
                  maxZoom: 19,
                ),
                CircleLayer(
                  circles: [
                    if (location != null)
                      CircleMarker(
                        point: location.point,
                        radius: location.radius,
                        useRadiusInMeter: true,
                        color: kGreen.withAlpha(35),
                        borderColor: kGreen,
                        borderStrokeWidth: 2,
                      ),
                  ],
                ),
                MarkerLayer(markers: markers),
                const RichAttributionWidget(
                  attributions: [
                    TextSourceAttribution('© OpenStreetMap contributors'),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            if (location != null) ...[
              _KeteranganPeta(color: kGreen, label: location.name),
              const SizedBox(width: 16),
            ],
            const _KeteranganPeta(color: kBlue, label: 'Posisi Anda'),
          ],
        ),
      ],
    );
  }
}

class _KeteranganPeta extends StatelessWidget {
  const _KeteranganPeta({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.location_on, color: color, size: 13),
        const SizedBox(width: 3),
        Text(label, style: const TextStyle(color: kMuted, fontSize: 8)),
      ],
    );
  }
}

class _KartuStatusLokasi extends StatelessWidget {
  const _KartuStatusLokasi({
    required this.status,
    required this.distanceMeters,
    required this.nearestLocationName,
    required this.failureMessage,
    required this.radius,
  });

  final _StatusLokasi status;
  final double? distanceMeters;
  final String? nearestLocationName;
  final String? failureMessage;
  final double? radius;

  Color get _statusColor => switch (status) {
    _StatusLokasi.inRadius => kGreen,
    _StatusLokasi.checking => kBlue,
    _StatusLokasi.outsideRadius ||
    _StatusLokasi.serviceDisabled ||
    _StatusLokasi.permissionDenied ||
    _StatusLokasi.permissionPermanentlyDenied ||
    _StatusLokasi.unavailable => kOrange,
  };

  String get _title => switch (status) {
    _StatusLokasi.checking => 'Mencari lokasi perangkat',
    _StatusLokasi.inRadius => 'Anda berada dalam radius',
    _StatusLokasi.outsideRadius => 'Anda di luar radius absensi',
    _StatusLokasi.serviceDisabled => 'GPS belum aktif',
    _StatusLokasi.permissionDenied => 'Izin lokasi ditolak',
    _StatusLokasi.permissionPermanentlyDenied => 'Akses lokasi diblokir',
    _StatusLokasi.unavailable => 'Lokasi tidak tersedia',
  };

  String get _message => switch (status) {
    _StatusLokasi.checking => 'Mengambil lokasi perangkat, tunggu sebentar.',
    _StatusLokasi.inRadius =>
      'Jarak ${distanceMeters!.round()} meter dari ${nearestLocationName ?? 'toko terdekat'}.',
    _StatusLokasi.outsideRadius =>
      'Jarak ${distanceMeters!.round()} meter dari ${nearestLocationName ?? 'cabang'}; batas absensi ${radius!.round()} meter.',
    _StatusLokasi.serviceDisabled =>
      'Nyalakan GPS/lokasi pada perangkat untuk melanjutkan.',
    _StatusLokasi.permissionDenied =>
      'Izinkan akses lokasi agar posisi perangkat bisa diperiksa.',
    _StatusLokasi.permissionPermanentlyDenied =>
      'Buka pengaturan aplikasi dan izinkan akses lokasi.',
    _StatusLokasi.unavailable =>
      failureMessage ?? 'Perangkat tidak dapat memberikan lokasi saat ini.',
  };

  @override
  Widget build(BuildContext context) {
    final isChecking = status == _StatusLokasi.checking;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: _statusColor.withAlpha(22),
        border: Border.all(color: _statusColor.withAlpha(70)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 17,
            backgroundColor: _statusColor,
            child: isChecking
                ? const SizedBox(
                    width: 15,
                    height: 15,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                : Icon(
                    status == _StatusLokasi.inRadius
                        ? Icons.check
                        : Icons.location_searching,
                    color: Colors.white,
                    size: 18,
                  ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'STATUS LOKASI',
                  style: TextStyle(
                    color: _statusColor,
                    fontSize: 6,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  _title,
                  style: const TextStyle(
                    color: kNavy,
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  _message,
                  style: const TextStyle(color: kMuted, fontSize: 7),
                ),
              ],
            ),
          ),
          if (status == _StatusLokasi.inRadius)
            AppPill(
              label: 'Dalam radius',
              color: const Color(0xFFD4EEDD),
              textColor: _statusColor,
            ),
        ],
      ),
    );
  }
}

class _MetrikLokasi extends StatelessWidget {
  const _MetrikLokasi({required this.distanceMeters});

  final double? distanceMeters;

  String _meters(double? value) =>
      value == null ? '—' : '${value.round()} meter';

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: kBorder),
        borderRadius: BorderRadius.circular(12),
      ),
      child: _ItemMetrikLokasi(
        Icons.location_on_outlined,
        'Jarak dari titik',
        _meters(distanceMeters),
      ),
    );
  }
}

class _ItemMetrikLokasi extends StatelessWidget {
  const _ItemMetrikLokasi(this.icon, this.label, this.value);

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, color: kBlue, size: 15),
        const SizedBox(width: 5),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(color: kMuted, fontSize: 6)),
            const SizedBox(height: 2),
            Text(
              value,
              style: const TextStyle(
                color: kNavy,
                fontSize: 8,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

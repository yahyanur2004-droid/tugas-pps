import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_commons/google_mlkit_commons.dart';

import '../../core/app_colors.dart';
import '../../core/services/face_detection_service.dart';

const _ungu = Color(0xFF6A56B5);

/// Membuka kamera depan dan mengembalikan foto wajah (bytes) lewat Navigator.pop.
class HalamanRekamWajah extends StatefulWidget {
  const HalamanRekamWajah({super.key});

  @override
  State<HalamanRekamWajah> createState() => _HalamanRekamWajahState();
}

class _HalamanRekamWajahState extends State<HalamanRekamWajah>
    with WidgetsBindingObserver {
  CameraController? _controller;
  CameraDescription? _kamera;
  FaceDetectionService? _deteksi;
  bool _memuat = true;
  bool _memproses = false;
  bool _mengambil = false;
  bool _wajahSiap = false;
  String? _galat;
  String _status = 'Membuka kamera...';

  static bool get _android =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  static bool get _ios =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;
  static bool get _windows =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.windows;
  static bool get _bisaDeteksi => _android || _ios;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _buka();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    final c = _controller;
    _controller = null;
    if (c != null) unawaited(_tutup(c));
    unawaited(_deteksi?.close());
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (_controller == null && !_memuat && _galat == null) _buka();
    } else if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      final c = _controller;
      if (c != null) {
        setState(() {
          _controller = null;
          _wajahSiap = false;
        });
        unawaited(_tutup(c));
      }
    }
  }

  Future<void> _tutup(CameraController c) async {
    try {
      if (c.value.isStreamingImages) await c.stopImageStream();
      await c.dispose();
    } catch (e) {
      debugPrint('Kamera gagal ditutup: $e');
    }
  }

  Future<void> _buka() async {
    setState(() {
      _memuat = true;
      _galat = null;
      _status = 'Membuka kamera...';
    });
    CameraController? c;
    try {
      if (!_android && !_ios && !_windows) {
        throw CameraException(
          'UnsupportedPlatform',
          'Kamera belum didukung pada platform ini.',
        );
      }
      final daftar = await availableCameras();
      if (daftar.isEmpty) {
        throw CameraException('NoCamera', 'Kamera tidak ditemukan.');
      }
      final kamera = daftar.firstWhere(
        (k) => k.lensDirection == CameraLensDirection.front,
        orElse: () => daftar.first,
      );
      c = CameraController(
        kamera,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: _android
            ? ImageFormatGroup.nv21
            : _ios
            ? ImageFormatGroup.bgra8888
            : ImageFormatGroup.yuv420,
      );
      await c.initialize();
      if (!mounted) {
        await _tutup(c);
        return;
      }
      _kamera = kamera;
      setState(() {
        _controller = c;
        _memuat = false;
        _status = _bisaDeteksi
            ? 'Mencari wajah...'
            : 'Posisikan wajah di tengah, lalu ambil foto.';
      });
      if (_bisaDeteksi) {
        _deteksi ??= FaceDetectionService();
        await c.startImageStream((image) => unawaited(_proses(image)));
      }
    } on CameraException catch (e) {
      if (c != null) await _tutup(c);
      if (!mounted) return;
      setState(() {
        _memuat = false;
        _controller = null;
        _galat = switch (e.code) {
          'CameraAccessDenied' ||
          'CameraAccessDeniedWithoutPrompt' ||
          'CameraAccessRestricted' ||
          'NotAllowedError' =>
            'Izin kamera ditolak. Izinkan kamera di pengaturan perangkat.',
          _ => e.description ?? 'Kamera tidak dapat dibuka (${e.code}).',
        };
      });
    } on Object catch (e) {
      if (c != null) await _tutup(c);
      if (!mounted) return;
      setState(() {
        _memuat = false;
        _controller = null;
        _galat = 'Kamera tidak dapat dibuka: $e';
      });
    }
  }

  InputImage? _ubah(CameraImage image) {
    final kamera = _kamera;
    final c = _controller;
    if (kamera == null || c == null || image.planes.length != 1) return null;
    const putaran = <DeviceOrientation, int>{
      DeviceOrientation.portraitUp: 0,
      DeviceOrientation.landscapeLeft: 90,
      DeviceOrientation.portraitDown: 180,
      DeviceOrientation.landscapeRight: 270,
    };
    final perangkat = putaran[c.value.deviceOrientation];
    if (perangkat == null) return null;
    final derajat = _android
        ? (kamera.lensDirection == CameraLensDirection.front
                  ? kamera.sensorOrientation + perangkat
                  : kamera.sensorOrientation - perangkat + 360) %
              360
        : kamera.sensorOrientation;
    final rotasi = InputImageRotationValue.fromRawValue(derajat);
    final format = InputImageFormatValue.fromRawValue(image.format.raw);
    if (rotasi == null || format == null) return null;
    if (_android && format != InputImageFormat.nv21) return null;
    if (_ios && format != InputImageFormat.bgra8888) return null;
    final plane = image.planes.first;
    return InputImage.fromBytes(
      bytes: plane.bytes,
      metadata: InputImageMetadata(
        size: Size(image.width.toDouble(), image.height.toDouble()),
        rotation: rotasi,
        format: format,
        bytesPerRow: plane.bytesPerRow,
      ),
    );
  }

  Future<void> _proses(CameraImage image) async {
    if (_memproses || _mengambil || !mounted || _deteksi == null) return;
    _memproses = true;
    try {
      final input = _ubah(image);
      if (input == null) return;
      final hasil = await _deteksi!.detect(input);
      if (!mounted) return;
      if (_status != hasil.message || _wajahSiap != hasil.hasExactlyOneFace) {
        setState(() {
          _status = hasil.message;
          _wajahSiap = hasil.hasExactlyOneFace;
        });
      }
    } on Object catch (e) {
      debugPrint('Deteksi wajah gagal: $e');
    } finally {
      _memproses = false;
    }
  }

  Future<void> _ambil() async {
    final c = _controller;
    if (c == null || _mengambil) return;
    setState(() => _mengambil = true);
    try {
      if (c.value.isStreamingImages) await c.stopImageStream();
      final foto = await c.takePicture();
      final bytes = await foto.readAsBytes();
      if (!mounted) return;
      Navigator.of(context).pop<Uint8List>(bytes);
    } on Object catch (e) {
      if (!mounted) return;
      setState(() {
        _mengambil = false;
        _status = 'Gagal mengambil foto: $e';
      });
      if (_bisaDeteksi && c.value.isInitialized && !c.value.isStreamingImages) {
        await c.startImageStream((image) => unawaited(_proses(image)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = _controller;
    final bisaAmbil = c != null && !_mengambil && (!_bisaDeteksi || _wajahSiap);
    return Scaffold(
      backgroundColor: kNavy,
      appBar: AppBar(
        backgroundColor: kNavy,
        foregroundColor: Colors.white,
        title: const Text('Scan Wajah', style: TextStyle(fontSize: 15)),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            children: [
              Expanded(
                child: Center(
                  child: AspectRatio(
                    aspectRatio: 3 / 4,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(26),
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.black,
                          border: Border.all(
                            color: _wajahSiap ? kGreen : Colors.white24,
                            width: 3,
                          ),
                          borderRadius: BorderRadius.circular(26),
                        ),
                        child: c != null && c.value.isInitialized
                            ? CameraPreview(c)
                            : Center(
                                child: _memuat
                                    ? const CircularProgressIndicator()
                                    : const Icon(
                                        Icons.videocam_off_outlined,
                                        color: Colors.white54,
                                        size: 56,
                                      ),
                              ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                _galat ?? _status,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: _galat == null ? Colors.white70 : kOrange,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 14),
              if (_galat != null)
                FilledButton.icon(
                  onPressed: _buka,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Coba lagi'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(50),
                    backgroundColor: _ungu,
                  ),
                )
              else
                FilledButton.icon(
                  onPressed: bisaAmbil ? _ambil : null,
                  icon: _mengambil
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.camera_alt_outlined),
                  label: const Text('Ambil Foto'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(50),
                    backgroundColor: _ungu,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_mlkit_commons/google_mlkit_commons.dart';

import '../../core/api.dart';
import '../../core/app_colors.dart';
import '../../core/widgets/page_header.dart';
import '../../core/services/face_detection_service.dart';

class HalamanPemindaianWajah extends StatefulWidget {
  const HalamanPemindaianWajah({super.key, required this.jenis});

  final String jenis;

  @override
  State<HalamanPemindaianWajah> createState() =>
      _StatusHalamanPemindaianWajah();
}

class _StatusHalamanPemindaianWajah extends State<HalamanPemindaianWajah>
    with WidgetsBindingObserver {
  CameraController? _controller;

  bool _opening = false;
  bool _cameraRequested = false;
  bool _appActive = true;
  bool _processingImage = false;
  bool _saving = false;

  int _requestId = 0;
  int? _lastFaceCount;
  DateTime? _lastFaceAt;

  Future<void>? _closingCamera;

  String? _error;
  String _faceStatus = 'Kamera belum aktif';

  final FaceDetectionService _faceDetectionService = FaceDetectionService();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);

    _requestId++;

    final controller = _controller;
    _controller = null;

    if (controller != null) {
      unawaited(_disposeCamera(controller));
    }

    unawaited(_faceDetectionService.close());

    super.dispose();
  }

  // =========================================================
  // LIFECYCLE APLIKASI
  // =========================================================

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _appActive = false;

      final controller = _controller;

      if (controller != null) {
        setState(() {
          _controller = null;
          _lastFaceCount = null;
          _lastFaceAt = null;
          _faceStatus = 'Kamera dijeda';
        });

        _closingCamera = _disposeCamera(controller);
      }
    } else if (state == AppLifecycleState.resumed) {
      _appActive = true;

      if (_cameraRequested) {
        unawaited(_openCamera());
      }
    }
  }

  // =========================================================
  // MENUTUP KAMERA
  // =========================================================

  Future<void> _disposeCamera(CameraController controller) async {
    try {
      if (controller.value.isStreamingImages) {
        await controller.stopImageStream();
      }

      await controller.dispose();
    } catch (error) {
      debugPrint('Kamera gagal ditutup: $error');
    }
  }

  // =========================================================
  // MEMBUKA KAMERA
  // =========================================================

  Future<void> _openCamera() async {
    if (_opening || _controller != null || !_appActive) {
      return;
    }

    _cameraRequested = true;

    final requestId = ++_requestId;

    setState(() {
      _opening = true;
      _error = null;
      _faceStatus = 'Sedang membuka kamera...';
    });

    CameraController? controller;

    try {
      await _closingCamera;

      if (!mounted || requestId != _requestId) return;

      final isAndroid =
          !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

      final isIOS = !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

      final isWindows =
          !kIsWeb && defaultTargetPlatform == TargetPlatform.windows;

      if (!isAndroid && !isIOS && !isWindows) {
        throw CameraException(
          'UnsupportedPlatform',
          'Kamera belum didukung pada platform ini.',
        );
      }

      final cameras = await availableCameras();

      if (!mounted || requestId != _requestId) return;

      if (cameras.isEmpty) {
        throw CameraException(
          'NoCamera',
          'Kamera tidak ditemukan pada perangkat.',
        );
      }

      final camera = cameras.firstWhere(
        (camera) => camera.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );

      controller = CameraController(
        camera,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: isAndroid
            ? ImageFormatGroup.nv21
            : isIOS
            ? ImageFormatGroup.bgra8888
            : ImageFormatGroup.yuv420,
      );

      await controller.initialize();

      if (!mounted || requestId != _requestId) {
        await _disposeCamera(controller);
        return;
      }

      if (!_appActive) {
        await _disposeCamera(controller);

        if (mounted && requestId == _requestId) {
          setState(() {
            _opening = false;
          });
        }

        return;
      }

      setState(() {
        _controller = controller;
        _opening = false;
        _lastFaceCount = null;
        _lastFaceAt = null;
        _faceStatus = isWindows
            ? 'Kamera aktif. Deteksi wajah tersedia di Android/iOS.'
            : 'Kamera aktif. Mencari wajah...';
      });

      // ML Kit Face Detection hanya diproses di Android/iOS.
      if (isAndroid || isIOS) {
        await controller.startImageStream((image) {
          unawaited(_processCameraImage(image, camera));
        });
      }
    } on CameraException catch (error) {
      if (controller != null) {
        if (identical(_controller, controller)) {
          _controller = null;
        }

        await _disposeCamera(controller);
      }

      if (!mounted || requestId != _requestId) return;

      setState(() {
        _opening = false;

        _error = switch (error.code) {
          'CameraAccessDenied' ||
          'CameraAccessDeniedWithoutPrompt' ||
          'CameraAccessRestricted' ||
          'NotAllowedError' =>
            'Izin kamera ditolak. Izinkan kamera di pengaturan perangkat.',
          _ =>
            error.description ?? 'Kamera tidak dapat dibuka (${error.code}).',
        };
      });
    } on MissingPluginException {
      if (controller != null) {
        if (identical(_controller, controller)) {
          _controller = null;
        }

        await _disposeCamera(controller);
      }

      if (!mounted || requestId != _requestId) return;

      setState(() {
        _opening = false;
        _error = 'Plugin kamera belum tersedia. Mulai ulang aplikasi.';
      });
    } on PlatformException catch (error) {
      if (controller != null) {
        if (identical(_controller, controller)) {
          _controller = null;
        }

        await _disposeCamera(controller);
      }

      if (!mounted || requestId != _requestId) return;

      setState(() {
        _opening = false;
        _error = error.message ?? 'Kamera tidak dapat dibuka (${error.code}).';
      });
    } catch (error) {
      if (controller != null) {
        if (identical(_controller, controller)) {
          _controller = null;
        }

        await _disposeCamera(controller);
      }

      if (!mounted || requestId != _requestId) return;

      setState(() {
        _opening = false;
        _error = 'Terjadi kesalahan saat membuka kamera: $error';
      });
    }
  }

  // =========================================================
  // KONVERSI CAMERA IMAGE KE INPUT IMAGE ML KIT
  // =========================================================

  InputImage? _convertCameraImage(CameraImage image, CameraDescription camera) {
    final isAndroid = defaultTargetPlatform == TargetPlatform.android;

    final isIOS = defaultTargetPlatform == TargetPlatform.iOS;

    if (!isAndroid && !isIOS) return null;

    final orientations = <DeviceOrientation, int>{
      DeviceOrientation.portraitUp: 0,
      DeviceOrientation.landscapeLeft: 90,
      DeviceOrientation.portraitDown: 180,
      DeviceOrientation.landscapeRight: 270,
    };

    final deviceRotation = orientations[_controller?.value.deviceOrientation];

    if (deviceRotation == null) return null;

    final rotationDegrees = isAndroid
        ? (camera.lensDirection == CameraLensDirection.front
                  ? camera.sensorOrientation + deviceRotation
                  : camera.sensorOrientation - deviceRotation + 360) %
              360
        : camera.sensorOrientation;

    final rotation = InputImageRotationValue.fromRawValue(rotationDegrees);

    final format = InputImageFormatValue.fromRawValue(image.format.raw);

    if (rotation == null || format == null) return null;

    if (isAndroid && format != InputImageFormat.nv21) {
      return null;
    }

    if (isIOS && format != InputImageFormat.bgra8888) {
      return null;
    }

    if (image.planes.length != 1) return null;

    final plane = image.planes.first;

    return InputImage.fromBytes(
      bytes: plane.bytes,
      metadata: InputImageMetadata(
        size: Size(image.width.toDouble(), image.height.toDouble()),
        rotation: rotation,
        format: format,
        bytesPerRow: plane.bytesPerRow,
      ),
    );
  }

  // =========================================================
  // PEMROSESAN FRAME KAMERA DAN DETEKSI WAJAH
  // =========================================================

  Future<void> _processCameraImage(
    CameraImage image,
    CameraDescription camera,
  ) async {
    if (_processingImage || !mounted || _controller == null) {
      return;
    }

    _processingImage = true;

    try {
      final inputImage = _convertCameraImage(image, camera);

      if (inputImage == null) {
        if (mounted) {
          setState(() {
            _lastFaceCount = null;
            _lastFaceAt = null;
            _faceStatus = 'Format gambar kamera belum didukung.';
          });
        }

        return;
      }

      final result = await _faceDetectionService.detect(inputImage);

      if (!mounted || _controller == null || !_appActive) return;

      _lastFaceAt = result.faceCount == 1 ? DateTime.now() : null;
      if (_lastFaceCount != result.faceCount || _faceStatus != result.message) {
        setState(() {
          _lastFaceCount = result.faceCount;
          _faceStatus = result.message;
        });
      }
    } catch (error, stackTrace) {
      debugPrint('Deteksi wajah gagal: $error');
      debugPrintStack(stackTrace: stackTrace);

      if (mounted) {
        setState(() {
          _lastFaceCount = null;
          _lastFaceAt = null;
          _faceStatus = 'Terjadi kesalahan saat mendeteksi wajah.';
        });
      }
    } finally {
      _processingImage = false;
    }
  }

  Future<void> _simpanAbsensi() async {
    if (_saving || _controller == null || _lastFaceCount != 1 || !_appActive) {
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.best,
        ),
      ).timeout(const Duration(seconds: 20));
      if (position.isMocked) {
        throw const ApiException(
          'Lokasi tiruan terdeteksi. Matikan aplikasi fake GPS.',
        );
      }
      if (!position.accuracy.isFinite ||
          position.accuracy <= 0 ||
          position.accuracy > 50) {
        throw const ApiException(
          'Akurasi GPS kurang baik. Coba lagi di area terbuka.',
        );
      }
      if (!mounted ||
          !_appActive ||
          _controller == null ||
          _lastFaceCount != 1 ||
          _lastFaceAt == null ||
          DateTime.now().difference(_lastFaceAt!) >
              const Duration(seconds: 3)) {
        if (mounted) {
          setState(
            () => _error = 'Pastikan satu wajah terlihat dan coba lagi.',
          );
        }
        return;
      }
      final response = await Api.instance.request(
        'absensi_simpan',
        data: {
          'jenis': widget.jenis,
          'latitude': position.latitude,
          'longitude': position.longitude,
          'akurasi': position.accuracy,
          'waktu_lokasi': position.timestamp.millisecondsSinceEpoch ~/ 1000,
          'lokasi_tiruan': position.isMocked,
        },
      );
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(response['message'] as String)));
      Navigator.of(context).pop();
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } on TimeoutException {
      if (mounted) setState(() => _error = 'GPS tidak merespons. Coba lagi.');
    } on LocationServiceDisabledException {
      if (mounted) {
        setState(() => _error = 'Aktifkan layanan lokasi dan coba lagi.');
      }
    } on PermissionDeniedException {
      if (mounted) {
        setState(
          () => _error = 'Izin lokasi ditolak. Periksa pengaturan perangkat.',
        );
      }
    } on PlatformException catch (error) {
      if (mounted) {
        setState(() => _error = error.message ?? 'Lokasi tidak dapat dibaca.');
      }
    } on MissingPluginException {
      if (mounted) setState(() => _error = 'Layanan lokasi tidak tersedia.');
    } on UnsupportedError {
      if (mounted) {
        setState(() => _error = 'Perangkat ini tidak mendukung lokasi.');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  // =========================================================
  // TAMPILAN HALAMAN
  // =========================================================

  @override
  Widget build(BuildContext context) {
    final controller = _controller;

    return SafeArea(
      child: Column(
        children: [
          const PageHeader(
            title: 'Pemindaian Wajah',
            subtitle: 'Langkah 2 dari 2',
            icon: Icons.face_retouching_natural,
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const SizedBox(height: 12),

                const Text(
                  'Deteksi wajah Anda',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: kNavy,
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),

                const SizedBox(height: 6),

                const Text(
                  'Pastikan wajah terlihat jelas dan berada di tengah bingkai.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: kMuted, fontSize: 9),
                ),

                const SizedBox(height: 25),

                Center(
                  child: InkWell(
                    onTap: _opening || controller != null ? null : _openCamera,
                    borderRadius: BorderRadius.circular(30),
                    child: Container(
                      width: 230,
                      height: 280,
                      decoration: BoxDecoration(
                        color: kLightBlue,
                        border: Border.all(color: const Color(0xFF9EC5E4)),
                        borderRadius: BorderRadius.circular(30),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          if (controller != null &&
                              controller.value.isInitialized)
                            Positioned.fill(child: CameraPreview(controller))
                          else if (_opening)
                            const CircularProgressIndicator()
                          else
                            Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.face_retouching_natural,
                                  color: kBlue.withAlpha(190),
                                  size: 92,
                                ),
                                const SizedBox(height: 12),
                                const Text(
                                  'Ketuk untuk membuka kamera',
                                  style: TextStyle(color: kBlue, fontSize: 9),
                                ),
                              ],
                            ),

                          Positioned(
                            left: 12,
                            top: 12,
                            child: _StatusKamera(
                              label: controller != null
                                  ? 'KAMERA AKTIF'
                                  : _opening
                                  ? 'MEMBUKA KAMERA'
                                  : 'KAMERA BELUM AKTIF',
                              active: controller != null,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 22),

                FilledButton.icon(
                  onPressed: _opening || controller != null
                      ? null
                      : _openCamera,
                  icon: const Icon(Icons.face_retouching_natural, size: 18),
                  label: Text(
                    controller != null
                        ? 'Kamera aktif'
                        : _error != null
                        ? 'Coba buka kamera lagi'
                        : 'Mulai Pemindaian Wajah',
                  ),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    backgroundColor: kBlue,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                  ),
                ),

                const SizedBox(height: 10),

                Text(
                  _error ?? _faceStatus,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: _error == null ? kMuted : kOrange,
                    fontSize: 10,
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Deteksi wajah belum memastikan identitas atau keaslian wajah.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: kMuted, fontSize: 9),
                  ),
                  const SizedBox(height: 10),
                  FilledButton(
                    onPressed:
                        !_saving && controller != null && _lastFaceCount == 1
                        ? _simpanAbsensi
                        : null,
                    child: Text(
                      _saving
                          ? 'Menyimpan...'
                          : 'Simpan absensi ${widget.jenis}',
                    ),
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

// =========================================================
// STATUS KAMERA
// =========================================================

class _StatusKamera extends StatelessWidget {
  const _StatusKamera({required this.label, required this.active});

  final String label;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.circle, color: active ? kGreen : kOrange, size: 6),
          const SizedBox(width: 4),
          Text(label, style: const TextStyle(color: kMuted, fontSize: 6)),
        ],
      ),
    );
  }
}

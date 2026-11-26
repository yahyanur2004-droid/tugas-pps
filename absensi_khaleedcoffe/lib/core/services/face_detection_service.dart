import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';

class FaceDetectionService {
  late final FaceDetector _detector;
  bool _closed = false;

  FaceDetectionService() {
    _detector = FaceDetector(
      options: FaceDetectorOptions(
        performanceMode: FaceDetectorMode.fast,
        enableLandmarks: true,
        enableClassification: true,
        enableTracking: true,
        minFaceSize: 0.1,
      ),
    );
  }

  Future<FaceDetectionResult> detect(InputImage image) async {
    if (_closed) {
      throw StateError('FaceDetectionService sudah ditutup.');
    }

    final faces = await _detector.processImage(image);

    if (faces.isEmpty) {
      return const FaceDetectionResult(
        faceCount: 0,
        message: 'Wajah belum terdeteksi. Posisikan wajah di tengah kamera.',
      );
    }

    if (faces.length > 1) {
      return FaceDetectionResult(
        faceCount: faces.length,
        message:
            'Terdeteksi lebih dari satu wajah. Pastikan hanya satu orang di depan kamera.',
      );
    }

    final face = faces.first;

    return FaceDetectionResult(
      faceCount: 1,
      face: face,
      message: 'Wajah berhasil terdeteksi. Pertahankan posisi.',
    );
  }

  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    await _detector.close();
  }
}

class FaceDetectionResult {
  final int faceCount;
  final Face? face;
  final String message;

  const FaceDetectionResult({
    required this.faceCount,
    required this.message,
    this.face,
  });

  bool get hasExactlyOneFace => faceCount == 1;
}

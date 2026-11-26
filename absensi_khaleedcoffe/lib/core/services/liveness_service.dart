import 'pose_detection_service.dart';

class LivenessService {
  final int requiredFrames;

  int _matchedFrames = 0;
  bool _completed = false;

  LivenessService({this.requiredFrames = 4}) : assert(requiredFrames > 0);

  /// Memeriksa hasil wajah dan gerakan.
  LivenessResult check({
    required bool faceDetected,
    required BodyMovementResult movementResult,
  }) {
    if (_completed) {
      return const LivenessResult(
        completed: true,
        message: 'Verifikasi gerakan berhasil.',
        progress: 1,
      );
    }

    if (!faceDetected) {
      _matchedFrames = 0;

      return const LivenessResult(
        completed: false,
        message: 'Wajah tidak terdeteksi.',
        progress: 0,
      );
    }

    if (!movementResult.detected || !movementResult.matched) {
      _matchedFrames = 0;

      return LivenessResult(
        completed: false,
        message: movementResult.message,
        progress: 0,
      );
    }

    _matchedFrames++;

    if (_matchedFrames >= requiredFrames) {
      _completed = true;

      return const LivenessResult(
        completed: true,
        message: 'Verifikasi gerakan berhasil.',
        progress: 1,
      );
    }

    return LivenessResult(
      completed: false,
      message: 'Pertahankan gerakan...',
      progress: _matchedFrames / requiredFrames,
    );
  }

  void reset() {
    _matchedFrames = 0;
    _completed = false;
  }

  bool get isCompleted => _completed;
}

class LivenessResult {
  final bool completed;
  final String message;
  final double progress;

  const LivenessResult({
    required this.completed,
    required this.message,
    required this.progress,
  });
}

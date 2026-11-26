import 'dart:math' as math;

import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';

enum BodyMovement { salute, raiseRightHand, raiseLeftHand, raiseBothHands }

class PoseDetectionService {
  late final PoseDetector _detector;
  bool _isClosed = false;

  PoseDetectionService() {
    _detector = PoseDetector(
      options: PoseDetectorOptions(
        mode: PoseDetectionMode.stream,
        model: PoseDetectionModel.accurate,
      ),
    );
  }

  Future<BodyMovementResult> detectMovement(
    InputImage image,
    BodyMovement instruction,
  ) async {
    if (_isClosed) {
      throw StateError('PoseDetectionService sudah ditutup.');
    }

    final poses = await _detector.processImage(image);

    if (poses.isEmpty) {
      return BodyMovementResult(
        detected: false,
        matched: false,
        message: 'Posisikan tubuh di depan kamera.',
      );
    }

    if (poses.length > 1) {
      return BodyMovementResult(
        detected: true,
        matched: false,
        message: 'Pastikan hanya satu orang di depan kamera.',
      );
    }

    final pose = poses.first;

    final leftShoulder = pose.landmarks[PoseLandmarkType.leftShoulder];

    final rightShoulder = pose.landmarks[PoseLandmarkType.rightShoulder];

    final leftWrist = pose.landmarks[PoseLandmarkType.leftWrist];

    final rightWrist = pose.landmarks[PoseLandmarkType.rightWrist];

    final rightElbow = pose.landmarks[PoseLandmarkType.rightElbow];

    final nose = pose.landmarks[PoseLandmarkType.nose];

    if (!_isLandmarkValid(leftShoulder) ||
        !_isLandmarkValid(rightShoulder) ||
        !_isLandmarkValid(leftWrist) ||
        !_isLandmarkValid(rightWrist)) {
      return BodyMovementResult(
        detected: true,
        matched: false,
        message: 'Pastikan tubuh terlihat dengan jelas.',
      );
    }

    final leftRaised = leftWrist!.y < leftShoulder!.y - 40;

    final rightRaised = rightWrist!.y < rightShoulder!.y - 40;

    bool matched = false;
    String message = '';

    switch (instruction) {
      case BodyMovement.salute:
        final wristNearHead =
            nose != null &&
            nose.likelihood >= 0.6 &&
            _distance(rightWrist, nose) < 130;

        final elbowBent =
            rightElbow != null &&
            rightElbow.likelihood >= 0.6 &&
            rightElbow.y > rightWrist.y;

        matched = rightRaised && wristNearHead && elbowBent;
        message = matched
            ? 'Gerakan hormat berhasil!'
            : 'Angkat tangan kanan ke dekat dahi.';

      case BodyMovement.raiseRightHand:
        matched = rightRaised;
        message = matched
            ? 'Tangan kanan berhasil diangkat!'
            : 'Silakan angkat tangan kanan.';

      case BodyMovement.raiseLeftHand:
        matched = leftRaised;
        message = matched
            ? 'Tangan kiri berhasil diangkat!'
            : 'Silakan angkat tangan kiri.';

      case BodyMovement.raiseBothHands:
        matched = leftRaised && rightRaised;
        message = matched
            ? 'Kedua tangan berhasil diangkat!'
            : 'Silakan angkat kedua tangan.';
    }

    return BodyMovementResult(
      detected: true,
      matched: matched,
      message: message,
    );
  }

  bool _isLandmarkValid(PoseLandmark? landmark) {
    return landmark != null && landmark.likelihood >= 0.6;
  }

  double _distance(PoseLandmark a, PoseLandmark b) {
    final dx = a.x - b.x;
    final dy = a.y - b.y;

    return math.sqrt(dx * dx + dy * dy);
  }

  Future<void> close() async {
    if (_isClosed) return;

    _isClosed = true;
    await _detector.close();
  }
}

class BodyMovementResult {
  final bool detected;
  final bool matched;
  final String message;

  const BodyMovementResult({
    required this.detected,
    required this.matched,
    required this.message,
  });
}

import 'dart:math';

import 'pose_detection_service.dart';

class MovementChallengeService {
  final Random _random = Random();

  BodyMovement? _previousMovement;

  BodyMovement generateChallenge() {
    final movements = BodyMovement.values
        .where((movement) => movement != _previousMovement)
        .toList();

    final selected = movements[_random.nextInt(movements.length)];

    _previousMovement = selected;

    return selected;
  }

  String getInstruction(BodyMovement movement) {
    switch (movement) {
      case BodyMovement.salute:
        return 'Silakan lakukan gerakan hormat';

      case BodyMovement.raiseRightHand:
        return 'Silakan angkat tangan kanan';

      case BodyMovement.raiseLeftHand:
        return 'Silakan angkat tangan kiri';

      case BodyMovement.raiseBothHands:
        return 'Silakan angkat kedua tangan';
    }
  }

  void reset() {
    _previousMovement = null;
  }
}

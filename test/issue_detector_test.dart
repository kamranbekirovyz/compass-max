import 'package:compass_max/compass_max.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const IssueDetector detector = IssueDetector();

  Set<CompassIssue> detect({
    CompassInterference interference = CompassInterference.none,
    CompassSensorAccuracy sensorAccuracy = CompassSensorAccuracy.high,
    double? accuracyDegrees = 8,
    double pitch = 0,
    double? speed,
  }) {
    return detector.detect(
      interference: interference,
      sensorAccuracy: sensorAccuracy,
      accuracyDegrees: accuracyDegrees,
      pitch: pitch,
      speedMetersPerSecond: speed,
    );
  }

  test('a healthy reading has no issues', () {
    expect(detect(), isEmpty);
  });

  group('calibration', () {
    test('is asked for on a low sensor level', () {
      expect(
        detect(sensorAccuracy: CompassSensorAccuracy.low),
        contains(CompassIssue.needsCalibration),
      );
    });

    test('is asked for on an unreliable sensor level', () {
      expect(
        detect(sensorAccuracy: CompassSensorAccuracy.unreliable),
        contains(CompassIssue.needsCalibration),
      );
    });

    test('is not asked for at medium, which is good enough', () {
      expect(
        detect(sensorAccuracy: CompassSensorAccuracy.medium),
        isEmpty,
      );
    });

    test('is asked for on a wide reported error', () {
      expect(
        detect(accuracyDegrees: 30),
        contains(CompassIssue.needsCalibration),
      );
    });

    test('is not asked for just because the heading is moving', () {
      // A heading wanders as much when the user turns the phone as when the
      // sensor is bad, so jitter must never reach this decision. Tilting the
      // phone used to produce a calibration prompt on a healthy compass.
      expect(
        detect(sensorAccuracy: CompassSensorAccuracy.high, accuracyDegrees: 8),
        isEmpty,
      );
    });

    test('is suppressed while the field is polluted', () {
      // Calibrating inside a bad field stores a worse estimate than before.
      final Set<CompassIssue> issues = detect(
        interference: CompassInterference.severe,
        sensorAccuracy: CompassSensorAccuracy.unreliable,
      );

      expect(issues, contains(CompassIssue.magneticInterference));
      expect(issues, isNot(contains(CompassIssue.needsCalibration)));
    });
  });

  group('interference', () {
    test('standing still reports the fixable case', () {
      expect(
        detect(interference: CompassInterference.severe),
        contains(CompassIssue.magneticInterference),
      );
    });

    test('mild interference is not an issue on its own', () {
      expect(detect(interference: CompassInterference.mild), isEmpty);
    });
  });

  group('speed', () {
    test('is reported on its own, without any interference', () {
      expect(detect(speed: 20), <CompassIssue>{CompassIssue.movingFast});
    });

    test('is not reported at walking pace', () {
      expect(detect(speed: 1.4), isEmpty);
    });

    test('is reported alongside interference', () {
      expect(
        detect(interference: CompassInterference.severe, speed: 20),
        <CompassIssue>{
          CompassIssue.magneticInterference,
          CompassIssue.movingFast,
        },
      );
    });

    test('is not reported when no speed is fed', () {
      expect(detect(), isEmpty);
    });
  });

  group('tilt', () {
    test('is reported past the threshold', () {
      expect(detect(pitch: 40), contains(CompassIssue.phoneNotFlat));
    });

    test('is not reported for a phone lying flat', () {
      expect(detect(pitch: 10), isEmpty);
    });

    test('is reported alongside interference', () {
      expect(
        detect(pitch: 40, interference: CompassInterference.severe),
        <CompassIssue>{
          CompassIssue.phoneNotFlat,
          CompassIssue.magneticInterference,
        },
      );
    });
  });

  test('blocking is only ever earned by a measurement', () {
    expect(CompassIssue.magneticInterference.isBlocking, isTrue);
    expect(CompassIssue.movingFast.isBlocking, isFalse);
    expect(CompassIssue.needsCalibration.isBlocking, isFalse);
    expect(CompassIssue.phoneNotFlat.isBlocking, isFalse);
  });
}

import 'package:compass_max/compass_max.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final DateTime start = DateTime(2026, 1, 1);

  List<CompassIssue> feed(
    IssueDebouncer debouncer,
    Set<CompassIssue> candidates,
    Duration after,
  ) {
    return debouncer.update(
      candidates: candidates,
      timestamp: start.add(after),
    );
  }

  test('a single bad sample shows nothing', () {
    final IssueDebouncer debouncer = IssueDebouncer();

    final List<CompassIssue> issues = feed(
      debouncer,
      <CompassIssue>{CompassIssue.magneticInterference},
      const Duration(milliseconds: 100),
    );

    expect(issues, isEmpty);
  });

  test('a sustained issue appears after the delay', () {
    final IssueDebouncer debouncer = IssueDebouncer();

    feed(
      debouncer,
      <CompassIssue>{CompassIssue.magneticInterference},
      Duration.zero,
    );

    expect(
      feed(
        debouncer,
        <CompassIssue>{CompassIssue.magneticInterference},
        const Duration(milliseconds: 1400),
      ),
      isEmpty,
    );

    expect(
      feed(
        debouncer,
        <CompassIssue>{CompassIssue.magneticInterference},
        const Duration(milliseconds: 1600),
      ),
      <CompassIssue>[CompassIssue.magneticInterference],
    );
  });

  test('a gap in a bad run restarts the countdown', () {
    final IssueDebouncer debouncer = IssueDebouncer();

    feed(
      debouncer,
      <CompassIssue>{CompassIssue.needsCalibration},
      Duration.zero,
    );
    feed(debouncer, <CompassIssue>{}, const Duration(milliseconds: 1000));

    expect(
      feed(
        debouncer,
        <CompassIssue>{CompassIssue.needsCalibration},
        const Duration(milliseconds: 1600),
      ),
      isEmpty,
    );
  });

  test('clears faster than it appears', () {
    final IssueDebouncer debouncer = IssueDebouncer();

    feed(
      debouncer,
      <CompassIssue>{CompassIssue.needsCalibration},
      Duration.zero,
    );
    feed(
      debouncer,
      <CompassIssue>{CompassIssue.needsCalibration},
      const Duration(milliseconds: 2000),
    );
    feed(debouncer, <CompassIssue>{}, const Duration(milliseconds: 2100));

    expect(
      feed(debouncer, <CompassIssue>{}, const Duration(milliseconds: 3200)),
      isEmpty,
    );
  });

  test('issues are sorted most severe first', () {
    final IssueDebouncer debouncer = IssueDebouncer();

    const Set<CompassIssue> candidates = <CompassIssue>{
      CompassIssue.phoneNotFlat,
      CompassIssue.needsCalibration,
      CompassIssue.magneticInterference,
    };

    feed(debouncer, candidates, Duration.zero);

    expect(
      feed(debouncer, candidates, const Duration(milliseconds: 2000)),
      <CompassIssue>[
        CompassIssue.magneticInterference,
        CompassIssue.needsCalibration,
        CompassIssue.phoneNotFlat,
      ],
    );
  });

  test('nothing is ever hidden by another issue', () {
    final IssueDebouncer debouncer = IssueDebouncer();

    const Set<CompassIssue> candidates = <CompassIssue>{
      CompassIssue.phoneNotFlat,
      CompassIssue.movingFast,
    };

    feed(debouncer, candidates, Duration.zero);

    expect(
      feed(debouncer, candidates, const Duration(milliseconds: 2000)),
      <CompassIssue>[
        CompassIssue.movingFast,
        CompassIssue.phoneNotFlat,
      ],
    );
  });

  test('each issue is timed independently', () {
    final IssueDebouncer debouncer = IssueDebouncer();

    feed(
      debouncer,
      <CompassIssue>{CompassIssue.needsCalibration},
      Duration.zero,
    );
    feed(
      debouncer,
      <CompassIssue>{CompassIssue.needsCalibration},
      const Duration(milliseconds: 1600),
    );

    // Tilt starts its own clock here, so it is not shown yet.
    final List<CompassIssue> issues = feed(
      debouncer,
      <CompassIssue>{CompassIssue.needsCalibration, CompassIssue.phoneNotFlat},
      const Duration(milliseconds: 1700),
    );

    expect(issues, <CompassIssue>[CompassIssue.needsCalibration]);
  });

  test('reset forgets everything', () {
    final IssueDebouncer debouncer = IssueDebouncer();

    feed(
      debouncer,
      <CompassIssue>{CompassIssue.magneticInterference},
      Duration.zero,
    );
    feed(
      debouncer,
      <CompassIssue>{CompassIssue.magneticInterference},
      const Duration(milliseconds: 2000),
    );
    debouncer.reset();

    expect(
      feed(
        debouncer,
        <CompassIssue>{CompassIssue.magneticInterference},
        const Duration(milliseconds: 2100),
      ),
      isEmpty,
    );
  });
}

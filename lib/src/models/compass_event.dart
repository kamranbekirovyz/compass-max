import 'compass_diagnostics.dart';
import 'compass_issue.dart';

/// One compass reading.
///
/// Three fields: a number you rotate a widget by, a list you translate, and a
/// bag you never open unless something is wrong.
///
/// [heading] is never null. When declination is unknown it falls back to the
/// magnetic heading rather than going missing, so callers never have to guard
/// the one value they always need.
class CompassEvent {
  const CompassEvent({
    required this.heading,
    required this.issues,
    required this.diagnostics,
  });

  /// Degrees clockwise from true north, `0..360`, smoothed.
  ///
  /// Already declination corrected, so it can be compared directly against a
  /// bearing calculated from coordinates.
  final double heading;

  /// What to tell the user, most severe first. Empty means say nothing.
  final List<CompassIssue> issues;

  final CompassDiagnostics diagnostics;

  /// False when there is positive evidence the heading is wrong.
  bool get isReliable {
    return !issues.any(
      (CompassIssue issue) {
        return issue.isBlocking;
      },
    );
  }

  /// The one issue worth a sentence of UI, or null when there is nothing to
  /// say.
  CompassIssue? get topIssue {
    return issues.isEmpty ? null : issues.first;
  }

  @override
  String toString() {
    return 'CompassEvent(heading: ${heading.toStringAsFixed(1)}, '
        'issues: $issues)';
  }
}

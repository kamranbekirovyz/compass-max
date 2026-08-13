import '../models/compass_config.dart';
import '../models/compass_issue.dart';

/// Holds each issue steady so the UI never flickers.
///
/// A raw verdict changes several times a second. Binding a warning strip
/// straight to it would strobe. Each issue has to be true continuously before
/// it appears, and false continuously before it goes, longer to appear than
/// to go, so warnings are slow to arrive and quick to leave.
class IssueDebouncer {
  IssueDebouncer({
    this.thresholds = const CompassThresholds(),
  });

  final CompassThresholds thresholds;

  final Set<CompassIssue> _committed = <CompassIssue>{};
  final Map<CompassIssue, DateTime> _appearingSince = <CompassIssue, DateTime>{};
  final Map<CompassIssue, DateTime> _clearingSince = <CompassIssue, DateTime>{};

  /// Feeds the raw verdict for this sample and returns the issues to show,
  /// sorted most severe first.
  List<CompassIssue> update({
    required Set<CompassIssue> candidates,
    required DateTime timestamp,
  }) {
    for (final CompassIssue issue in CompassIssue.values) {
      final bool isCandidate = candidates.contains(issue);
      final bool isCommitted = _committed.contains(issue);

      if (isCandidate == isCommitted) {
        _appearingSince.remove(issue);
        _clearingSince.remove(issue);

        continue;
      }

      if (isCandidate) {
        _clearingSince.remove(issue);
        final DateTime since = _appearingSince[issue] ??= timestamp;

        if (timestamp.difference(since) >= thresholds.appearAfter) {
          _committed.add(issue);
          _appearingSince.remove(issue);
        }

        continue;
      }

      _appearingSince.remove(issue);
      final DateTime since = _clearingSince[issue] ??= timestamp;

      if (timestamp.difference(since) >= thresholds.clearAfter) {
        _committed.remove(issue);
        _clearingSince.remove(issue);
      }
    }

    return _sorted();
  }

  void reset() {
    _committed.clear();
    _appearingSince.clear();
    _clearingSince.clear();
  }

  List<CompassIssue> _sorted() {
    // Nothing the user does helps while they are moving inside a vehicle, so
    // telling them their phone is also tilted would be noise.
    if (_committed.contains(CompassIssue.compassUnusableHere)) {
      return const <CompassIssue>[CompassIssue.compassUnusableHere];
    }

    final List<CompassIssue> issues = _committed.toList()
      ..sort(
        (CompassIssue a, CompassIssue b) {
          return a.index.compareTo(b.index);
        },
      );

    return List<CompassIssue>.unmodifiable(issues);
  }
}

/// Everything the compass has to say about itself, in the form of things the
/// user could act on.
///
/// An empty issue list means there is nothing to tell them. Anything present
/// is worth one sentence of UI, and the list is sorted most severe first, so
/// showing `issues.first` and nothing else is a complete UI.
enum CompassIssue {
  /// The compass is measurably wrong and the user cannot fix it from where
  /// they are, because they are moving inside a metal box.
  compassUnusableHere,

  /// The magnetic field here does not match what the Earth's field should be,
  /// so the heading is wrong rather than merely imprecise.
  magneticInterference,

  /// The platform is unsure of its own calibration. A figure of eight usually
  /// fixes it, but not always, so this never blocks.
  needsCalibration,

  /// The device is tilted far enough that readings degrade.
  phoneNotFlat;

  /// True when there is positive evidence the heading is wrong.
  ///
  /// Only a measurement sets this. A platform reporting that it is unsure of
  /// its own calibration does not, which is why calibration is never blocking.
  bool get isBlocking {
    return this == CompassIssue.compassUnusableHere ||
        this == CompassIssue.magneticInterference;
  }
}

/// The raw field verdict. Lives in diagnostics; the UI reads [CompassIssue].
enum CompassInterference {
  none,
  mild,
  severe,

  /// The device does not report field strength, so no verdict is possible.
  unknown,
}

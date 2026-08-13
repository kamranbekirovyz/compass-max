## 0.1.0

First release.

- A heading, a debounced list of `CompassIssue`, and a `CompassDiagnostics` bag. Nothing else on the event.
- Four issues: `compassUnusableHere`, `magneticInterference`, `needsCalibration` and `phoneNotFlat`, sorted most severe first. Only the first two are blocking.
- Magnetic interference is detected by comparing the measured field magnitude against the strength predicted for the user's location.
- Calibration is never asked for while interference is present, since calibrating in a polluted field stores a worse estimate than the one it replaces.
- Android sensor fallback chain (`TYPE_HEADING` overlay, rotation vector, geomagnetic rotation vector, then accelerometer and magnetometer) so devices without a gyroscope keep working.
- Rotation vectors longer than four elements are truncated, which some devices require.
- Display rotation remapping, plus a second mapping for a device held upright.
- Headings are filtered on the unwrapped angle, so the needle does not rotate the long way round past north.
- On iOS the system heading calibration sheet is allowed to appear.
- `heading` is never null. Without a known declination it falls back to the magnetic heading and `diagnostics.isTrueNorth` reports false.
- Platform channel generated with pigeon. All judgement logic lives in Dart and is covered by unit tests.

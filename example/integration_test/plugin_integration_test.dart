import 'package:compass_max/compass_max.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

/// Runs on a connected device with `flutter test integration_test/`.
///
/// `flutter test` on its own cannot exercise any of this, since it runs on a
/// headless VM with no sensors. The unit tests cover the Dart logic. These
/// cover the rest, that the native side reports sane numbers on whatever
/// hardware they are pointed at.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('capabilities answer without throwing', (WidgetTester _) async {
    final CompassCapabilities capabilities = await CompassMax.capabilities();

    expect(capabilities.hasCompass, isTrue);
    expect(capabilities.bestAvailableSource, isNot(CompassSource.unknown));
  });

  testWidgets('readings arrive and stay in range', (WidgetTester _) async {
    await CompassMax.configure(
      location: const CompassLocation(latitude: 40.4093, longitude: 49.8671),
    );

    final List<CompassEvent> events = await CompassMax.events.take(20).toList();

    expect(events, hasLength(20));

    for (final CompassEvent event in events) {
      expect(event.heading.isNaN, isFalse);
      expect(event.heading, inInclusiveRange(0, 360));
      expect(event.diagnostics.magneticHeading, inInclusiveRange(0, 360));
      expect(event.diagnostics.confidence, inInclusiveRange(0, 100));
      expect(event.diagnostics.pitch, inInclusiveRange(-180, 180));
    }
  });

  testWidgets('the stream restarts after every listener leaves',
      (WidgetTester _) async {
    await CompassMax.events.first;
    await CompassMax.events.first;
  });
}

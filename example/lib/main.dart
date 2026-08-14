import 'dart:async';
import 'dart:math';

import 'package:compass_max/compass_max.dart';
import 'package:flutter/material.dart';

void main() {
  runApp(const ExampleApp());
}

class ExampleApp extends StatelessWidget {
  const ExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'compass_max',
      theme: ThemeData(
        colorSchemeSeed: Colors.teal,
        useMaterial3: true,
      ),
      home: const CompassPage(),
    );
  }
}

class CompassPage extends StatefulWidget {
  const CompassPage({super.key});

  @override
  State<CompassPage> createState() => _CompassPageState();
}

class _CompassPageState extends State<CompassPage> {
  StreamSubscription<CompassEvent>? _subscription;
  CompassCapabilities? _capabilities;
  CompassEvent? _event;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void dispose() {
    _subscription?.cancel();

    super.dispose();
  }

  Future<void> _start() async {
    final CompassCapabilities capabilities = await CompassMax.capabilities();

    if (!mounted) {
      return;
    }

    setState(() {
      _capabilities = capabilities;
    });

    if (!capabilities.hasCompass) {
      return;
    }

    await CompassMax.configure(
      location: const CompassLocation(latitude: 40.4093, longitude: 49.8671),
    );

    _subscription = CompassMax.events.listen(
      (CompassEvent event) {
        setState(() {
          _event = event;
        });
      },
      onError: (Object error) {
        setState(() {
          _error = error;
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('compass_max'),
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    final Object? error = _error;

    if (error != null) {
      return Center(child: Text('$error'));
    }

    final CompassCapabilities? capabilities = _capabilities;

    if (capabilities != null && !capabilities.hasCompass) {
      return const Center(child: Text('This device has no compass.'));
    }

    final CompassEvent? event = _event;

    if (event == null) {
      return const Center(child: CircularProgressIndicator());
    }

    return ListView(
      padding: const EdgeInsets.all(24),
      children: <Widget>[
        if (event.topCondition != null)
          _ConditionStrip(condition: event.topCondition!),
        const SizedBox(height: 24),
        _Dial(event: event),
        const SizedBox(height: 24),
        _Readout(event: event, capabilities: capabilities),
      ],
    );
  }
}

/// Which conditions this app treats as reason to distrust the needle. The plugin
/// only reports what it noticed; deciding is the app's job.
bool _dims(CompassCondition condition) {
  return condition == CompassCondition.magneticInterference;
}

class _ConditionStrip extends StatelessWidget {
  const _ConditionStrip({
    required this.condition,
  });

  final CompassCondition condition;

  @override
  Widget build(BuildContext context) {
    final String message = switch (condition) {
      CompassCondition.magneticInterference =>
        'Something magnetic is nearby. Move away from metal.',
      CompassCondition.movingFast =>
        "You're travelling. Vehicles bend the magnetic field.",
      CompassCondition.needsCalibration =>
        'Compass may be off. Move your phone in a figure 8.',
      CompassCondition.phoneNotFlat => 'Hold your phone flat.',
    };

    final Color color = _dims(condition) ? Colors.red : Colors.amber;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color),
      ),
      child: Text(message),
    );
  }
}

class _Dial extends StatelessWidget {
  const _Dial({
    required this.event,
  });

  final CompassEvent event;

  @override
  Widget build(BuildContext context) {
    final Color color = switch (event.topCondition) {
      null => Colors.green,
      final CompassCondition condition when _dims(condition) => Colors.red,
      _ => Colors.amber,
    };

    return Center(
      child: Container(
        width: 220,
        height: 220,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: color, width: 4),
        ),
        child: Transform.rotate(
          angle: -event.heading * pi / 180,
          child: Opacity(
            opacity: event.conditions.any(_dims) ? 0.3 : 1,
            child: const Icon(Icons.navigation, size: 96),
          ),
        ),
      ),
    );
  }
}

class _Readout extends StatelessWidget {
  const _Readout({
    required this.event,
    required this.capabilities,
  });

  final CompassEvent event;
  final CompassCapabilities? capabilities;

  @override
  Widget build(BuildContext context) {
    final CompassDiagnostics diagnostics = event.diagnostics;

    final List<(String, String)> rows = <(String, String)>[
      ('Heading', '${event.heading.toStringAsFixed(1)}°'),
      (
        'Conditions',
        event.conditions.isEmpty ? 'none' : event.conditions.join(', ')
      ),
      (
        'Reference',
        diagnostics.isTrueNorth ? 'true north' : 'magnetic north',
      ),
      ('Accuracy', diagnostics.accuracyLabel),
      ('Confidence', '${diagnostics.confidence}'),
      ('Interference', diagnostics.interference.name),
      (
        'Field',
        diagnostics.fieldStrength == null
            ? 'not reported'
            : '${diagnostics.fieldStrength!.toStringAsFixed(1)} µT '
                '(expected '
                '${diagnostics.expectedFieldStrength?.toStringAsFixed(1) ?? '?'})',
      ),
      ('Jitter', '${diagnostics.jitter.toStringAsFixed(1)}°'),
      ('Tilt', '${diagnostics.pitch.toStringAsFixed(0)}°'),
      ('Source', diagnostics.source.name),
      ('Gyroscope', '${capabilities?.hasGyroscope}'),
    ];

    return Column(
      children: <Widget>[
        for (final (String, String) row in rows)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Text(row.$1),
                Flexible(
                  child: Text(
                    row.$2,
                    textAlign: TextAlign.end,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

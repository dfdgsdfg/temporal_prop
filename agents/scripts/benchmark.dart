// Thin workspace alias delegating to `benchmark/temporal_benchmark.dart`.
//
// Usage: dart run agents/scripts/benchmark.dart [--quick] [--json]
import 'dart:io';

/// Launches `dart run benchmark/temporal_benchmark.dart` with forwarded [args].
Future<void> main(List<String> args) async {
  final process = await Process.start(Platform.resolvedExecutable, <String>[
    'run',
    'benchmark/temporal_benchmark.dart',
    ...args,
  ], mode: ProcessStartMode.inheritStdio);
  exit(await process.exitCode);
}

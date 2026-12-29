// Runs pure-Dart test suites on the Dart VM without the Flutter test engine.
//
// Usage: dart run agents/scripts/test_core.dart [test args...]
//
// `dart test` cannot resolve a Flutter-enabled workspace directly, so this
// script launches `package:test` with `.dart_tool/package_config.json`.
import 'dart:convert';
import 'dart:io';

/// Entry point for running Dart VM tests inside the workspace.
Future<void> main(List<String> args) async {
  final config = File('.dart_tool/package_config.json');
  if (!config.existsSync()) {
    stderr.writeln('Missing ${config.path}. Run `flutter pub get` first.');
    exit(2);
  }
  final decoded = jsonDecode(config.readAsStringSync()) as Map<String, Object?>;
  final rawPackages = decoded['packages'] as List<Object?>;
  final packages = rawPackages.cast<Map<String, Object?>>();
  final testPkg = packages.firstWhere(
    (p) => p['name'] == 'test',
    orElse: () {
      stderr.writeln('package:test is not resolved in ${config.path}.');
      exit(2);
    },
  );
  final rootUri = testPkg['rootUri']! as String;
  final root = config.absolute.parent.uri.resolve(
    rootUri.endsWith('/') ? rootUri : '$rootUri/',
  );
  final runner = File.fromUri(root.resolve('bin/test.dart'));
  final testArgs = args.isEmpty
      ? ['packages/temporal_prop_core/test', 'packages/temporal_prop/test']
      : args;

  var exitCodeResult = 1;
  try {
    final process = await Process.start(Platform.resolvedExecutable, [
      '--packages=${config.path}',
      runner.path,
      ...testArgs,
    ], mode: ProcessStartMode.inheritStdio);
    exitCodeResult = await process.exitCode;
  } on ProcessException catch (error) {
    stderr.writeln(error);
  }
  exit(exitCodeResult < 0 ? 1 : exitCodeResult);
}

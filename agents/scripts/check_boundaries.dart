// Enforces package dependency and import boundaries for temporal_prop.
//
// Usage: dart run agents/scripts/check_boundaries.dart
//
// Checks:
// 1. `packages/temporal_prop_core`: zero runtime `dependencies:`; no Flutter,
//    `dart:ui`, `temporal_prop`, or `temporal_prop_flutter` imports in `lib/`;
//    pure contract files (`contract.dart`, `formula.dart`, `trace.dart`,
//    `src/formula/**`, `src/trace/**`) do not import/export runtime monitor code.
// 2. `packages/temporal_prop`: runtime `dependencies:` is `temporal_prop_core`
//    only; no Flutter, `dart:ui`, `temporal_prop_flutter`, or
//    `temporal_prop_core/src/` imports/exports in `lib/`.
// 3. `packages/temporal_prop_flutter`: no cross-package `src/` imports in
//    `lib/`; pure-Dart model files (`models.dart`, `src/models/**`) do not
//    import/export `package:flutter/` or `dart:ui`.
// 4. Internal imports within `temporal_prop_core/lib/` and
//    `temporal_prop_flutter/lib/` are acyclic. (`temporal_prop/lib/` keeps
//    established mutual library pairs such as conditional export stubs and
//    split runner/model modules.)
import 'dart:io';

const _workspacePackages = <String>[
  'temporal_prop_core',
  'temporal_prop',
  'temporal_prop_flutter',
];

const _acyclicPackages = <String>[
  'temporal_prop_core',
  'temporal_prop_flutter',
];

final _directivePattern = RegExp(
  r'''^\s*(?:import|export)\s+['"]([^'"]+)['"]''',
  multiLine: true,
);

/// Verifies package dependency, barrel isolation, and import acyclicity rules.
void main() {
  final root = _findRepositoryRoot();
  final errors = <String>[];

  _checkCorePackage(root, errors);
  _checkMainPackage(root, errors);
  _checkFlutterPackage(root, errors);

  for (final pkg in _acyclicPackages) {
    _checkAcyclicImports(root, pkg, errors);
  }

  if (errors.isNotEmpty) {
    for (final error in errors) {
      stderr.writeln('ERROR: $error');
    }
    exitCode = 1;
    return;
  }

  stdout.writeln(
    'OK boundaries verified for ${_workspacePackages.length} packages '
    '(acyclic lib/ imports for ${_acyclicPackages.join(', ')})',
  );
}

void _checkCorePackage(Directory root, List<String> errors) {
  const pkg = 'temporal_prop_core';
  final runtimeDeps = _readRuntimeDeps(root, pkg, errors);
  if (runtimeDeps != null && runtimeDeps.isNotEmpty) {
    errors.add(
      'packages/$pkg/pubspec.yaml: expected zero runtime dependencies, '
      'found ${runtimeDeps.join(', ')}',
    );
  }

  for (final entry in _dartFiles(root, 'packages/$pkg/lib')) {
    final (rel, text) = entry;
    final isContract =
        rel == 'packages/$pkg/lib/contract.dart' ||
        rel == 'packages/$pkg/lib/formula.dart' ||
        rel == 'packages/$pkg/lib/trace.dart' ||
        rel.startsWith('packages/$pkg/lib/src/formula/') ||
        rel.startsWith('packages/$pkg/lib/src/trace/');

    for (final uri in _directives(text)) {
      if (uri.startsWith('package:flutter/') ||
          uri == 'dart:ui' ||
          uri.startsWith('package:temporal_prop/') ||
          uri.startsWith('package:temporal_prop_flutter/')) {
        errors.add('$rel: forbidden import/export $uri');
      }
      if (isContract &&
          (uri == 'runtime.dart' ||
              uri == 'temporal_prop_core.dart' ||
              uri == 'package:temporal_prop_core/runtime.dart' ||
              uri == 'package:temporal_prop_core/temporal_prop_core.dart' ||
              uri.contains('src/runtime/') ||
              uri.contains('../runtime/'))) {
        errors.add('$rel: pure contract MUST NOT import/export $uri');
      }
    }
  }
}

void _checkMainPackage(Directory root, List<String> errors) {
  const pkg = 'temporal_prop';
  final runtimeDeps = _readRuntimeDeps(root, pkg, errors);
  if (runtimeDeps != null) {
    final unexpected = runtimeDeps.difference({'temporal_prop_core'});
    if (unexpected.isNotEmpty || !runtimeDeps.contains('temporal_prop_core')) {
      errors.add(
        'packages/$pkg/pubspec.yaml: expected runtime dependency '
        'temporal_prop_core only, found ${runtimeDeps.join(', ')}',
      );
    }
  }

  for (final entry in _dartFiles(root, 'packages/$pkg/lib')) {
    final (rel, text) = entry;
    for (final uri in _directives(text)) {
      if (uri.startsWith('package:flutter/') ||
          uri == 'dart:ui' ||
          uri.startsWith('package:temporal_prop_flutter/') ||
          uri.startsWith('package:temporal_prop_core/src/')) {
        errors.add('$rel: forbidden import/export $uri');
      }
    }
  }
}

void _checkFlutterPackage(Directory root, List<String> errors) {
  const pkg = 'temporal_prop_flutter';
  final pubspec = File('${root.path}/packages/$pkg/pubspec.yaml');
  if (!pubspec.existsSync()) {
    errors.add('packages/$pkg/pubspec.yaml: file missing');
  }

  for (final entry in _dartFiles(root, 'packages/$pkg/lib')) {
    final (rel, text) = entry;
    final isPureModel =
        rel == 'packages/$pkg/lib/models.dart' ||
        rel.startsWith('packages/$pkg/lib/src/models/');

    for (final uri in _directives(text)) {
      if (uri.startsWith('package:temporal_prop/src/') ||
          uri.startsWith('package:temporal_prop_core/src/')) {
        errors.add('$rel: cross-package src/ import forbidden: $uri');
      }
      if (isPureModel &&
          (uri.startsWith('package:flutter/') || uri == 'dart:ui')) {
        errors.add('$rel: pure-Dart model MUST NOT import/export $uri');
      }
    }
  }
}

void _checkAcyclicImports(Directory root, String pkg, List<String> errors) {
  final libPath = 'packages/$pkg/lib';
  final libDir = Directory('${root.path}/$libPath');
  if (!libDir.existsSync()) return;

  final libRootUri = libDir.absolute.uri;
  final graph = <String, List<String>>{};
  final nodes = <String>{};

  for (final entry in _dartFiles(root, libPath)) {
    final (rel, text) = entry;
    nodes.add(rel);
    final fileUri = File('${root.path}/$rel').absolute.uri;
    final deps = <String>[];
    for (final uri in _directives(text)) {
      if (uri.startsWith('dart:')) continue;
      Uri? targetUri;
      if (uri.startsWith('package:$pkg/')) {
        targetUri = libRootUri.resolve(uri.substring('package:$pkg/'.length));
      } else if (!uri.startsWith('package:')) {
        targetUri = fileUri.resolve(uri);
      }
      if (targetUri == null) continue;
      final normalized = targetUri.normalizePath();
      if (!normalized.path.startsWith(libRootUri.normalizePath().path)) {
        continue;
      }
      final targetRel = normalized.path.substring(
        root.absolute.uri.normalizePath().path.length,
      );
      if (targetRel != rel && File('${root.path}/$targetRel').existsSync()) {
        deps.add(targetRel);
      }
    }
    graph[rel] = deps;
  }

  final visiting = <String>{};
  final visited = <String>{};
  final stack = <String>[];
  final reported = <String>{};

  void dfs(String node) {
    visiting.add(node);
    stack.add(node);
    for (final next in graph[node] ?? const <String>[]) {
      if (visiting.contains(next)) {
        final start = stack.indexOf(next);
        final cycle = [...stack.sublist(start), next].join(' -> ');
        if (reported.add(cycle)) {
          errors.add('packages/$pkg/lib: import cycle detected: $cycle');
        }
      } else if (!visited.contains(next)) {
        dfs(next);
      }
    }
    stack.removeLast();
    visiting.remove(node);
    visited.add(node);
  }

  final sortedNodes = nodes.toList()..sort();
  for (final node in sortedNodes) {
    if (!visited.contains(node)) {
      dfs(node);
    }
  }
}

List<(String rel, String text)> _dartFiles(Directory root, String subPath) {
  final dir = Directory('${root.path}/$subPath');
  if (!dir.existsSync()) return const [];
  final prefixLen = root.path.length + 1;
  final files = <(String, String)>[];
  for (final entity in dir.listSync(recursive: true)) {
    if (entity is! File || !entity.path.endsWith('.dart')) continue;
    final rel = entity.path.substring(prefixLen).replaceAll(r'\', '/');
    files.add((rel, entity.readAsStringSync()));
  }
  files.sort((a, b) => a.$1.compareTo(b.$1));
  return files;
}

Iterable<String> _directives(String text) =>
    _directivePattern.allMatches(text).map((m) => m.group(1)!);

Set<String>? _readRuntimeDeps(Directory root, String pkg, List<String> errors) {
  final pubspec = File('${root.path}/packages/$pkg/pubspec.yaml');
  if (!pubspec.existsSync()) {
    errors.add('packages/$pkg/pubspec.yaml: file missing');
    return null;
  }
  return _parseRuntimeDependencies(pubspec.readAsStringSync());
}

Set<String> _parseRuntimeDependencies(String yaml) {
  final deps = <String>{};
  var inDeps = false;
  for (final rawLine in yaml.split('\n')) {
    final line = rawLine.replaceFirst(RegExp(r'#.*$'), '').trimRight();
    if (line.trim().isEmpty) continue;
    if (!line.startsWith(' ') && !line.startsWith('\t')) {
      inDeps = line.trim() == 'dependencies:';
      continue;
    }
    if (!inDeps) continue;
    final match = RegExp(r'^  ([a-zA-Z0-9_]+):').firstMatch(line);
    if (match != null) {
      deps.add(match.group(1)!);
    }
  }
  return deps;
}

Directory _findRepositoryRoot() {
  var directory = File.fromUri(Platform.script).parent;
  while (directory.parent.path != directory.path) {
    if (Directory('${directory.path}/packages').existsSync() &&
        Directory('${directory.path}/specs').existsSync() &&
        Directory('${directory.path}/agents').existsSync()) {
      return directory;
    }
    directory = directory.parent;
  }
  throw StateError('Could not find repository root from ${Platform.script}');
}

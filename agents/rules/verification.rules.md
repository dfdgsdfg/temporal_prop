---
description: Verification workflow for temporal_prop packages, model checking, PBT, and benchmarks.
paths:
  - "packages/temporal_prop_core/lib/src/**"
  - "packages/temporal_prop/lib/src/**"
  - "packages/temporal_prop_flutter/lib/src/**"
  - "packages/**/test/**"
  - "agents/scripts/*.dart"
  - "specs/temporal/**"
  - "benchmark/**"
  - "verification/**"
globs:
  - "packages/temporal_prop_core/lib/src/**"
  - "packages/temporal_prop/lib/src/**"
  - "packages/temporal_prop_flutter/lib/src/**"
  - "packages/**/test/**"
  - "agents/scripts/*.dart"
  - "specs/temporal/**"
  - "benchmark/**"
  - "verification/**"
---

# Verification Workflow

Architecture and boundaries: [architecture spec](../../specs/temporal/architecture/spec.md).
Runtime monitor contract: [monitor spec](../../specs/temporal/monitor/spec.md).
Model checker and stateful PBT: [checker spec](../../specs/temporal/checker/spec.md).
Benchmarks and memory checks: [benchmark spec](../../specs/temporal/benchmark/spec.md).
CI pipeline: [ci.yml](../../.github/workflows/ci.yml).

This rule owns operating instructions. The canonical specs own properties,
bounds, and acceptance criteria.

## Select the boundary

Apply verification when changing shared package behavior, especially:

- formula AST, past-time evaluation, `TemporalRegistry`, or `assert`-only
  monitoring in `packages/temporal_prop_core/lib/src/`;
- `ModelChecker`, `TemporalRefinement`, `Gen`, `forAll`, stateful PBT,
  parallel runners, benchmarks, or `temporal_hunt` in
  `packages/temporal_prop/lib/src/`;
- widget observers, `TemporalAsyncZone`, `TemporalAllocationTracker`,
  pure-Dart Flutter models, or `widgetPropertyTest` in
  `packages/temporal_prop_flutter/lib/src/`;
- package dependency boundaries or spec cross-references.

Do not require a formal model for a documentation-only or example-only change.

## Environment and execution

Use the workspace Dart and Flutter toolchain pinned in `.mise.toml`. Run
`flutter pub get` once before invoking the Dart VM test runner.

```sh
dart analyze
dart run agents/scripts/test_core.dart packages/temporal_prop_core/test
dart run agents/scripts/test_core.dart packages/temporal_prop/test
flutter test packages/temporal_prop_flutter/test
dart run agents/scripts/test_core.dart examples/membership_episode_example/test
dart run agents/scripts/test_core.dart verification/test
dart run agents/scripts/check_boundaries.dart
dart run agents/scripts/validate_specs.dart --final
dart run agents/scripts/benchmark.dart --quick
```

`dart test` cannot resolve a Flutter-enabled workspace directly, and
`flutter test` runs on the Flutter engine. Use `agents/scripts/test_core.dart`
(or `tool/test_core.dart` in CI) so pure-Dart suites run on the Dart VM.

TLC differential tests under `verification/test/` require Java 11+ and the
pinned TLC jar declared in `verification/toolchain.lock.json`.

## Verification workflow

1. Read the owning requirement and spec before changing a boundary.
2. Add a failing regression test for a discovered behavior bug before fixing
   the implementation.
3. Keep `TemporalSpec` immutable during PBT and `temporal_hunt` loops. Evolve
   only the generator, not the oracle.
4. Promote confirmed shrunk JSON counterexamples into permanent `dart test`
   regression tests using `TemporalCounterexampleRecord.fromJsonString` and
   `replayCounterexample`.
5. Keep release AOT zero-cost tree-shaking intact. Verify sentinel absence with
   `packages/temporal_prop_core/test/release_zero_cost_test.dart` when changing
   `TemporalRegistry`, `TemporalHostMixin`, or `temporal_prop_core/lib/`.
6. For long-lived containers and monitors, check post-disposal heap
   reachability with `DisposalLeakTracker` (`notGced`) or
   `memoryRetentionPropertyTest` (`maxGrowth: 0`). Cover repeated child
   teardown, held post-disposal handles, partial-detach errors, out-of-order
   detach, and late attach during disposal.
7. Keep `dart run agents/scripts/check_boundaries.dart` and
   `dart run agents/scripts/validate_specs.dart --final` green after moving
   files, editing imports, or updating specs.

## Interpret results

- Passing unit, widget, and PBT tests provide evidence only for their stated
  fixtures, seeds, bounds, and platform assumptions.
- A timeout, tool error, skipped test, or unfinished exploration is incomplete
  evidence, not a pass.
- Report finite bounds and assumptions (`states`, `transitions`, `maxDepth`,
  `seed`, `runs`).

## Performance verification

Follow the [benchmark and memory spec](../../specs/temporal/benchmark/spec.md)
when adding benchmarks or performance assertions.

- Run throughput and latency benchmarks directly against the target package
  with fixed topologies, warmup, and release AOT or assertion-disabled
  execution.
- Generate benchmark inputs with `Gen.generate` only during setup before
  starting timers.
- Do not place `forAll`, `temporalPropertyTest`, `TemporalMonitor`, or
  `ShrinkTree` shrinking inside timed `Stopwatch` loops.
- Assert deterministic operation counters (edge visits, step counts) rather than
  wall-clock limits inside `temporal_prop` property tests.

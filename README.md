# temporal_prop

TLA+-style explicit-state model checking, stateful property-based testing (PBT)
with shrinking, and runtime temporal monitoring for Dart and Flutter.

## Packages

| Package | Description | pub.dev | README |
|---|---|---|---|
| `temporal_prop_core` | Zero-dep pure-Dart temporal contracts and `assert`-guarded runtime monitor | [pub.dev](https://pub.dev/packages/temporal_prop_core) | [README](packages/temporal_prop_core/README.md) |
| `temporal_prop` | Pure-Dart `ModelChecker` (BFS/Tarjan SCC/WF/SF), stateful PBT + shrinking, `notGced` leak tracker, and `temporal_hunt` | [pub.dev](https://pub.dev/packages/temporal_prop) | [README](packages/temporal_prop/README.md) |
| `temporal_prop_flutter` | Flutter `WidgetTester` PBT, 300ms route-pop & double-modal guards, `TemporalAsyncZone`, and controller leak tracking | [pub.dev](https://pub.dev/packages/temporal_prop_flutter) | [README](packages/temporal_prop_flutter/README.md) |

## Examples & Verification

- **End-to-end ViewModel pilot**: [examples/membership_episode_example](examples/membership_episode_example)
- **Performance & zero-cost release benchmarks**: [benchmark/temporal_benchmark.dart](benchmark/temporal_benchmark.dart)
- **Architecture & specs**: [specs/temporal/architecture/spec.md](specs/temporal/architecture/spec.md)

## Running Tests Locally

```sh
flutter pub get
dart analyze
dart run tool/test_core.dart packages/temporal_prop_core/test
dart run tool/test_core.dart packages/temporal_prop/test
flutter test packages/temporal_prop_flutter/test
dart run tool/test_core.dart examples/membership_episode_example/test
```

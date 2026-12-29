---
description: Core guidance for the temporal_prop Dart packages and Flutter adapter
globs: "**/*"
alwaysApply: true
---

# AGENTS.md

`temporal_prop` unifies TLA+-style explicit-state model checking, stateful
property-based testing with shrinking, and `assert`-guarded runtime temporal
monitoring for Dart and Flutter. Keep `temporal_prop_core` zero-dependency and
pure Dart, keep `temporal_prop` independent of Flutter, and treat
`temporal_prop_flutter` as a thin Flutter adapter over public APIs.

## Requirement Levels (RFC 2119)

This document, related agent guidance (`@agents/**/*.md`), and canonical specs
(`@specs/**/*.md`) use uppercase keywords per
[RFC 2119](https://www.ietf.org/rfc/rfc2119.txt):

| Keyword                      | Meaning                                                            |
| ---------------------------- | ------------------------------------------------------------------ |
| **MUST** / **REQUIRED**      | Absolute requirement                                               |
| **MUST NOT**                 | Absolute prohibition                                               |
| **SHOULD** / **RECOMMENDED** | Strong recommendation; valid reasons may exist to deviate          |
| **SHOULD NOT**               | Strong discouragement; valid reasons may exist to do it            |
| **MAY** / **OPTIONAL**       | Truly optional                                                     |
| **ASK** / **DIRECTIONAL**    | Project workflow extension: obtain user confirmation before acting |

RFC keywords are normative only when uppercase. Canonical specs use
**MUST** / **MUST NOT**, **SHOULD** / **SHOULD NOT**, and **MAY** /
**OPTIONAL** for accepted product and technical contracts. **ASK** /
**DIRECTIONAL** is reserved for agent workflow guidance; unresolved spec
choices belong in `Open Questions` instead.

## Writing Standard (ASD-STE100-based)

English prose in this document, agent guidance (`@agents/**/*.md`), and
canonical specs (`@specs/**/*.md`) **SHOULD** follow these rules, based on the
writing rules of ASD-STE100 Simplified Technical English. Apply them to new or
changed text. Do not rewrite existing documents only for style.

- Write one instruction or one fact in each sentence.
- Keep procedural sentences to 20 words or fewer. Keep descriptive sentences to
  25 words or fewer.
- Use the active voice. Write procedures in the imperative.
- Use one word for one meaning. Do not use synonyms for a defined term.
- Do not use phrasal verbs when a single verb is clear (`remove`, not `get rid of`).
- Do not start a sentence with `it` or `this` when the referent is unclear.
  Name the subject.
- Do not omit articles (`a`, `an`, `the`) in prose sentences.
- Keep one topic in each paragraph.

Exceptions:

- RFC 2119 keywords keep the meanings above. STE dictionary limits do not
  apply to them.
- Code identifiers, technical names, product names, and quoted UI copy are
  exempt from STE vocabulary limits.
- Headings, table cells, and bullet fragments **MAY** omit articles and full
  sentence structure.
- Do not require full STE dictionary compliance. Agents cannot verify it
  reliably.

Language choice and document-specific style: [documentation rules](agents/rules/documentation.rules.md).

### Code comments

Write inline comments (`//`) only for non-obvious reasons: invariants, external
constraints, recurring pitfalls, or rule exceptions. Do not narrate what clear
code or names already show. Public API doc comments (`///`) follow
`public_member_api_docs`. Language choice follows
[documentation rules](agents/rules/documentation.rules.md#language-policy).

## Scope and ownership

The [project architecture](specs/temporal/architecture/spec.md) defines the
package split and release AOT isolation rules.

- `packages/temporal_prop_core/` owns zero-dependency pure-Dart temporal
  contracts (`contract.dart`: `formula/` + `trace/`) and the `assert`-guarded
  runtime monitor (`TemporalMonitor`, `TemporalRegistry`, `TemporalHostMixin`,
  `TemporalTestZone`). It MUST NOT depend on Flutter or external packages.
- `packages/temporal_prop/` owns pure-Dart verification harnesses over
  `temporal_prop_core`: `ModelChecker` (BFS/Tarjan SCC/WF/SF), stateful PBT
  with 3-axis shrinking, stateless `Gen<T>`/`forAll`, `TemporalRefinement`,
  parallel isolate runners, benchmarks, leak tracking, and `temporal_hunt` CLI.
  It MUST NOT depend on Flutter.
- `packages/temporal_prop_flutter/` owns the Flutter lifecycle adapter:
  `TemporalWidgetScope`, `TemporalNavigatorObserver`, `TemporalAsyncZone`,
  `TemporalAllocationTracker`, `widgetPropertyTest`, preview widgets, and
  pure-Dart Flutter models (`models.dart`).
- `examples/membership_episode_example/` owns the end-to-end ViewModel pilot.
- `specs/temporal/` owns canonical specs (`architecture/`, `benchmark/`,
  `bridge/`, `checker/`, `generators/`, `modules/`, `monitor/`, `parallel/`,
  `scenarios/`).

## Entry points

- Core contracts: `packages/temporal_prop_core/lib/contract.dart`
- Core runtime: `packages/temporal_prop_core/lib/temporal_prop_core.dart`
- Main library: `packages/temporal_prop/lib/temporal_prop.dart` (plus
  `gen.dart`, `pbt.dart`, `model_checker.dart`, `stdlib.dart`, `packs.dart`,
  `bridge.dart`, `parallel.dart`, `benchmark.dart`, `tooling.dart`)
- Flutter models (pure Dart): `packages/temporal_prop_flutter/lib/models.dart`
- Flutter adapter: `packages/temporal_prop_flutter/lib/temporal_prop_flutter.dart`
- CLI executable: `packages/temporal_prop/bin/temporal_hunt.dart`
  (alias: `agents/scripts/temporal_hunt.dart`)
- Benchmarks: `benchmark/temporal_benchmark.dart`
  (alias: `agents/scripts/benchmark.dart`)
- Differential verification: `verification/test/tlc_differential_test.dart`
- Tests: `packages/temporal_prop_core/test/`, `packages/temporal_prop/test/`,
  `packages/temporal_prop_flutter/test/`,
  `examples/membership_episode_example/test/`, and `verification/test/`

## Durable invariants

- `temporal_prop_core` MUST keep zero runtime dependencies (`dependencies: {}`).
- `contract.dart`, `formula.dart`, and `trace.dart` MUST NOT import runtime
  monitor code (`runtime.dart` or `src/runtime/`).
- Runtime monitoring via `TemporalRegistry` and `TemporalHostMixin` MUST stay
  inside `assert(...)` blocks so release AOT builds eliminate overhead.
- `TemporalRegistry.enabled` defaults to `false` outside `TemporalTestZone`,
  `temporalPropertyTest`, and `widgetPropertyTest`.
- `temporal_prop` and `temporal_prop_flutter/lib/models.dart` MUST NOT depend
  on Flutter or `dart:ui`.
- Keep `TemporalSpec` immutable during PBT and `temporal_hunt` runs. Evolve
  only the generator, never the oracle.

## Verification

Run checks relevant to the changed package:

```sh
dart format --output=none --set-exit-if-changed .
dart analyze
dart run agents/scripts/validate_specs.dart --final
dart run agents/scripts/check_boundaries.dart
dart run agents/scripts/test_core.dart packages/temporal_prop_core/test
dart run agents/scripts/test_core.dart packages/temporal_prop/test
flutter test packages/temporal_prop_flutter/test
dart run agents/scripts/test_core.dart examples/membership_episode_example/test
dart run agents/scripts/test_core.dart verification/test
dart run agents/scripts/benchmark.dart --quick
```

[CI](.github/workflows/ci.yml) runs formatting, analysis, package tests,
examples, and `pub publish --dry-run` on each push to `main` and each pull
request. Run `dart format .` before a commit. Use
[`agents/rules/verification.rules.md`](agents/rules/verification.rules.md) for
verification and evidence rules.

## Release

Published packages are tagged per package under `.github/workflows/`:

1. Update `version` in `pubspec.yaml` and move `## Unreleased` entries in
   `CHANGELOG.md` under that version.
2. Commit, push `main`, and wait for CI to pass.
3. Push foundational tags first: `temporal_prop_core/v<version>`, then
   `temporal_prop/v<version>`, then `temporal_prop_flutter/v<version>`.

## Documentation boundaries

| Topic | Rule |
|---|---|
| Concise documentation | [documentation.rules.md](agents/rules/documentation.rules.md) |
| Durable memory | [documentation_memory.rules.md](agents/rules/documentation_memory.rules.md) |
| arc42, C4, requirements, gaps, ADRs | [documentation_spec.rules.md](agents/rules/documentation_spec.rules.md) |
| Verification and evidence | [verification.rules.md](agents/rules/verification.rules.md) |

Tool entry points and relative aliases are documented in
[agents/README.md](agents/README.md).

- Read the applicable rule in [`agents/rules/`](agents/rules) before changing
  a cross-cutting convention.
- `AGENTS.md` files are concise operating indexes: scope, entry points, local
  caveats, checks, and references.
- `agents/rules/` stores reusable constraints and pitfalls.
- Canonical specs store requirements, current design, verified gaps, and
  accepted decision history; temporary execution notes belong in a local
  `plan.md` or `agents/scratchpads/`.

## Session workflow

Make the smallest change that satisfies the request and verify it at the
appropriate package boundary. Avoid parallel edits touching overlapping files.
Preserve source provenance when documenting prior art or external standards.

# Agent bootstrap

[AGENTS.md](../AGENTS.md) is the shared project entry point.
[Documentation rules](rules/documentation_spec.rules.md) own authoring conventions;
[the architecture spec](../specs/temporal/architecture/spec.md) owns package
boundaries and invariants.

## Shared paths

| Consumer | Entry point | Target |
|---|---|---|
| Codex | `AGENTS.md` | Canonical project instructions, read natively |
| Claude Code | `CLAUDE.md` | `AGENTS.md` |
| Gemini | `GEMINI.md` | `AGENTS.md` |
| Zed | `.rules` | `AGENTS.md` (compatible project instructions) |
| Claude rules | `.claude/rules` | `../agents/rules` |
| Codex local skills | `.agents/skills` | `../agents/skills` |
| Reference-layout compatibility | `.codex/skills` | `../agents/skills` |
| Claude local skills | `.claude/skills` | `../agents/skills` |

Every alias is relative and resolves within this repository. `agents/skills/`
hosts workspace-scoped skills (currently `temporal-hunt`). Publishable package
skills live under `packages/*/skills/`.

## Rules and validator

`documentation_spec.rules.md` routes spec authoring to the shared contract and
one rule per artifact (`documentation_spec_*.rules.md`).
The rules use arc42, C4, requirement and verification IDs, known-gap fields,
and the ADR decision grammar.

The validator lives at `agents/scripts/validate_specs.dart`. Canonical topics
under `specs/temporal/` require the full requirements/spec/log triad. The
validator enforces ID uniqueness, prefix ownership, ID anchors, ID links, and
cross-references per
[the traceability rule](rules/documentation_spec_traceability.rules.md#id-anchors-and-links).

## Validate

```sh
dart run agents/scripts/validate_specs.dart --final
dart run agents/scripts/check_boundaries.dart
dart analyze
```

Check links after moving shared directories. Local plans and agent memory are
ignored by Git; canonical rules, scripts, specs, and aliases are shareable.

## Tests, hunting, and benchmarks

```sh
dart run agents/scripts/test_core.dart packages/temporal_prop_core/test
dart run agents/scripts/test_core.dart packages/temporal_prop/test
flutter test packages/temporal_prop_flutter/test
dart run agents/scripts/test_core.dart examples/membership_episode_example/test
dart run agents/scripts/temporal_hunt.dart --help
dart run agents/scripts/benchmark.dart --quick
```

`tool/test_core.dart` remains available as the CI script entry point.
`agents/scripts/test_core.dart` provides the matching Dart VM test launcher
under `agents/scripts/`.

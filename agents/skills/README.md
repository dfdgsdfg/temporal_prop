# Repository skills

Shared location for workspace-owned skills. Each skill lives in its own
directory with a `SKILL.md`; reusable rules live in `agents/rules/`, and
repository validators and helpers live in `agents/scripts/`.

- [`temporal-hunt`](temporal-hunt/SKILL.md) — workspace workflow for running
  inductive PBT hill-climbing with `agents/scripts/temporal_hunt.dart`.

Publishable consumer skills ship inside each package under `packages/*/skills/`:

- `packages/temporal_prop/skills/temporal-prop-hunt`
- `packages/temporal_prop/skills/temporal-prop-modeling`
- `packages/temporal_prop/skills/temporal-prop-generators`
- `packages/temporal_prop/skills/temporal-prop-contracts`
- `packages/temporal_prop_flutter/skills/temporal-prop-flutter-lifecycle`

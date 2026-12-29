---
name: temporal-prop-generators
description: >-
  Author pure-Dart Gen<T> generators, stateless forAll/forAllGuided/forAllParallel
  properties, stateful TemporalGenerator and PbtAction strategies, and
  Gen-seeded benchmarks with temporal_prop. Use when building composite or
  dependent test data, avoiding Gen.where exhaustion, tuning 3-axis shrinking,
  or checking property vacuity.
---

# Generators & Property Testing (`temporal_prop`)

Use this guide when writing stateless or stateful generators with
`package:temporal_prop/gen.dart`, `package:temporal_prop/pbt.dart`, or
`package:temporal_prop/temporal_prop.dart`.

## 1. Built-in `Gen<T>` Factories

| Category | Factories |
|---|---|
| Primitives | `constant`, `boolean`, `integer`, `doubleValue`, `string`, `bytes` |
| Domain types | `enumValue`, `dateTime`, `duration`, `bigInt`, `identifier`, `slug`, `uuid`, `email`, `uri`, `jsonValue`, `jsonObject` |
| Choices | `constantFrom`, `oneOf`, `frequency` |
| Collections | `list`, `set`, `mapOf` |
| Size / recursion | `sized`, `recursive` |

## 2. Compose Complex Values Constructively

Prefer constructive combinators over post-hoc filtering so generated values
stay valid by construction and shrink cleanly:

- **Fixed records / DTOs**: Use `Gen.combine2` through `Gen.combine8` with
  `.map(...)` for component-wise shrinking.
- **Dependent fields**: Use `.flatMap(...)` so inner bounds depend on the outer
  sampled value and shrinking keeps invariants intact.
- **Optional & weighted branches**: Use `.nullable(nullProbability: 0.2)`,
  `Gen.oneOf(...)`, or `Gen.frequency([(weight, gen), ...])`.
- **Recursive trees / ASTs**: Use `Gen.recursive(base: ..., step: (self, depth) => ..., maxDepth: 4)`
  or `Gen.sized((size) => ...)` to bound depth cleanly.
- **Domain wrappers**: Map primitives directly into Dart 3 `extension type`s
  or `enum`s (`Gen.integer(min: 1, max: 9).map(RequestId.new)`).

```dart
enum AccountTier { free, pro, enterprise }

typedef QuotaSample = ({AccountTier tier, int quota, int used, String slug});

final Gen<QuotaSample> quotaSampleGen = Gen.combine3(
  Gen.enumValue(AccountTier.values),
  Gen.integer(min: 1, max: 100),
  Gen.slug(minLength: 2, maxLength: 12),
).flatMap((tuple) {
  final (tier, quota, slug) = tuple;
  return Gen.integer(min: 0, max: quota)
      .map((used) => (tier: tier, quota: quota, used: used, slug: slug));
});
```

### Avoid `Gen.where` Exhaustion

`Gen.where(predicate, maxFilterAttempts: 200)` throws
`GeneratorFilterExhaustedError` when valid samples are rare.

```dart
// Avoid: sparse filter exhausts retries and breaks shrinking.
final badEven = Gen.integer(min: 0, max: 1000).where((n) => n % 50 == 0);

// Prefer: build only valid values directly.
final goodStep = Gen.integer(min: 0, max: 20).map((k) => k * 50);
```

`Gen.set` and `Gen.mapOf` also throw `GeneratorFilterExhaustedError` when
`minLength` exceeds the unique values the element or key generator can produce.

## 3. Stateless Property Testing (`forAll` Family)

- `forAll(gen, (value) { ... })` — synchronous trials with Rose-tree shrinking
  (throws `StatelessPropertyFailure<T>`).
- `forAllAsync(gen, (value) async { ... })` — asynchronous trials.
- `forAllGuided(gen, (value, ctx) async { ... }, requireClassified: [...])` —
  records `ctx.classify(label)` and `ctx.tag(category, value)` histograms and
  throws `PropertyVacuityFailure` if any required label has zero hits.
- `forAllParallel` / `forAllGuidedParallel` — deterministic seed-partitioned
  multi-isolate execution (requires top-level or `static` `buildGen` and
  `property`).

```dart
final report = await forAllGuided<QuotaSample>(
  quotaSampleGen,
  (sample, ctx) {
    ctx.classify(sample.tier.name);
    ctx.tag('bucket', sample.used == sample.quota ? 'full' : 'partial');
    assert(sample.used >= 0 && sample.used <= sample.quota);
  },
  runs: 200,
  seed: 2026,
  requireClassified: const ['free', 'pro', 'enterprise'],
);
```

## 4. Stateful Generators & 3-Axis Shrinking (`TemporalGenerator`)

Pair `TemporalGenerator.withInitialState` (axis 1: initial-state Rose tree)
with `PbtAction.withInput` (axis 2: payload Rose tree) and DDMin step removal
(axis 3: action sequence):

| Constructor | Use when |
|---|---|
| `PbtAction.sync(name, (vm) => ...)` | Synchronous mutation or tear-off (never pass `async`) |
| `PbtAction.async(name, (vm, rng) async => ...)` | Fire-and-forget async command interleaved by `AsyncFuzzController` |
| `PbtAction(name: ..., run: (vm, rng, fuzz) => ...)` | Direct `fuzz.schedule(...)` control |
| `PbtAction.guided(name: ..., run: (vm, ctx) => ...)` | Observing `ctx.classify` / `ctx.tag` alongside `ctx.rng` and `ctx.fuzz` |
| `PbtAction.withInput<VM, A>(name: ..., input: Gen<A>, run: (vm, value, ctx) => ...)` | Shrinkable typed payload per step |

```dart
final gen = TemporalGenerator.withInitialState<QuotaHost, QuotaSample>(
  name: 'QuotaGenerator',
  initialState: quotaSampleGen,
  initialStateSize: 32,
  create: (init, rng, fuzz) => QuotaHost(init),
  actions: [
    PbtAction.withInput<QuotaHost, int>(
      name: 'Consume',
      input: Gen.integer(min: 1, max: 25),
      weight: 3,
      guard: (h) => h.remaining > 0,
      run: (h, amount, ctx) {
        ctx.classify('consume');
        h.consume(amount);
      },
    ),
    PbtAction.sync('Reset', (h) => h.reset()),
  ],
  dispose: (h) => h.dispose(),
  requireTriggered: const ['UsedWithinQuota'],
);
```

Run strategies with:

- `temporalPropertyTest(create: ..., actions: ..., ...)` for inline `dart test`
  cases.
- `runTemporalGenerator(gen, runs: 100, maxSteps: 25, seed: 2026)` for
  `TemporalGeneratorRunResult` JSON reports and `temporal_hunt`.
- `runTemporalGeneratorParallel(buildGenerator: buildQuotaGen, ...)` with a
  top-level or `static` factory for isolate-parallel execution.
- `gen.copyWith(...)` to tune weights, actions, `interleaving`, or
  `asyncErrorProbability` during `temporal_hunt` iterations.

## 5. `Gen`-Seeded Benchmarks & Complexity Gates

- Use `BenchmarkCase.withInput(input: gen, body: (value) { ... })` or
  `BenchmarkCase.withSetup(...)` so `Gen.generate` executes outside timed
  `Stopwatch` loops.
- Assert deterministic operation counts (recomputations, visits, step counts)
  inside `forAll` rather than wall-clock deadlines.

## Pitfalls & Caveats

- **No `async` in `PbtAction.sync`**: It accepts `void Function(VM)` and drops
  returned `Future`s; use `PbtAction`, `PbtAction.async`, or `PbtAction.guided`.
- **No awaiting pending `AsyncFuzzController` work inside an action**: The
  runner rejects controller work awaited directly inside an action body to
  prevent deadlocks; schedule async work without awaiting its completion.
- **No shared mutable state across trials**: Create fresh instances in `create`
  so shrinking and `replayCounterexample` stay deterministic.
- **Isolate safety for `*Parallel` runners**: Keep `buildGen`, `property`, and
  `buildGenerator` top-level or `static` with no unsendable captures.
- **Guard against vacuity**: Always pass `requireClassified` in `forAllGuided`
  and `requireTriggered` in `TemporalGenerator` / `temporalPropertyTest`.

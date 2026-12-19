# Translate human intent into FormSpec

Give an agent the request in conversation, including any examples and open
questions. Ask it to produce one executable `requirements.spec` in English.
Keep the reviewed file as the source of truth.

To inspect the language itself, run `make bootstrap` and read
`build/formspec.json`. Its `grammar` entries give the accepted syntax.
Its `meanings` explain the two models. Read the predicates and theorems
in [the source definition](../src/formspec.spec) when checking a subtle
rule such as witness scope or the effect of an assumption. Use
`bazel-bin/formspec --language build/stage2.spec --describe FILE.spec`
to validate a translation with that generated language.

> Read the request and the [language guide](../GUIDE.md). Write
> `demos/<topic>/requirements.spec`. Express each decision, constraint and
> named example in FormSpec. Use a theorem for each general property that
> the typed language can express. Wrap the file in `spec Name { ... }`.
> Describe the decision, inputs, predicates, properties and cases in place.
> Specify what is known at decision time and where each input comes from.
> Use named numeric types with explicit units and currencies when applicable.
> Leave unconfirmed conventions open for review.
> Preserve uncertainty and conflicting reports. Keep conjectures separate
> from confirmed rules. Return unresolved questions for human review.
> Run the specification and check its AnTT contract before implementing it.

## Choose the model

1. **Known inputs.** Follow [delivery](delivery/requirements.spec). Declare
   entities, choose `Bool`, `Nat` or a named quantity for scalar fields, then
   write reusable predicates. For example, declare `type Money = Nat` with
   `unit "cent"` and `currency "USD"` when the request specifies US cents.
   Explain the scope of flags such as `domestic` in the field description.
2. **Partial or conflicting evidence.** Follow
   [cancellation](cancellation/requirements.spec) or [release](release/requirements.spec).
   Declare and describe each input sign independently. Give each fact and rule an English
   source after `|`. Keep unconfirmed inferences in `suggest` statements.
   Preserve opposing rules when the requester has specified no priority.
3. **Examples.** Name the decision with `ask`. Write one `case` per
   snapshot, with `given` for typed arguments or `fact` for signed reports.
   Include a default `expect`. Use `expect STATUS assuming ID` to capture a
   proposed assumption's effect. Never feed the expected answer into the
   decision.

## Review the translation

Read `--describe` first. Restate the decision using its units and field
meanings, then compare the restatement with the predicates or signed rules.
Check every rule against the request and every sentence against the model.
For a threshold, inspect the values just below, at and above it. For every
universal claim, check which inputs it ranges over. For an existence claim,
review the witness and whether it is allowed to depend on earlier variables.
Run suggested premises both enabled and disabled.

```sh
make formspec
bazel-bin/formspec --describe demos/delivery/requirements.spec
bazel-bin/formspec demos/delivery/requirements.spec
make prove SPEC=demos/delivery/requirements.spec
make verify CASE='--case boundary demos/delivery/requirements.spec'
make verify CASE='--case ledger --assume complete_ledger demos/cancellation/requirements.spec'
```

AnTT checks the formalized claims. A reviewer must still decide whether those
claims express the request. Surface hidden assumptions in the review and
record confirmed changes in the `.spec` file.

## Implement the reviewed specification

> Keep the reviewed `requirements.spec` fixed. Register its generated contract
> in `demos/BUILD.bazel` and `demos/specs/Lib.antt`. Connect concrete
> arguments to the generated module in `demos/specs/Bindings.antt`. Explain
> any mapping that needs human judgment. Implement a total Rattle function
> in `demos/src/` with an `ensures` clause equating its result to the bound
> contract. Add a dispatch arm to `demos/src/main.rt` using the argument
> order printed by `--list-cases`. Keep all scenario data in FormSpec.
> Run `make demo`. Check a plausible mistake in a scratch copy and report
> which proof or expectation rejects it. If the specification needs revision,
> explain the discrepancy before changing the requirement.

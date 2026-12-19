# Translate human intent into FormSpec

Give an agent the request in conversation, including any examples and open
questions. Keep every requirement and review decision in English `.spec`
files. For a typed decision, use the [refund baseline](refund/baseline.spec)
and [candidate](refund/requirements.spec) as the starting point.

To inspect the language itself, run `make bootstrap` and read
`build/formspec.json`. Its `grammar` entries give the accepted syntax.
Its `meanings` explain the two models. Read the predicates and theorems
in [the source definition](../src/formspec.spec) when checking a subtle
rule such as witness scope or the effect of an assumption. Use
`bazel-bin/formspec --language build/stage2.spec --describe FILE.spec`
to validate a translation with that generated language.

> Read the request and the [language guide](../GUIDE.md). Express each decision, constraint and
> named example in FormSpec. Use a theorem for each general property that
> the typed language can express. Wrap the file in `spec Name { ... }`.
> Describe the decision, inputs, predicates, properties and cases in place.
> Specify what is known at decision time and where each input comes from.
> Use named numeric types with explicit units and currencies when applicable.
> Leave unconfirmed conventions open for review.
> Preserve uncertainty and conflicting reports. Keep conjectures separate
> from confirmed rules. Return unresolved questions for human review.
> Run the specification and check its AnTT contract before implementing it.

## Split review from implementation

1. Write `baseline.spec`. Give each requirement a stable `intent` ID, a
   description and an origin when known. Record inferred conventions as
   `assumption` entries and unresolved issues as `question` entries. Start
   with `status proposed` or `status open`. Only a reviewer can authorize
   recording a confirmation or answer.
2. Define a reference predicate per rule. Use `formal` to link each intent,
   `requires` for the inputs it relies on and `witness` for a satisfying
   example. Compose the rules into a reference decision. Check the inventory
   against the original request before fixing the baseline.
3. Keep the reviewed baseline fixed. In `requirements.spec`, implement the
   decision with a separate predicate, link it with `implements ID by NAME`,
   select it with `ask` and add examples. Keep independent boundary probes
   in `challenge.spec`. In the refund demo, test a repeat payment for a
   defective item as well as the last eligible second.
4. Run `check --json`. Report the mapped requirements, gaps, proved
   statements, outstanding statements and assumptions outside the proof.
   Include failing case inputs and the exact diagnostic for each failed
   theorem. Preserve a failing baseline until a reviewer decides to change it.
   A successful ordinary evaluation says nothing about theorem search.

```sh
make formspec
bazel-bin/formspec --describe demos/refund/baseline.spec demos/refund/requirements.spec
bazel-bin/formspec check --json --baseline demos/refund/baseline.spec \
    demos/refund/requirements.spec demos/refund/challenge.spec
```

The refund demo records example review decisions for a fictional policy.
For a new integration, verify the actual source of each field. A proposed
assumption can coexist with proved theorems and still block readiness.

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

> Keep the reviewed `.spec` files fixed. Register the ordered sources of the generated contract
> in `demos/BUILD.bazel` and `demos/specs/Lib.antt`. Connect concrete
> arguments to the generated module in `demos/specs/Bindings.antt`. Explain
> any mapping that needs human judgment. Implement a total Rattle function
> in `demos/src/` with an `ensures` clause equating its result to the bound
> contract. Add a dispatch arm to `demos/src/main.rt` using the argument
> order printed by `--list-cases`. Keep all scenario data in FormSpec.
> Run `make demo`. Check a plausible mistake in a scratch copy and report
> which proof or expectation rejects it. If the specification needs revision,
> explain the discrepancy before changing the requirement.

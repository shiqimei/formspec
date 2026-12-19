# FormSpec language guide

## Run a scenario

After [setup](README.md#setup), combine a policy and one snapshot of the
world. Each invocation describes a single subject at a single point in time.

```sh
make verify CASE='demos/release/policy.form demos/release/cases/collision.form'
```

The waiver establishes `authorized`. Authorization and passing checks
establish `may_deploy`. The freeze also establishes `!may_deploy`. Both
derivations appear in `build/report.txt`. Inspect the checked proof in
`build/Lib.antt`.

To combine independent sources about the same order, add the carrier's
report to the ledger snapshot. The report includes a second question.

```sh
make verify CASE='demos/cancellation/policy.form demos/cancellation/cases/ledger.form demos/cancellation/carrier.form'
make verify CASE='--assume complete_ledger demos/cancellation/policy.form demos/cancellation/cases/ledger.form demos/cancellation/carrier.form'
```

The first run answers `can_cancel: opposed` and `shipped: supported`.
Accepting the proposed assumption changes both answers to `conflict`.

## Declarations

| Form | Meaning |
| --- | --- |
| `input name` or `input !name` | Declare one sign of an external input. This supplies no evidence. |
| `fact id: claim \| source` | Supply evidence for a signed claim. |
| `rule id: first & second -> claim \| source` | Derive a claim when all premises have evidence. Use separate rules for alternatives. |
| `suggest id: statement \| source` | Propose a fact or rule. Use `--assume id` to activate it for one run. |
| `ask name` | Check both signs of a question. |

Use one declaration per line. Blank lines and lines starting with `#` are
ignored. Identifiers start with an ASCII letter and may also contain ASCII
digits and underscores. Statement IDs must be unique across the combined
files. Repeat `--assume` to select several proposals. A syntax error or
unknown suggestion exits with status 2.

A claim is a name or a name prefixed with `!`. For example, `!shipped`
means someone has evidence of non-shipment. A missing report leaves both
signs open. Each premise and conclusion can use either sign.

The [evaluator](src/knowledge.rt) starts with active facts and applies rules
until it can add no more evidence. A cycle without a starting fact cannot
establish its own premises. The report shows one derivation per signed
claim, missing premises of blocked query rules and pending suggestions.

## Check an answer

The [AnTT theory](theory/src/Lib.antt) defines entailment as a proof that
works in every model of the active premises. The [certificate generator](src/certificate.rt)
represents each sign as a separate type. Facts provide values and rules
provide functions. Fields starting with `given_` and `assume_` identify
the premises. The `derive_` definitions show how to use them.

| Outcome | Positive evidence | Negative evidence |
| --- | --- | --- |
| `supported` | Derivation | Counterexample |
| `opposed` | Counterexample | Derivation |
| `unknown` | Counterexample | Counterexample |
| `conflict` | Derivation | Derivation |

A counterexample is one model satisfying every premise in which the sign
has no evidence. The generated `witness` assigns the unit type to derived
claims and the empty type to the others. AnTT checks every rule in this
model. Even in a conflict, an unrelated claim needs its own evidence.

To run the stages of `make verify` separately, use the following commands.

```sh
make formspec
mkdir -p build
bazel-bin/formspec --emit-antt build/Lib.antt \
  demos/release/policy.form demos/release/cases/collision.form
antt check --no-cache build/Lib.antt
```

`make demo` writes a separate report and certificate for each case under
`demos/build/`. It checks the entire project in a fresh cache before passing
the resulting modules to `antt-core --kernel both`.

## Compile a policy into a function contract

```sh
make formspec
bazel-bin/formspec --emit-contract /dev/stdout demos/release/policy.form
```

Contract generation accepts inputs, acyclic rules and questions. Declare
each external sign separately. A sign can be an input or a rule conclusion.
Every premise must have a definition, and each question must have at least
one defined sign. Keep facts and suggestions in case files.

The compiler emits an `Inputs` record, one predicate per derived sign and
one `answer_` function per question. Each answer is a pair of booleans in
positive, negative order. An undefined sign of a question returns `false`.

`bazel build //demos:decisions` generates the modules under
`bazel-bin/demos/specs/`. The [bindings](demos/specs/Bindings.antt) map
concrete arguments to input records. For example, `warehouse_waiting`
supplies `neg_shipped`, and `carrier_pickup` independently supplies
`pos_shipped`. Both can be true. Checkout, in contrast, has complete
information about each basket, so `neg_domestic` is `not domestic`.

The [business theorems](demos/proofs/Lib.antt) give reviewers six checks
on the policies and their bindings in addition to the implementation proofs.

| Theorem | Property |
| --- | --- |
| `ledger_independence` | Changing the ledger flag alone never changes cancellation. |
| `paid_without_shipping_evidence` | Payment with an empty ledger and no shipping reports leaves cancellation unknown. |
| `domestic_nonmember_threshold` | A domestic nonmember qualifies exactly at or above 5,000 cents. |
| `delivery_is_decisive` | Exactly one delivery decision holds for every concrete basket. |
| `waiver_still_requires_checks` | A waiver alone cannot establish permission to deploy. |
| `waiver_during_freeze` | A waiver with passing checks during a freeze produces a conflict. |

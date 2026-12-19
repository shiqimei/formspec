# Semantic preservation

FormSpec uses translation validation. The Rattle compiler proposes an AnTT
module and evidence for its translation. A second module imports that exact
target. AnTT checks the evidence against the formal source semantics.
The checked build accepts the result only after both Core kernels agree.

## Read the theorem

The entry point in [Compiler.antt](src/Compiler.antt) is

```antt
pub compiler_preservation : (source : Book) (chosen : String) (selected : Evidence.Keys) (output : Output source)
    → Parses source "" → Checked source chosen selected output → Preserves source chosen selected output
```

`Book` records the original text of every file and the proposed declarations
in order. `chosen` is the case name or the empty string. `selected` lists
the enabled suggestions. `Output` has four constructors. `Checked` specifies
the evidence required for each. `Preserves` includes the source reading
and the corresponding `Meaning` below.

| Output | What a successful check establishes |
| --- | --- |
| `predicates` | Every exported predicate agrees with the source interpreter for all parameters. Each translated theorem proves the source proposition with the specified witnesses. |
| `decision` | The same results hold for the module. The concrete Boolean answer equals the interpretation of the selected source call and meets the applicable expectation. |
| `rules` | For every input record and every question, each Boolean is true exactly when its sign follows from the source policy. |
| `report` | Each certified status holds for the source clauses with the selected case and assumptions. Applicable expectations hold for the first question. |

The [input adapter](../checks/bind.sh) independently reads the input files and writes
an additional theorem. Its conclusion includes the exact source strings
in order, the case name, the list of assumptions, the requested output kind
and `Compiler.Preserves` instantiated with the imported artifact. The demo
build also compares each certified contract byte for byte with the module
used to prove the Rattle implementation.

## Check a generated obligation

`formspec check` snapshots the ordered inputs and appends a one-theorem
source file for each generated obligation. Each translation receives the
same input and preservation checks as `make prove`. The additional
`GoalNLink.antt` module requires `Review.Matches` for the requested
obligation kind and intent ID.

[Review.antt](src/Review.antt) independently walks the source book before
that extra file. It recovers the formal predicate, parameter bindings,
witnesses and implementation. It reconstructs a universally quantified
implication in the requested direction or an existential with the listed
witnesses. Equality checks the entire final theorem declaration. A proof
of `approve(request) -> approve(request)` cannot certify refund soundness,
even though that theorem is true.

The [Rattle checker](../src/check.rt) plans the jobs and produces the
report. The [Bash launcher](../checks/cli.sh) invokes AnTT and both Core
kernels on a private project. If a batch fails, it rechecks each job as a
complete project with a separate fresh cache. A generated statement can
therefore fail without suppressing a valid proof in the other direction.
Source theorems share the original contract. Its failure can block
other jobs containing those declarations.

## Follow one proof

Run these commands at the repository root.

```sh
make prove SPEC=checks/threshold.spec
antt type checks/build/TargetInput.antt certificate
make verify CASE='--case unsupported --assume start --assume dispute checks/cycle.spec'
make preservation
```

`make prove` and `make verify` reuse `checks/build/`. Inspect one run
before starting the next.

| File | Role |
| --- | --- |
| `Target.antt` | Actual output of the compiler, also copied to `build/Lib.antt` after successful checking. |
| `TargetProof.antt` | Proposed source tree, imports of the target's functions or model, evidence for `Checked` and application of `compiler_preservation`. |
| `TargetInput.antt` | Independently quoted files and command arguments, with a required reference to the preservation theorem. |
| `check.log` | AnTT and both Core kernel verdicts from a fresh cache. |

For the parcel example, `Target.within` is a function of two unbounded
natural numbers. The proof compares its application to two arbitrary
arguments with the executable lowering of the source body. The
[expression proof](src/Expression.antt) establishes that this lowering and
the independent interpreter agree, including the operand reversal used to
implement `>` and `>=`. Structural induction covers subexpressions.
Induction over prior predicate definitions then gives equality of the
linked functions. `sound` transports the contracts along this equality.

The cyclic example starts with no support for either sign. Adding
`start` supports both positive claims. Adding `dispute` also supplies the
negative sign of `second`. The proof checks `supported` for `first` and
`conflict` for `second` under those two assumptions.

## Proof components

- [Lexer](src/Lexer.antt), [Surface](src/Surface.antt) and
  [Source](src/Source.antt) compare the executable tokens of the original
  text with a rendering of every declaration. The rendering checks
  precedence and associativity. Descriptions, origins, written answers, units, currency metadata,
  free-text evidence reasons, comments and layout carry no decision value.
  A mismatched tree fails `Parses`.
- [Typing](src/Typing.antt) recomputes expression types, nominal numeric
  compatibility, record fields, argument lists, variable visibility and
  witness scope. Numeric literals take their type from context. Named
  numbers become `ℕ` only in the target interface.
- [Statement](src/Statement.antt) interprets universal binders as functions
  and existential binders as dependent pairs. `choices` checks each first
  projection against the source witness evaluated in the earlier scope.
  Existential proofs in the target are transparent so that these
  projections compute. Each record adapter proves that unpacking its
  encoding returns the original record.
- [Evidence](src/Evidence.antt) defines consequence by quantifying over
  every small world closed under the policy. `closure` shows that these
  consequences are themselves closed. `least` maps each consequence into
  every such world. For contracts, the computed signs form a closed world,
  and the generator supplies derivations in arbitrary closed worlds.
  Together they establish both directions of `Exact`, including absent
  signs. For scenarios, two maps relate the generated model to the source
  worlds. `model_preservation` transports both proofs and refutations.
- [Scenario](src/Scenario.antt) transfers the four statuses and checks
  expectations, including the exception for explorations with extra facts.
  `map_questions` in `Source` carries the evidence proof through all
  questions in the source.
- [Bootstrap](src/Bootstrap.antt) compares normalized grammar bodies in
  name order and executable declarations in source order. The
  [bootstrap proof](../bootstrap/Equivalence.antt) instantiates this for
  the original and regenerated definitions. `semantics` derives equality
  of their expression interpretations in every context.

## Try to break the translation

`make preservation` first checks the bootstrap and demo artifacts with
both kernels. In a temporary project it then checks additional examples
and requires eight negative checks to fail. In each mutation the target
itself must still pass AnTT. The failures cover a different input file,
different assumptions, a missing preservation theorem, a reversed
comparison, a different valid witness, an altered source tree, swapped
answer signs and a tautology substituted for a generated obligation.
These regressions exercise the connection between the
compiler and the proof.

## Scope and trust

The theorem establishes partial correctness of **validated translations**.
It quantifies over source books, requests and outputs. Each invocation
must construct the `Parses` and `Checked` proofs. A tool limit, a rejected
translation or unsuccessful proof search yields no guarantee.

The reference semantics in this directory defines the meaning being
preserved. The lexical comparison checks a proposed reading of the built-in
executable syntax. Termination, uniqueness and completeness of the PEG
parser, acceptance of every well-formed source and correctness of diagnostic
messages remain outside the result. Custom language definitions can change
the syntax beyond the reference reader. The bootstrap equality concerns
the supplied pair of definitions.

The trusted interface includes file I/O, quoting and module selection in
the build, and the small adapter that names target functions, record
fields and model projections in [validation.rt](../src/validation.rt) and
[translation.rt](../src/translation.rt). AnTT checks the generated terms
using the native `nat`, `char` and `string` extensions. The proof assumes
the toolchain interprets the referenced files and names faithfully.
The general Rattle parser, evaluator and emitter have no whole-program
`ensures` proof. Raw CLI output, JSON descriptions, terminal reports and
the mapping from human requirements to formal declarations still require
separate review. `Review.Matches` checks each requested proposition.
Inventory completeness, dependency analysis, job selection and reporting
remain in the trusted workflow. The `review_ready` theorem in the language
definition relates the supplied counts to readiness. It cannot establish
that all human requirements were supplied or that a status is authentic.

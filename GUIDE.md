# FormSpec language guide

Each demo keeps its requirements, properties, examples and expected answers
in `.spec` files. Choose **typed predicates** for decisions over known
data or **signed evidence** for reports that can be missing or contradictory.
The compiler currently accepts one of these two models per invocation.

## Running a specification

After [setup](README.md#setup), run these commands from the repository root.

```sh
make formspec
bazel-bin/formspec --describe demos/delivery/requirements.spec
bazel-bin/formspec demos/delivery/requirements.spec
bazel-bin/formspec --case boundary demos/delivery/requirements.spec
bazel-bin/formspec --emit-contract /dev/stdout demos/delivery/requirements.spec
make prove SPEC=demos/delivery/requirements.spec
make verify CASE='--case boundary demos/delivery/requirements.spec'
```

| Operation | Result |
| --- | --- |
| `formspec FILE.spec` | Evaluates all default cases. With no cases it evaluates the active evidence or prints the typed AnTT module. |
| `formspec check [--json] [--baseline FILE.spec] FILE.spec...` | Checks review coverage, cases, proof obligations and translation certificates with the built-in language. |
| `--describe` | Validates declarations and prints a JSON description of the inputs, logic and scenarios. |
| `--bootstrap FILE.spec` | Reads a language definition, checks that it reproduces itself and prints its normalized source. |
| `--language FILE.spec` | Starts compilation, evaluation or bootstrapping from the supplied definition. |
| `--case NAME` | Evaluates one named case and checks the matching expectation. |
| `--assume ID` | Activates a suggested fact or rule for this run. Combine distinct IDs for exploration. Duplicate IDs are rejected. |
| `--emit-contract PATH` | Writes a general AnTT contract. Cases are validated and excluded from the contract. |
| `--emit-antt PATH` | Writes a scenario certificate. Select one case if the file has cases. |
| `--preservation LIBRARY` | With either emission option, writes a sibling `NameProof.antt` importing `LIBRARY.Name`. The target must be a named module such as `Target.antt`. |
| `--list-cases` | Prints the inputs for the demo runner without checking the expected answers. |
| `make describe SPEC=FILE.spec` | Builds the CLI and writes the JSON description to standard output. Defaults to delivery. |
| `make prove SPEC=FILE.spec` | Checks a contract, its theorems and semantic preservation for every input. |
| `make verify CASE='--case NAME FILE.spec'` | Checks one scenario, including its translation, and prints its report. |
| `make bootstrap` | Regenerates the language twice, compares outputs and checks the language theorems and examples. |
| `make demo` | Builds the Rattle programs, checks their contracts, runs the cases and rechecks the scenario certificates with both AnTT Core kernels. |
| `make preservation` | Runs the checked bootstrap and demos, exercises nested records and cyclic evidence, and requires rejection of eight faulty translations. |
| `make review` | Exercises the agent report, incorrect decisions, shared omissions, missing witnesses and failed proof tools. |

Ordinary evaluation exits with status 2 on malformed input, a type error or a failed
expectation. Generating an AnTT file alone leaves its proofs unchecked.
`make prove` and `make verify` check a fresh project with AnTT and both
Core kernels. They copy the accepted target to `build/Lib.antt`.
`make verify` also writes `build/report.txt`. Look in `checks/build/` for
`Target.antt`, `TargetProof.antt`, `TargetInput.antt` and `check.log`.
The [proof walkthrough](preservation/README.md) explains how these files
connect the request to the theorem.

Names start with an ASCII letter. Subsequent characters can also be ASCII
digits or underscores. Names are case sensitive. Leave `arg_` and `answer_`
prefixes free for generated declarations. Use `#` for a comment through the
end of a line. Whitespace separates tokens and declarations can span lines.
Give each evidence clause its own line. Its source after `|` consumes the
rest of that line, including any `#`, quotes or braces.

## Checking intent

Give the agent an independently reviewed baseline, then let it write a
decision in a separate file. Here is the complete two-parameter example
from [the review tests](checks/review/baseline.spec).

```text
spec CapacityReview {
    type Weight = Nat { unit "gram" }
    intent Capacity {
        description "A package may weigh up to and including the limit."
        status confirmed
        formal within
        witness 10
        witness 10
    }
    predicate within(amount: Weight, limit: Weight) { amount <= limit }
}
```

The [candidate](checks/review/decision.spec) may use different parameter
names. Parameter order and nominal types must agree.

```text
spec CapacityDecision {
    predicate accept(weight: Weight, maximum: Weight) { maximum >= weight }
    implements Capacity by accept
    theorem boundary { forall amount: Weight, accept(amount, amount) }
}
```

```sh
bazel-bin/formspec check --json --baseline checks/review/baseline.spec checks/review/decision.spec
```

The report includes `boundary` and three generated obligations.

| Kind | Source proposition |
| --- | --- |
| `reachability` | `exists amount: Weight, exists limit: Weight, within(amount, limit)` using `10`, `10` |
| `soundness` | `forall amount: Weight, forall limit: Weight, accept(amount, limit) -> within(amount, limit)` |
| `completeness` | `forall amount: Weight, forall limit: Weight, within(amount, limit) -> accept(amount, limit)` |

### Review entries

Use the following declarations in the baseline. A description is required.
An optional `origin "..."` follows it. IDs share a namespace across review
entries. Multiple files compose in order, with `--baseline` loaded first.

```text
assumption Inspection {
    description "Only a signed inspection sets the defect flag."
    origin "Warehouse integration contract"
    status proposed
}
question Authority {
    description "Who can certify a defect?"
    status open
}
```

- An `intent` or `assumption` starts as `status proposed` until the reviewer
  confirms it. Use `status confirmed` to record that decision. An open
  question becomes `status resolved answer "..."`. A design question is
  distinct from the `ask` predicate evaluated in cases.
- Put `formal NAME` after the intent status. Follow it with zero or more
  `requires ASSUMPTION_ID` entries, then one `witness EXPRESSION` for each
  parameter in order. The generated existential uses the ordinary witness
  scope rules. Drafts may omit a predicate or witnesses. `check` flags the gaps.
- A reference predicate can combine other reviewed predicates. The checker
  follows actual calls back from each `implements ID by NAME` link and
  records `covered_by` for each intent. Each link pairs one reference with
  one candidate. Direct or indirect calls between the pair are rejected.
  A typed `ask`, when present, must select a linked decision.
- Keep all review entries and reference definitions in the baseline. Place
  links and candidate predicates outside it. Protect the baseline through
  independent review or version control. FormSpec cannot authenticate who
  confirmed a status or detect requirements absent from the whole inventory.
- `requires` tracks environmental dependencies transitively. It contributes
  no proof axiom. A confirmed inspection policy still needs a trustworthy
  integration. `suggest` instead proposes evidence for an individual run.

### Reading a check report

`--describe` includes `review`, direct predicate calls and source locations.
It marks obligations `unchecked` or `blocked`. To run the checks, use

```sh
bazel-bin/formspec check --json --baseline demos/refund/baseline.spec \
    demos/refund/requirements.spec demos/refund/challenge.spec
```

Inspect `entries`, `implementations` and `predicates` for the mapping.
Look at `gaps` for missing links, outstanding review decisions and skipped
assertions. Each gap has a code, ID, message and a source location when
applicable. `contract` covers the original source and its translation.
`obligations` gives each exact proposition, witnesses, dependencies and
diagnostic. `cases` separates evaluation (`result`) from certification
(`proof`) for every default and single-suggestion expectation.

| Status | Interpretation |
| --- | --- |
| `proved` | AnTT accepted the artifact, request and preservation proofs. Both Core kernels checked a fresh cache. Generated claims also match the independent AnTT reconstruction. |
| `not_proved` | AnTT reported `NoProofFound` for this theorem. Check the diagnostic and witness. A failed search alone cannot establish falsity or unreachability. |
| `blocked` | A prerequisite, assertion, compilation or checker failed. A failing source theorem can block other certificates that import the same module. |
| `unchecked` | The description lists the obligation before a proof run. |

Strict checking blocks ambiguous case questions, explorations with extra
top-level facts and local suggestions without an assumed expectation.
It requires a certifiable contract and at least one assertion. The
`outstanding` count includes every outstanding contract, theorem and case
certificate. The process returns 0 for `ok`, 1 for an incomplete or failed
check and 2 for input errors. With `--json`, input errors include `error`.

Existing programs without review entries can have `ok=true` and `ready=false`.
`ready` additionally requires an independent baseline, at least one linked
decision, zero gaps and zero outstanding checks. If review entries are
present, `ok` also requires `ready`. The field describes the reviewed formal
model only. `outside_proof` lists the remaining human and integration work.
One successful witness establishes satisfiability. A call graph establishes
syntactic use. Neither guarantees the rule affects a final outcome. Add a
theorem or a focused challenge case for that distinction.

## Defining FormSpec

The compiler embeds [src/formspec.spec](src/formspec.spec) at build time.
It also accepts an independent definition through `--language`. The same
parser handles the language definition, the demos and small fragments.

```sh
make bootstrap
cmp build/stage1.spec build/stage2.spec
bazel-bin/formspec --language build/stage2.spec src/formspec.spec
bazel-bin/formspec --language build/stage2.spec --describe demos/release/requirements.spec
```

### Reading the grammar

`token` defines a contiguous sequence of characters. The primitive classes
are `Letter` and `Digit` for ASCII, `Whitespace` and `Any` for one Unicode
scalar of the corresponding class. `syntax` defines a production that
skips `trivia` before each symbol. A word literal must match a whole `name`.
Parsing starts at `document` and must consume the input apart from trivia.

| Form | How the parser matches it |
| --- | --- |
| `"ask"` | Match the literal word. |
| `name` | Run the named production. Forward references are allowed. |
| `name ":" name` | Match the three parts in sequence. |
| `("forall" \| "exists")` | Try alternatives in order and take the first success. |
| `description?` | Take an optional description. |
| `witness*` or `piece+` | Repeat greedily, at least zero or one times respectively. |
| `!"\n" Any` | Check that the next character is not a newline, then consume one character. |

These are parsing expression grammar rules. Repetition never gives back a
successful match. Parentheses group a sequence or choice. Group a modified
expression before applying negative lookahead. Use one production per line
in the definition read by the [seed](src/seed.rt).

The [grammar compiler](src/grammar.rt) resolves references, computes which
productions may match empty input and rejects left recursion, including
cycles through nullable prefixes. `valid_reference` constrains calls between
tokens and syntax. `valid_piece` rules out repetition of a nullable atom.
`repetition_requires_progress` proves the implication used by this check.
The proof assumes the supplied nullability flag is correct.

Precedence comes from the parse tree. For example, `expression` has a
recursive right operand for implication and `conjunction` repeats pairs
of `&` and `comparison`. The [typed compiler](src/typed.rt) folds repeated
pairs left. It also calls `assignable`, `valid_operands` and `in_scope`.
The [evidence evaluator](src/knowledge.rt) compiles the Boolean predicates
to tables for admission, derivation and the four outcomes. It checks
`active` against the verified Rattle admission function on all four inputs.

Use `meaning common`, `meaning typed` and `meaning evidence` to explain a
construct to readers. `--describe src/formspec.spec` exports all productions
in `grammar`, all explanations in `meanings` and the language predicates,
theorems and cases in the ordinary typed fields. An application report gets
the common and model-specific entries in `semantics`.

### Reproducing the definition

1. The seed reads only `token` and `syntax` productions. The
   [parser](src/syntax.rt) runs those productions on the whole file,
   including the grammar of productions themselves. The two readings of
   every production must agree.
2. [Bootstrap](src/bootstrap.rt) emits productions from the compiled
   grammar, emits meanings from their decoded values and reconstructs the
   remaining declarations from the syntax tree. Comments and layout drop
   out. The resulting grammar must read the original and regenerated files
   with identical normalized output and AnTT contracts.
3. `make bootstrap` starts a second invocation from `build/stage1.spec`.
   It requires a byte-identical `build/stage2.spec`, runs the demos with
   that language and compares their results with the embedded language.
   The agent view goes to `build/formspec.json`.
4. AnTT checks `bootstrap/build/Language.antt`, the regenerated module
   and the case certificates against their source semantics.
   [Equivalence](bootstrap/Equivalence.antt) checks both readings of the
   grammar and the executable declarations. Both AnTT Core kernels
   recheck the fresh cache. Inspect `bootstrap/build/check.log`.

The fixed point concerns the language definition. Rattle still implements
character matching, the grammar interpreter, tree traversal, primitive
typing and evaluation, symbol resolution and the translation to AnTT.
The named grammar nodes and signatures of the language predicates form the
interface to this code. A new semantic operation can require changes there.
The checked workflow validates each successful translation with a general
soundness theorem. It independently compares the normalized source text
with a rendering of the proposed tree. Parser termination, completeness
and equivalence to arbitrary modified PEGs remain outside the theorem.
Changing the executable syntax can require updating the formal reader in
`preservation/src/Surface.antt`.

### Try a syntax change

Give `ask` a second spelling in a scratch definition. Leave the executable
unchanged. The new production accepts both spellings, so all existing
demos still run.

```sh
mkdir -p build
sed '/syntax question /s/"ask"/("ask" | "query")/' src/formspec.spec > build/with-query.spec
make bootstrap DEFINITION=build/with-query.spec
printf 'fact ready: shipped | Confirmed on site.\nquery shipped\n' |
  bazel-bin/formspec --language build/stage2.spec /dev/stdin
```

The result starts with `shipped: supported`. The embedded language rejects
`query shipped`. Run `make bootstrap` to regenerate the default stages.

### Try a semantic error

Change the witness scope predicate to allow a variable at its own position.

```sh
mkdir -p build
sed 's/binding_index < witness_index/binding_index <= witness_index/' \
  src/formspec.spec > build/forward.spec
make prove SPEC=build/forward.spec
```

AnTT rejects `no_forward_witness` with `bound = 0` and `position = 0`.
The definition parses successfully. The failed theorem explains why the
new rule would permit a circular witness.

## Describing a decision

Use `spec Name { ... }` to give a file a name and scope. A named block
wraps the entire file. Small fragments can omit the wrapper. When combining
files the declarations share one namespace and the JSON report retains
each named block's purpose in `specs`.

```text
spec Stock {
    description "Decide whether a warehouse can fill a request from current stock."

    type Items = Nat {
        unit "piece"
        description "Count individually sellable pieces, including loose items."
    }

    entity Request {
        description "One product at one warehouse."
        available: Items description "Stock remaining after existing reservations."
        requested: Items description "Pieces requested by this customer."
    }

    predicate can_fill(request: Request) {
        description "The warehouse must be able to fill the entire request."
        request.requested <= request.available
    }

    ask can_fill description "Can we fill this request now?"

    case exact {
        description "The customer requests the last available pieces."
        given Request { available: 3, requested: 3 }
        expect supported
    }
}
```

| Where | How to describe it |
| --- | --- |
| `spec`, `entity`, `predicate`, `theorem`, `case` | Put `description "..."` first inside the block. |
| Numeric `type` | Use `description`, `unit` and optionally `currency` inside the block. |
| Field or predicate parameter | Follow its type with `description "..."`. The description can start on the next line. |
| `input`, `ask` | Append `description "..."` on the same line. Each signed input has its own meaning. |
| `rule`, `fact`, `suggest` | Supply the source or reason after `\|`. |

Each attribute takes a nonblank double-quoted string and may appear once.
Inside a string, `#` and braces are ordinary text. Use `\"` for a quote,
`\\` for a backslash and `\n`, `\r` or `\t` for whitespace.

`--describe` prints JSON with `language`, `specs`, `model`, `semantics`,
`questions` and `cases`. `semantics` explains the operators and the role of
each declaration in this model. Typed reports include `types`, `entities`, `predicates` and
`theorems` with the original formulas and witnesses. Evidence reports
include `inputs` and `clauses`, with each suggestion labeled separately.
Missing descriptions appear as empty strings. The report lists expectations
as written. Run the cases to check them and `make prove` to check theorems.
`make demo` also exports these descriptions to `demos/build/`. Compare
`demos/build/refund.json` with `demos/build/refund.check.json` to see the
difference between declared obligations and the checked results.

Descriptions and units help people interpret the formulas. They never add
facts or change a theorem. A reviewer should resolve any disagreement
between prose and logic before implementation.

## Typed predicates

### Types and expressions

`Bool` has values `true` and `false`. `Nat` counts whole nonnegative units.
Declare `type Name = Nat { ... }` before its first use to introduce a distinct
quantity. Each name has its own type even if two declarations use identical
units. A quantity with `currency` needs a `unit` and a currency code of three
uppercase letters. The compiler checks the spelling pattern only. It performs
no scaling, exchange or rounding. `Money` used without a declaration still
denotes whole cents with unspecified currency.

Integer literals take their type from context. A `Money` variable and a
`Nat` variable cannot be compared or substituted for one another.

```text
type Money = Nat {
    unit "cent"
    currency "USD"
}

entity Basket {
    subtotal: Money
    items: Nat
}

predicate within_budget(basket: Basket, limit: Money) {
    basket.items > 0 & basket.subtotal <= limit
}

predicate qualifies(basket: Basket) {
    within_budget(basket, 5000) & basket.items <= 3
}

ask qualifies

case small_basket {
    given Basket { items: 2, subtotal: 4999 }
    expect supported
}
```

An `entity` declares a distinct record type. Two entities with the same fields
remain distinct. Fields can refer to previously declared entities. A record
literal names its type and supplies every field exactly once in any order.
Use `.` for nested projections, as in `shipment.basket.subtotal`.

A `predicate` takes one or more typed parameters and returns `Bool`. Define
predicates before calling them. Recursive definitions are unavailable. To
ask about `within_budget` directly, use `ask within_budget` and supply both
arguments in the case, for example `given Basket { subtotal: 4999, items: 2 }, 5000`.

| Precedence, highest first | Meaning | Operand types |
| --- | --- | --- |
| `.` and calls | Field selection and predicate application | Declared fields and parameters |
| `!` | Boolean negation | `Bool` |
| `==` `!=` | Equality and inequality | Two Booleans or two compatible numbers |
| `<` `<=` `>` `>=` | Ordering, at the same precedence as equality | Compatible numbers |
| `&` | Conjunction | `Bool` |
| `\|` | Disjunction | `Bool` |
| `->` | Implication, associated to the right | `Bool` |

Use parentheses to group expressions. For example, `!(subtotal < 5000)`
negates a comparison. `!subtotal` is a type error.

### Theorems and quantifiers

The [delivery specification](demos/delivery/requirements.spec) states that a
Plus member can qualify for free delivery at every subtotal.

```text
theorem member_at_any_subtotal {
    forall amount: Money,
    exists order: Order,
        order.subtotal == amount & order.plus_member & free_delivery(order)
    witness Order { subtotal: amount, domestic: true, plus_member: true }
}
```

Write quantifiers at the start of a theorem, then a Boolean expression.
Each binder introduces one typed variable followed by a comma. Binders have
scope over the rest of the statement. Supply one `witness` expression per
`exists` in declaration order. Each witness may refer to earlier universal
variables and earlier witnesses. Reversing `forall` and `exists` would
require a single order that worked for every amount.

The [compiler](src/typed.rt) translates an entity to an AnTT record and a
predicate to a Boolean function. The proposition for a Boolean expression
`condition` is `condition ≡ true`. `forall` becomes a dependent function
type and `exists` becomes a dependent pair. The generated proof binds the
universals, constructs the pairs and asks `grind` to prove the final equality.
An invalid witness can fail even if another witness would work. Proof search
is incomplete.

FormSpec parses numeric literals and evaluates concrete scenarios as `u64`.
All numeric types lower to AnTT's unbounded `ℕ`. The Rattle delivery
function accepts `u32` cents, so its implementation guarantee covers that
range. The demo runner rejects larger subtotals.

### Cases

Use one `ask` naming the predicate, one `given` per case and one default
`expect`. `given` accepts closed expressions in parameter order. A record
literal may span multiple lines. The command without `--case` evaluates
each case independently. An answer of `true` maps to `supported` and
`false` maps to `opposed`. AnTT checks the computed result by reduction
using `refl`. A case can never establish a general theorem.

## Signed evidence

The [cancellation specification](demos/cancellation/requirements.spec) treats
`shipped` and `!shipped` as independent claims. A missing shipment report
leaves both signs open. This differs from Boolean negation on a known value.

```text
input paid
input !shipped description "The warehouse explicitly confirms the order has not shipped."
input shipped description "The carrier confirms pickup."
input !dispatch_in_ledger description "The ledger search found no dispatch entry."

rule cancel_unshipped: paid & !shipped -> can_cancel | The warehouse confirmed a paid order has yet to ship.
rule block_shipped: shipped -> !can_cancel | A shipment confirmation forbids cancellation.
ask can_cancel

case ledger {
    fact payment: paid | The payment service confirmed payment.
    fact lookup: !dispatch_in_ledger | The ledger has no dispatch entry.
    suggest complete_ledger: !dispatch_in_ledger -> !shipped | Confirm whether the ledger updates immediately.
    expect unknown
    expect supported assuming complete_ledger
}
```

| Form | Meaning |
| --- | --- |
| `input name` or `input !name` | Declare one external sign. This supplies no evidence. |
| `fact id: claim \| source` | Supply evidence for a signed claim. A case fact must match a declared input. |
| `rule id: first & second -> claim \| source` | Derive the conclusion when all premises have evidence. Use separate rules for alternatives. |
| `suggest id: statement \| reason` | Propose a fact or rule. It remains inactive until selected with `--assume`. |
| `ask name` | Check both signs. Case expectations apply to the first question. |
| `expect STATUS assuming ID` | Check the result when this case's suggestion is the only enabled assumption. |

Every case needs a default `expect STATUS`. Expectations never enter the
evidence. A suggestion without a matching expectation, or a combination of
several suggestions, can be explored without an assertion. Statement IDs
must be unique within the active policy and case. Separate cases can reuse
IDs. Standalone lists of facts, rules and questions also work without cases.

The [evaluator](src/knowledge.rt) starts with active facts and applies rules
until it can add no new signed claims. An unsupported cycle cannot supply its
own evidence. The report shows one derivation per sign, missing premises for
blocked answers and pending suggestions.

| Outcome | Positive sign | Negative sign |
| --- | --- | --- |
| `supported` | Derivation | Counterexample |
| `opposed` | Counterexample | Derivation |
| `unknown` | Counterexample | Counterexample |
| `conflict` | Derivation | Derivation |

The [AnTT theory](theory/src/Lib.antt) defines a derivation as a proof
that works in every model of the active premises. A counterexample is
one model of the premises in which the sign lacks evidence. The
[certificate generator](src/certificate.rt) assigns the unit type to
derived signs and the empty type to the others. AnTT checks the facts
and rules in that model. Even in a conflict, an unrelated claim needs its
own evidence.

### Combining reports

Pass files in order to combine declarations. Additional top-level facts
can change the snapshot described by a case. FormSpec warns when it skips
the original expectation for this exploration. It still generates a
certificate for the combined evidence.

```sh
make verify CASE='--case ledger demos/cancellation/requirements.spec demos/cancellation/carrier.spec'
make verify CASE='--case ledger --assume complete_ledger demos/cancellation/requirements.spec demos/cancellation/carrier.spec'
```

| Reports | Assume `complete_ledger` | `can_cancel` |
| --- | --- | --- |
| Payment and ledger | No | `unknown` |
| Payment and ledger | Yes | `supported` |
| Payment, ledger and carrier pickup | No | `opposed` |
| Payment, ledger and carrier pickup | Yes | `conflict` |

### Generating a contract

The [rule compiler](src/contract.rt) accepts inputs, acyclic rules and
questions. An external sign must be declared separately from its opposite.
Every premise needs a definition. A sign can be an input or a rule
conclusion. At least one sign of each question needs a definition. Keep
facts and suggestions in case blocks for contract generation.

The generated `Inputs` record has one field per input sign. Each `answer_`
function returns a pair of Booleans in positive, negative order. An undefined
sign returns `false`. Both signs may be `true`. Inspect a generated contract
with `bazel-bin/formspec --emit-contract /dev/stdout demos/release/requirements.spec`.

## Connecting the demos

The [Bazel rules](demos/BUILD.bazel) generate AnTT modules under
`bazel-bin/demos/specs/`. The [bindings](demos/specs/Bindings.antt) connect
the generated predicates to the Rattle functions. The [runner](demos/src/main.rt)
receives each case from `--list-cases` as `NAME - ARGUMENTS`. Record fields
are flattened in declaration order, Booleans use `0` and `1`, and evidence
inputs follow their declaration order. A line `NAME ID` requests a separate
FormSpec run for an assumption. These runs check the alternative evidence
without changing the Rattle function's contract.

After `make demo`, inspect `demos/build/release_collision.txt` for the
explanation, `demos/build/release_collision.antt` for the certificate and
`demos/build/check.log` for both kernel verdicts.

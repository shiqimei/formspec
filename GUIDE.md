# FormSpec language guide

Each demo keeps its requirements, properties, examples and expected answers
in `requirements.spec`. Choose **typed predicates** for decisions over known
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
| `--describe` | Validates declarations and prints a JSON description of the inputs, logic and scenarios. |
| `--case NAME` | Evaluates one named case and checks the matching expectation. |
| `--assume ID` | Activates a suggested fact or rule for this run. Repeat to combine suggestions. |
| `--emit-contract PATH` | Writes a general AnTT contract. Cases are validated and excluded from the contract. |
| `--emit-antt PATH` | Writes a scenario certificate. Select one case if the file has cases. |
| `--list-cases` | Prints the inputs for the demo runner without checking the expected answers. |
| `make describe SPEC=FILE.spec` | Builds the CLI and writes the JSON description to standard output. Defaults to delivery. |
| `make prove SPEC=FILE.spec` | Generates and checks the contract and its theorems with AnTT. |
| `make verify CASE='--case NAME FILE.spec'` | Checks one scenario with AnTT and prints its report. |
| `make demo` | Builds the Rattle programs, checks their contracts, runs the cases and rechecks the scenario certificates with both AnTT Core kernels. |

The CLI exits with status 2 on malformed input, a type error or a failed
expectation. Generating an AnTT file alone leaves its proofs unchecked.
`make prove` and `make verify` write `build/Lib.antt` and run
`antt check --no-cache` on it. `make verify` also writes `build/report.txt`.

Names start with an ASCII letter. Subsequent characters can also be ASCII
digits or underscores. Names are case sensitive. Leave `arg_` and `answer_`
prefixes free for generated declarations. Use `#` for a comment on its own
line. Put the opening brace of a declaration on its first line. Write each
case statement on its own line and close the case with `}` on a separate line.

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
`make demo` also exports one JSON report per demo to `demos/build/`.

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

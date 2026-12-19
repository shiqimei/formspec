# FormSpec language guide

Each demo keeps its requirements, properties, examples and expected answers
in `requirements.fs`. Choose **typed predicates** for decisions over known
data or **signed evidence** for reports that can be missing or contradictory.
The compiler currently accepts one of these two models per invocation.

## Running a specification

After [setup](README.md#setup), run these commands from the repository root.

```sh
make formspec
bazel-bin/formspec demos/delivery/requirements.fs
bazel-bin/formspec --case boundary demos/delivery/requirements.fs
bazel-bin/formspec --emit-contract /dev/stdout demos/delivery/requirements.fs
make prove SPEC=demos/delivery/requirements.fs
make verify CASE='--case boundary demos/delivery/requirements.fs'
```

| Operation | Result |
| --- | --- |
| `formspec FILE.fs` | Evaluates all default cases. With no cases it evaluates the active evidence or prints the typed AnTT module. |
| `--case NAME` | Evaluates one named case and checks the matching expectation. |
| `--assume ID` | Activates a suggested fact or rule for this run. Repeat to combine suggestions. |
| `--emit-contract PATH` | Writes a general AnTT contract. Cases are validated and excluded from the contract. |
| `--emit-antt PATH` | Writes a scenario certificate. Select one case if the file has cases. |
| `--list-cases` | Prints the inputs for the demo runner without checking the expected answers. |
| `make prove SPEC=FILE.fs` | Generates and checks the contract and its theorems with AnTT. |
| `make verify CASE='--case NAME FILE.fs'` | Checks one scenario with AnTT and prints its report. |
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

## Typed predicates

### Types and expressions

`Bool` has values `true` and `false`. `Nat` counts whole units. `Money`
counts whole cents. Both numeric types are nonnegative. Decimal integer
literals can stand for either type. A `Money` variable and a `Nat` variable
cannot be compared or substituted for one another.

```text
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

The [delivery specification](demos/delivery/requirements.fs) states that a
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
Both numeric types lower to AnTT's unbounded `ℕ`. The Rattle delivery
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

The [cancellation specification](demos/cancellation/requirements.fs) treats
`shipped` and `!shipped` as independent claims. A missing shipment report
leaves both signs open. This differs from Boolean negation on a known value.

```text
input paid
input !shipped
input shipped
input !dispatch_in_ledger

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
make verify CASE='--case ledger demos/cancellation/requirements.fs demos/cancellation/carrier.fs'
make verify CASE='--case ledger --assume complete_ledger demos/cancellation/requirements.fs demos/cancellation/carrier.fs'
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
with `bazel-bin/formspec --emit-contract /dev/stdout demos/release/requirements.fs`.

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

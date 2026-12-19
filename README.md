# FormSpec

What does `subtotal >= 5000` mean? In the checkout demo it means at least
50 US dollars in merchandise before shipping and tax. The specification
defines the unit, currency and scope of the comparison alongside the rule.

FormSpec is a requirements language written in Rattle. An agent translates
the request into a single `requirements.spec` file. Review the types, decisions,
properties and examples together, run the examples, then prove the properties
and check the implementation against the generated AnTT contract.

Here is a runnable excerpt from [checkout](demos/delivery/requirements.spec).

```text
spec Delivery {
    description "Decide whether checkout should offer free delivery for one order."

    type Money = Nat {
        unit "cent"
        currency "USD"
    }

    entity Order {
        subtotal: Money description "Merchandise subtotal before shipping and tax."
        domestic: Bool description "The delivery address is in the United States."
        plus_member: Bool description "The customer has an active Plus membership at checkout."
    }

    predicate free_delivery(order: Order) {
        description "US orders qualify at $50.00 or more. Plus members qualify at any US subtotal."
        order.domestic & (order.subtotal >= 5000 | order.plus_member)
    }

    theorem threshold_inclusive {
        forall order: Order,
            order.domestic & order.subtotal >= 5000 -> free_delivery(order)
    }

    theorem membership_can_waive_the_minimum {
        exists order: Order,
            order.subtotal < 5000 & free_delivery(order)
        witness Order { subtotal: 1, domestic: true, plus_member: true }
    }

    ask free_delivery description "Does this order qualify for free delivery?"

    case boundary {
        given Order { subtotal: 5000, domestic: true, plus_member: false }
        expect supported
    }
}
```

`case` checks one order. `forall` asks for a proof covering every order.
`exists` requires a concrete witness or an expression that constructs one.
AnTT checks that the witness satisfies the property. `expect` checks the
computed answer and never supplies evidence.

## Bootstrap FormSpec

[FormSpec defines its own language](src/formspec.spec). The same file gives
the grammar of `syntax` itself, defines the scope of a witness, classifies
signed evidence and states properties of these decisions. For example,
`in_scope(binding_index, witness_index)` requires a strictly earlier binder.
The compiler calls that predicate when it checks a witness. AnTT checks
`no_forward_witness` for every pair of indices.

After [setup](#setup), run the bootstrap and use the generated language.

```sh
make bootstrap
bazel-bin/formspec --language build/stage2.spec demos/delivery/requirements.spec
bazel-bin/formspec --describe src/formspec.spec
```

The [Rattle seed](src/seed.rt) reads the productions. The resulting parser
reads the entire definition and regenerates a normalized `.spec`. That file
starts the next round independently. `make bootstrap` requires identical
definitions, identical AnTT contracts and matching results on the demos.
It checks 12 language theorems and three cases with AnTT and both Core
kernels. Inspect `build/formspec.json` and `bootstrap/build/check.log`.

The [language guide](GUIDE.md#defining-formspec) shows how to add a keyword
without rebuilding the binary and how to make a witness proof fail. This
bootstrap covers the language definition. The parsing engine, elaborator,
evaluator and AnTT emitter remain Rattle code.

## Read a specification as an agent

After [setup](#setup), use `make describe` to print a JSON description of
checkout. To inspect a different decision, pass its `.spec` file.

```sh
make describe SPEC=demos/cancellation/requirements.spec
```

The [description generator](src/describe.rt) reads the same declarations
as the checker. It pairs business descriptions with the formal expressions,
questions and expected outcomes. In the cancellation demo, `!shipped` means
the warehouse explicitly confirmed that the order has yet to ship. An empty
ledger supports a different claim. The report lists the proposed connection
as an inactive `suggest` and keeps both expected outcomes visible.

The JSON is a view of the specification. Edit the `.spec` file to change it.
AnTT checks the formal properties. Reviewers check that the descriptions,
units and input mappings match the intended business meaning.

## Run the demos

After [setup](#setup), run the following commands from the repository root.
The translations are checked in. No model or API key is needed.

```sh
make demo
make prove SPEC=demos/delivery/requirements.spec
make verify CASE='--case boundary demos/delivery/requirements.spec'
```

| Executable requirements | Rattle implementation | What to check |
| --- | --- | --- |
| [Delivery](demos/delivery/requirements.spec) | [`free_delivery`](demos/src/delivery.rt) | The threshold includes 5,000 cents. International orders always incur a charge. |
| [Cancellation](demos/cancellation/requirements.spec) | [`can_cancel`](demos/src/cancellation.rt) | Does an empty ledger establish that the order has yet to ship? |
| [Release](demos/release/requirements.spec) | [`may_deploy`](demos/src/release.rt) | A waiver and passing checks permit a release while a freeze forbids it. |

`make demo` first bootstraps the language, then checks three Rattle
implementations, compares their results with all 13 default cases and
checks 14 AnTT scenario certificates. The
extra run explores an unconfirmed ledger assumption. Selected results include

```text
delivery/below opposed
delivery/boundary supported
delivery/member supported
delivery/abroad opposed
release/collision conflict
cancellation/ledger unknown
cancellation/ledger assuming complete_ledger supported
```

## Follow one decision through the compiler

```text
Human request → Agent-authored requirements.spec
                  ├─ Descriptions, declarations and cases → JSON for agents
                  ├─ Cases → FormSpec evaluation → AnTT scenario certificates
                  └─ Types, predicates, theorems → AnTT contracts and proofs
                                                     ↓
                              Rattle implementation + bindings → checked ensures
```

1. The [parser](src/syntax.rt) runs the [grammar](src/formspec.spec).
   The [reader](src/spec.rt) collects declarations and isolates each case.
   The [typed compiler](src/typed.rt) checks fields, predicate calls, operators
   and witness types. It emits AnTT records, Boolean functions and quantified
   propositions. Inspect `bazel-bin/demos/specs/Delivery.antt` after `make demo`.
2. The [bindings](demos/specs/Bindings.antt) build an `Order` from the
   checkout arguments and call `free_delivery` and `charge_delivery`.
   The comparisons come directly from the `.spec` file.
3. Rattle checks this [implementation](demos/src/delivery.rt) for every
   combination of its Boolean inputs and every `u32` subtotal.

```rattle
#[total]
pub fn free_delivery(domestic: bool, plus: bool, subtotal_cents: u32) -> (bool, bool)
    ensures { result ≡ policy.free_delivery domestic plus subtotal_cents }
{
    let free = domestic && (plus || subtotal_cents >= 5_000);
    (free, !free)
}
```

### Reproduce a counterexample

Make the threshold exclusive in a scratch copy of the predicate. Leave the
theorems intact.

```sh
mkdir -p build
sed 's/order.subtotal >= 5000 |/order.subtotal > 5000 |/' \
  demos/delivery/requirements.spec > build/exclusive.spec
make prove SPEC=build/exclusive.spec
```

AnTT rejects `threshold_inclusive`. Its counterexample has `domestic = true`,
`plus_member = false` and `subtotal = 5000`. This check works even if you
remove the boundary case. Changing only the comparison in the Rattle
implementation would instead fail its `ensures` proof during `make demo`.

## Explore an assumption

Cancellation uses independent positive and negative evidence. In the
`ledger` case, support has a payment confirmation and an empty dispatch
ledger. The team has yet to confirm whether every shipment appears immediately.

```text
suggest complete_ledger: !dispatch_in_ledger -> !shipped | Support suspects every shipment appears immediately. The integration team has never confirmed this.
expect unknown
expect supported assuming complete_ledger
```

Run the case with the proposal disabled, then enable it for one run.

```sh
make verify
make verify CASE='--case ledger --assume complete_ledger demos/cancellation/requirements.spec'
```

The [language guide](GUIDE.md) shows how adding an independent carrier report
exposes a conflict. Use the [agent instructions](demos/TRANSLATE.md) to turn
another request into a reviewable `.spec` specification.

## What the proofs cover

- **Properties.** `make prove` checks the generated contract, including the
  six quantified delivery theorems. AnTT's `grind` tactic can fail to find a
  proof. Inspect any counterexample before changing a requirement.
- **Scenarios.** Typed certificates check concrete predicate results by
  reduction. For signed evidence, the [theory](theory/src/Lib.antt) checks a
  derivation or counterexample for each sign. `make demo` rechecks the
  certificates with both AnTT Core kernels using a fresh cache. See
  `demos/build/check.log`.
- **Implementations.** Rattle checks the three total decision functions
  against the generated contracts through the bindings. It also checks
  [suggestion admission](src/kernel.rt) and [additional properties](demos/proofs/Lib.antt).
- **Trust.** People review the translation, the input evidence and the
  bindings. The FormSpec compiler has no proof of semantic preservation.
  Arithmetic relies on the trusted AnTT `nat` extension. The upstream toolchain
  has its own [trust assumptions](https://github.com/anthropics/rattle/tree/3237c1496bb7566637d2bacf51c67d8c984d4e56#security-considerations).

## Setup

Use x86-64 Linux with AVX2, GNU Make, Bazelisk installed as `bazel`, GCC
and rustup. FormSpec pins Bazel 9.3.1 and expects a sibling Rattle checkout.
Start in the directory that will contain both repositories.

```sh
git clone https://github.com/shiqimei/formspec.git
git clone https://github.com/anthropics/rattle.git
git -C rattle checkout 3237c1496bb7566637d2bacf51c67d8c984d4e56
```

Follow the [upstream bootstrap instructions](https://github.com/anthropics/rattle/tree/3237c1496bb7566637d2bacf51c67d8c984d4e56/rattle#building-from-source)
to produce `rattle/rattle/build/rattle`. The initial bootstrap can take
several hours. Build the standalone checkers from the same checkout.

```sh
(cd rattle/antt && cargo build --locked --release -p antt -p antt-core)
export PATH="$PWD/rattle/antt/target/release:$PATH"
cd formspec
make demo
```

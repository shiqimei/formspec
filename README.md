# FormSpec

Can support cancel a paid order when the ledger has no dispatch entry?
**Unknown.** If every shipment appears in the ledger immediately, the answer
changes to **supported**. Who confirmed that guarantee?

FormSpec makes assumptions like this visible. An agent translates an English
brief into rules and evidence that a reviewer can inspect. FormSpec runs the
rules, explains each answer and compiles the policy into an AnTT contract.
Rattle checks that the implementation satisfies that contract for every
allowed input.

## Run the demos

With the [toolchain installed](#setup), run this from the repository root.

```sh
make demo
```

The agent's translations are checked in. The demo needs no model or API key.
It builds the Rattle programs, checks six business theorems, compares the
programs with FormSpec on 13 cases and checks 14 scenario certificates.
The extra certificate covers the proposed ledger assumption.

| English brief | Agent translation | Rattle implementation | What to look for |
| --- | --- | --- | --- |
| [Can we cancel?](demos/cancellation/requirements.md) | [Policy](demos/cancellation/policy.form) · [4 cases](demos/cancellation/cases) | [`can_cancel`](demos/src/cancellation.rt) | An empty ledger and an explicit warehouse report carry different evidence. |
| [Is delivery free?](demos/delivery/requirements.md) | [Policy](demos/delivery/policy.form) · [4 cases](demos/delivery/cases) | [`free_delivery`](demos/src/delivery.rt) | A single cent changes the answer for a domestic nonmember. |
| [May we deploy?](demos/release/requirements.md) | [Policy](demos/release/policy.form) · [5 cases](demos/release/cases) | [`may_deploy`](demos/src/release.rt) | A waiver can authorize a release while a freeze forbids it. |

When the two programs agree, the demo prints one result per case.

```text
cancellation/ledger unknown
cancellation/waiting supported
cancellation/collected opposed
cancellation/disputed conflict
delivery/below opposed
delivery/boundary supported
delivery/member supported
delivery/abroad opposed
release/unreviewed unknown
release/approved supported
release/waived supported
release/frozen opposed
release/collision conflict
```

## From one sentence to a proof

**1. Give an agent the brief.** The [checkout requirement](demos/delivery/requirements.md)
starts with this sentence.

> Offer free delivery on a domestic order when its merchandise subtotal is at
> least 5,000 cents or the customer is a Plus member.

**2. Review the translation.** Following the [agent instructions](demos/TRANSLATE.md),
the agent split the two sufficient conditions into separate rules. Here is
the relevant part of [the policy](demos/delivery/policy.form).

```text
input domestic
input plus_member
input subtotal_at_least_5000

rule domestic_subtotal: domestic & subtotal_at_least_5000 -> free_delivery | Offer free delivery on a domestic order with a merchandise subtotal of at least 5,000 cents.
rule domestic_plus: domestic & plus_member -> free_delivery | Offer free delivery on a domestic order for a Plus member.

ask free_delivery
```

The full policy also specifies who pays. The [boundary case](demos/delivery/cases/boundary.form)
records 5,000 cents as evidence for `subtotal_at_least_5000`. A reviewer
can check the raw amount in the evidence source.

**3. Compile the policy.** The [Bazel rule](demos/BUILD.bazel) runs the
[FormSpec compiler](src/contract.rt) whenever the policy changes. Inspect
the generated predicate after `make demo`.

```sh
cat bazel-bin/demos/specs/Delivery.antt
```

The generated `answer_free_delivery` returns two booleans, one for evidence
in favor and one for evidence against. The [AnTT bindings](demos/specs/Bindings.antt)
map the concrete subtotal to `leb 5000 cents` and `ltb cents 5000`. This is
where the meaning of the threshold enters the contract.

**4. Implement checkout in Rattle.** The [implementation](demos/src/delivery.rt)
takes a `u32` subtotal. Its `ensures` clause connects both return values to
the generated policy through the bindings.

```rattle
#[total]
pub fn free_delivery(domestic: bool, plus: bool, subtotal_cents: u32) -> (bool, bool)
    ensures { result ≡ policy.free_delivery domestic plus subtotal_cents }
{
    let free = domestic && (plus || subtotal_cents >= 5_000);
    (free, !free)
}
```

**5. Prove a business property.** The [AnTT proofs](demos/proofs/Lib.antt)
also establish the exact threshold for every domestic nonmember.

```antt
pub domestic_nonmember_threshold :
    (cents : ℕ) → free_delivery true false cents ≡ (leb 5000 cents, ltb cents 5000)
domestic_nonmember_threshold cents = grind
```

### Try to break the proofs

Make one edit at a time and run `bazel build //demos:decisions`. Restore the
original line after each experiment.

| Edit | What the checker finds |
| --- | --- |
| In [delivery.rt](demos/src/delivery.rt), replace `>= 5_000` with `> 5_000`. | The contract fails at exactly 5,000 cents for a domestic nonmember. |
| In the [release policy](demos/release/policy.form), remove `& checks_passed` from `allow_release`. | The regenerated contract disagrees with the implementation. `waiver_still_requires_checks` also fails on a waived build without passing checks, a combination absent from the five examples. |

## Explore an assumption

`make verify` checks a single scenario and prints its evidence, blocked
rules and pending suggestions. It defaults to the ledger case.

```sh
make verify
make verify CASE='--assume complete_ledger demos/cancellation/policy.form demos/cancellation/cases/ledger.form'
```

The [case file](demos/cancellation/cases/ledger.form) keeps the support
agent's guess separate from the facts.

```text
suggest complete_ledger: !dispatch_in_ledger -> !shipped | The integration team has never confirmed that every shipment appears in the ledger immediately.
```

Add a [carrier report](demos/cancellation/carrier.form) to the same
snapshot to see why that assumption deserves review.

| Evidence | Assume `complete_ledger` | `can_cancel` |
| --- | --- | --- |
| Payment and ledger | No | `unknown` |
| Payment and ledger | Yes | `supported` |
| Payment, ledger and pickup | No | `opposed` |
| Payment, ledger and pickup | Yes | `conflict` |

The conflict gives the reviewer a concrete question for the integration
team. Can the carrier report pickup before the ledger updates?

## Write your own brief

Give an agent [the translation prompt](demos/TRANSLATE.md) and an English
`requirements.md` with named examples. Review the resulting `policy.form`
and case files before asking for an implementation. The [language guide](GUIDE.md)
covers syntax, file composition, proof certificates and the CLI.

## What the proofs cover

- **Scenarios.** The [AnTT theory](theory/src/Lib.antt) defines what follows
  from the active premises. AnTT checks a derivation or a counterexample for
  each sign of every question. Both AnTT Core kernels recheck the scenario
  proofs. Read `demos/build/release_collision.txt` for the reasoning,
  `demos/build/release_collision.antt` for the proof and `demos/build/check.log`
  for the checker output.
- **Implementations.** Rattle checks the three total functions against the
  generated policies through the handwritten bindings. It also checks the
  [admission function](src/kernel.rt) for suggested premises. The demo
  compares the [concrete calls](demos/src/main.rt) with the case files.
- **Human review.** The proofs assume that the inputs, the agent's translation
  and the bindings capture the intended meaning. The parser and policy
  compiler have no formal proof of semantic preservation. FormSpec accepts
  written suggestions from a person or an agent. It does not inspect model
  weights.

## Setup

Use x86-64 Linux with AVX2, GNU Make, Bazelisk installed as `bazel`, GCC
and rustup. This project pins Bazel 9.3.1 and expects a sibling Rattle
checkout. Start in the directory that will contain both repositories.

```sh
git clone https://github.com/shiqimei/formspec.git
git clone https://github.com/anthropics/rattle.git
git -C rattle checkout 3237c1496bb7566637d2bacf51c67d8c984d4e56
```

Follow the [upstream bootstrap instructions](https://github.com/anthropics/rattle/tree/3237c1496bb7566637d2bacf51c67d8c984d4e56/rattle#building-from-source)
to produce `rattle/rattle/build/rattle`. An initial compiler bootstrap can
take several hours. With that compiler in place, build the standalone
checkers from the same revision.

```sh
(cd rattle/antt && cargo build --locked --release -p antt -p antt-core)
export PATH="$PWD/rattle/antt/target/release:$PATH"
cd formspec
make demo
```

Rattle and AnTT are research previews. Review the upstream
[trust assumptions](https://github.com/anthropics/rattle/tree/3237c1496bb7566637d2bacf51c67d8c984d4e56#security-considerations)
before relying on the results.

# Translate a brief into FormSpec

Give an agent this task and a directory containing `requirements.md`.

> Read the brief as the source of truth. Write `policy.form` and one
> `cases/<row>.form` per named example using the conventions below. Keep
> the business question separate from the answer. List any assumptions
> requiring human confirmation in your reply. Do not change the brief,
> implement the feature or encode expected answers as facts.

## Translation conventions

1. Choose one positive question such as `ask can_cancel`. Each file describes
   one decision about one subject. Use short English `snake_case` names.
2. In `policy.form`, declare each external piece of evidence with `input name`
   or `input !name`. Each sign has its own input. Inputs declare what a caller
   can supply. They assert nothing. Derive intermediate claims with rules.
3. Translate each sufficient condition to `rule id: first & second -> claim | source`.
   Use separate rules for alternatives. Encode an explicit prohibition with
   `!claim`. Keep both derivations when the brief gives no priority. Use
   acyclic rules for policies that will become Rattle contracts.
4. In each case file, write `fact id: claim | source` for the evidence in
   that row. Use `!claim` only if the source establishes it. Convert a known
   numeric comparison into a signed observation and retain the raw value and
   threshold in the source. Leave the numeric comparison in the Rattle
   implementation for verification.
5. Put a plausible but unconfirmed inference in the relevant case as
   `suggest id: premise -> claim | reason to confirm`. Keep it disabled.
   Never invent an exemption, priority, or missing event.
6. Use a unique ID for each statement in a combined policy and case.
   Cite the sentence or row after `|` in plain English. End the policy with
   the question. Keep the files in English and return any unsupported
   requirement for review.

## Review before implementation

Compare the translation with the brief in both directions. Check that each
rule has a source and that every requirement appears in the model. Read the
question aloud, especially for negative wording. Run the case both with and
without each suggested premise. An AnTT proof cannot tell you that a sentence
was mistranslated.

## Hand the reviewed policy to an implementation agent

For a new demo under `demos/<topic>/`, give the implementation agent the
reviewed files and the following task. Use [delivery](delivery/requirements.md)
as a worked example.

> Keep the brief, policy and cases fixed. Compile the policy with
> `--emit-contract` and register the generated module in `demos/BUILD.bazel`
> and `demos/specs/Lib.antt`. Map the concrete arguments to the generated
> inputs in `demos/specs/Bindings.antt`. Explain each mapping that needs
> human judgment. Implement a total Rattle function in `demos/src/` with
> an `ensures` clause equating its result to the bound policy. Add a call
> for each named case in `demos/src/main.rt`. Prove a business property
> beyond the listed examples in `demos/proofs/Lib.antt`. Run `make demo`.
> Try one plausible implementation mistake, confirm the proof fails, then
> restore the correct code and rerun the demo. Return the counterexample
> and any remaining assumptions. If the policy needs revision, explain
> the discrepancy before changing it.

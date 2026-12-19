#!/usr/bin/env bash
set -euo pipefail

cli=bazel-bin/formspec
baseline=demos/refund/baseline.spec
candidate=demos/refund/requirements.spec
challenge=demos/refund/challenge.spec
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
report=$work/report.json

check_status() {
    local expected=$1 actual=0
    shift
    "$cli" check --json "$@" > "$report" || actual=$?
    if [[ $actual != "$expected" ]]; then
        cat "$report"
        echo "Expected exit $expected, got $actual" >&2
        exit 1
    fi
}

assert_report() {
    jq -e "$1" "$report" >/dev/null || { cat "$report"; exit 1; }
    echo "Checked $2"
}

"$cli" --describe "$baseline" "$candidate" | jq -e '
    (.review.obligations | length == 6 and all(.status == "unchecked")) and
    any(.review.entries[]; .id == "R3" and .covered_by == ["approve"])' >/dev/null

check_status 0 --baseline "$baseline" "$candidate" "$challenge"
assert_report '.ok and .ready and .outstanding == 0 and .contract.status == "proved" and
    any(.types[]; .name == "Seconds" and .unit == "second") and
    (.obligations | length == 6 and all(.status == "proved")) and
    (.cases | length == 7 and all(.result == "passed" and .proof == "proved")) and
    any(.obligations[]; .kind == "soundness" and .requires == ["Ledger","Inspection"])' 'the independent refund baseline'

sed 's/request.verifiedDefect \& !request.alreadyRefunded/request.verifiedDefect/' "$candidate" > "$work/over.spec"
check_status 1 --baseline "$baseline" "$work/over.spec"
assert_report '(.ready | not) and all(.cases[]; .result == "passed" and .proof == "proved") and
    [.obligations[] | select(.status != "proved") | .kind] == ["soundness"] and
    any(.obligations[]; .status == "not_proved" and (.diagnostic | contains("NoProofFound")))' 'extra approvals despite passing examples'

sed '/(request.age <= 2592000/d; s/) |$/)/' "$candidate" > "$work/under.spec"
check_status 1 --baseline "$baseline" "$work/under.spec"
assert_report 'all(.cases[]; .result == "passed") and
    [.obligations[] | select(.status != "proved") | .kind] == ["completeness"]' 'missed approvals despite passing examples'

sed 's/ordinary(request) | exception(request)/ordinary(request)/' "$baseline" > "$work/omitted.spec"
check_status 1 --baseline "$work/omitted.spec" "$work/under.spec"
assert_report 'all(.obligations[]; .status == "proved") and
    any(.gaps[]; .code == "uncovered_intent" and .id == "R3")' 'a shared omission despite both implications holding'

sed '/assumption Inspection {/,/^    }/s/status confirmed/status proposed/; s/status resolved answer .*/status open/' "$baseline" > "$work/draft.spec"
check_status 1 --baseline "$work/draft.spec" "$candidate"
assert_report '(.ready | not) and .outstanding == 0 and
    any(.gaps[]; .code == "unconfirmed_assumption") and any(.gaps[]; .code == "open_question")' 'unresolved review items independently of proof success'

sed 's/age: 2592000/age: 2592001/' "$baseline" > "$work/witness.spec"
check_status 1 --baseline "$work/witness.spec" "$candidate"
assert_report 'any(.obligations[]; .intent == "R3" and .kind == "reachability" and .status == "not_proved")' 'a witness that misses its own branch'

sed 's/expect supported/expect opposed/g' "$challenge" > "$work/bad cases.spec"
check_status 1 --baseline "$baseline" "$candidate" "$work/bad cases.spec"
assert_report '(.cases | length == 7) and any(.cases[]; .result == "failed" and .proof == "blocked" and .name == "final_sale_defect")' 'all case results after a mismatch'

check_status 0 demos/cancellation/requirements.spec
assert_report '.ok and (.ready | not) and (.cases | length == 5) and
    any(.cases[]; .assuming == "complete_ledger" and .proof == "proved" and
        any(.clauses[]; .kind == "suggest" and .id == "complete_ledger"))' 'default and assumed scenario certificates'

check_status 1 checks/cycle.spec
assert_report 'any(.gaps[]; .code == "ambiguous_query") and all(.cases[]; .result == "blocked")' 'ambiguous case questions'

if "$cli" --case ledger --assume complete_ledger --assume complete_ledger demos/cancellation/requirements.spec 2>"$work/duplicate"; then
    exit 1
fi
grep -q 'duplicate assumption' "$work/duplicate"
printf 'suggest uncertain: paid | Unconfirmed payment.\n' > "$work/suggestion.spec"
sed 's/expect unknown/expect opposed/' demos/cancellation/requirements.spec > "$work/incorrect.spec"
if "$cli" --case ledger "$work/incorrect.spec" "$work/suggestion.spec" 2>"$work/expectation"; then
    exit 1
fi
grep -q 'expected opposed, got unknown' "$work/expectation"
echo 'Checked that a pending suggestion cannot suspend an assertion'
printf 'spec Invalid { predicate malformed(value: Bool) { ! } }\n' > "$work/error.spec"
check_status 2 "$work/error.spec"
assert_report '(.ok | not) and (.error | contains("error.spec:1:")) and .contract.status == "blocked"' 'machine-readable parse errors'

check_status 0 --baseline checks/review/baseline.spec checks/review/decision.spec
assert_report '.ready and (.obligations | length == 4 and all(.status == "proved")) and
    any(.obligations[]; .kind == "declared" and .name == "boundary")' 'multiple parameters and an authored theorem'

check_status 1 checks/review/baseline.spec checks/review/decision.spec
assert_report '(.ready | not) and any(.gaps[]; .code == "missing_baseline")' 'explicit baseline selection'

printf 'implements Capacity by within\n' > "$work/self.spec"
check_status 1 --baseline checks/review/baseline.spec "$work/self.spec"
assert_report 'any(.gaps[]; .code == "circular_comparison")' 'a self-comparison'

printf 'predicate unitless(amount: Nat, limit: Nat) { amount <= limit }\nimplements Capacity by unitless\n' > "$work/units.spec"
check_status 1 --baseline checks/review/baseline.spec "$work/units.spec"
assert_report 'any(.gaps[]; .code == "signature_mismatch")' 'a nominal type mismatch'

sed 's/formal within/formal absent requires Clock/' checks/review/baseline.spec > "$work/missing.spec"
check_status 1 --baseline "$work/missing.spec" checks/review/decision.spec
assert_report 'any(.gaps[]; .code == "missing_formalization") and
    any(.gaps[]; .code == "unknown_assumption")' 'unresolved references'

sed '/witness 10/d' checks/review/baseline.spec > "$work/partial.spec"
check_status 1 --baseline "$work/partial.spec" checks/review/decision.spec
assert_report 'any(.gaps[]; .code == "witness_count") and
    any(.obligations[]; .kind == "reachability" and .status == "blocked")' 'missing witnesses'

printf 'theorem cannot_hold { false }\n' > "$work/unproved.spec"
check_status 1 "$work/unproved.spec"
assert_report '.contract.status == "blocked" and
    any(.obligations[]; .name == "cannot_hold" and .status == "not_proved")' 'an unproved source theorem'

printf 'theorem always_holds { true }\n' > "$work/valid.spec"
ln -s /bin/false "$work/antt-core"
PATH="$work:$PATH" check_status 1 "$work/valid.spec"
assert_report '.contract.status == "blocked" and all(.obligations[]; .status == "blocked") and
    (.contract.diagnostic | contains("Core"))' 'a failed Core checker'

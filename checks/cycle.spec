spec CircularReports {
    description "Mutual references cannot establish a claim without an independent report."
    rule first: second -> first | First report cites the second.
    rule second: first -> second | Second report cites the first.
    ask first
    ask second
    case unsupported {
        suggest start: first | An independent report is pending.
        suggest dispute: !second | An objection is pending.
        expect unknown
        expect supported assuming start
    }
}

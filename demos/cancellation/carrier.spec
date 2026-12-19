spec CarrierReport {
    description "An independent carrier report about order 42 can be combined with the cancellation evidence."
    fact tracking: shipped | The carrier independently confirmed pickup of order 42.
    ask shipped description "Does the evidence establish pickup of this order?"
}

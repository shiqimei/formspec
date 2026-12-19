spec CapacityDecision {
    predicate accept(weight: Weight, maximum: Weight) { maximum >= weight }
    implements Capacity by accept
    theorem boundary { forall amount: Weight, accept(amount, amount) }
}

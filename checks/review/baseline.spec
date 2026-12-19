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

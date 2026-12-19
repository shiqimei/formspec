spec RefundDecision {
    description "Evaluate the submitted request using the independent refund policy."
    predicate approve(request: Request) {
        (!request.alreadyRefunded & request.age <= 1209600 & !request.finalSale & !request.opened) |
        (request.age <= 2592000 & request.verifiedDefect & !request.alreadyRefunded)
    }
    implements Refund by approve
    ask approve

    case unopened {
        given Request { age: 86400, opened: false, finalSale: false, verifiedDefect: false, alreadyRefunded: false }
        expect supported
    }
    case exact_limit {
        given Request { age: 1209600, opened: false, finalSale: false, verifiedDefect: false, alreadyRefunded: false }
        expect supported
    }
    case one_second_late {
        given Request { age: 1209601, opened: false, finalSale: false, verifiedDefect: false, alreadyRefunded: false }
        expect opposed
    }
    case already_paid {
        given Request { age: 0, opened: false, finalSale: false, verifiedDefect: false, alreadyRefunded: true }
        expect opposed
    }
}

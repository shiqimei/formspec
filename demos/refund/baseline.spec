spec RefundBaseline {
    description "Review the policy independently from the code that makes a refund decision."

    type Seconds = Nat { unit "second" }
    entity Request {
        age: Seconds description "Elapsed time from delivery to submission. A day is 86400 seconds."
        opened: Bool
        finalSale: Bool
        verifiedDefect: Bool
        alreadyRefunded: Bool
    }

    assumption Ledger {
        description "The payment ledger supplies a current, accurate prior refund flag."
        origin "Payments integration contract"
        status confirmed
    }
    assumption Inspection {
        description "Only a signed inspection by the returns team sets the defect flag."
        origin "Warehouse integration contract"
        status confirmed
    }
    question Authority {
        description "Who can certify a defect?"
        status resolved answer "The returns team after inspecting the item."
    }

    intent R1 {
        description "Never pay a second refund, including for defective items."
        origin "Refund policy section 1"
        status confirmed
        formal firstRefund
        requires Ledger
        witness Request { age: 0, opened: false, finalSale: false, verifiedDefect: false, alreadyRefunded: false }
    }
    intent R2 {
        description "Unopened items outside final sale qualify through day 14 inclusive."
        origin "Refund policy section 2"
        status confirmed
        formal ordinary
        witness Request { age: 1209600, opened: false, finalSale: false, verifiedDefect: false, alreadyRefunded: false }
    }
    intent R3 {
        description "Verified defects qualify through day 30 inclusive, even on opened or final-sale items."
        origin "Refund policy section 3"
        status confirmed
        formal exception
        requires Inspection
        witness Request { age: 2592000, opened: true, finalSale: true, verifiedDefect: true, alreadyRefunded: false }
    }
    intent Refund {
        description "Approve exactly the first refund requests that satisfy either eligibility rule."
        status confirmed
        formal entitled
        witness Request { age: 86400, opened: false, finalSale: false, verifiedDefect: false, alreadyRefunded: false }
    }

    predicate firstRefund(request: Request) { !request.alreadyRefunded }
    predicate ordinary(request: Request) {
        !request.opened & !request.finalSale & request.age <= 1209600
    }
    predicate exception(request: Request) {
        request.verifiedDefect & request.age <= 2592000
    }
    predicate entitled(request: Request) {
        firstRefund(request) & (ordinary(request) | exception(request))
    }
}

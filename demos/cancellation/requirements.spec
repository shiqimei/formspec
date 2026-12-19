spec Cancellation {
    description "Decide whether support can cancel an order. Missing evidence leaves the answer open. Keep conflicting reports visible."

    input paid description "The payment service confirmed receipt of payment."
    input !shipped description "The warehouse explicitly confirmed that the order has not shipped."
    input shipped description "A carrier confirmed pickup of the order."
    input !dispatch_in_ledger description "A ledger search found no dispatch entry. The order may still have shipped."

    rule cancel_unshipped: paid & !shipped -> can_cancel | Support can cancel a paid order when the warehouse confirms it has not shipped.
    rule block_shipped: shipped -> !can_cancel | A shipment confirmation forbids cancellation. Neither report takes priority.

    ask can_cancel description "Does the available evidence permit cancellation?"

    case ledger {
        description "The warehouse has not reported. Check the unconfirmed ledger assumption separately."
        fact payment: paid | The payment service confirmed payment for order 42.
        fact lookup: !dispatch_in_ledger | The ledger has no dispatch entry for order 42.
        suggest complete_ledger: !dispatch_in_ledger -> !shipped | Support suspects every shipment appears immediately. The integration team has never confirmed this.
        expect unknown
        expect supported assuming complete_ledger
    }

    case waiting {
        description "Payment and an explicit warehouse report support cancellation."
        fact payment: paid | The payment service confirmed payment for order 42.
        fact warehouse: !shipped | The warehouse confirms that order 42 has not shipped.
        expect supported
    }

    case collected {
        description "The carrier has already collected the order."
        fact payment: paid | The payment service confirmed payment for order 42.
        fact carrier: shipped | The carrier confirms pickup of order 42.
        expect opposed
    }

    case disputed {
        description "The warehouse and carrier disagree about shipment."
        fact payment: paid | The payment service confirmed payment for order 42.
        fact warehouse: !shipped | The warehouse reports that order 42 has not shipped.
        fact carrier: shipped | The carrier confirms pickup of order 42.
        expect conflict
    }
}

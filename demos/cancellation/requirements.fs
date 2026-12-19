input paid
input !shipped
input shipped
input !dispatch_in_ledger

rule cancel_unshipped: paid & !shipped -> can_cancel | Support can cancel a paid order when the warehouse confirms it has not shipped.
rule block_shipped: shipped -> !can_cancel | A shipment confirmation forbids cancellation. Neither report takes priority.

ask can_cancel

case ledger {
    fact payment: paid | The payment service confirmed payment for order 42.
    fact lookup: !dispatch_in_ledger | The ledger has no dispatch entry for order 42.
    suggest complete_ledger: !dispatch_in_ledger -> !shipped | Support suspects every shipment appears immediately. The integration team has never confirmed this.
    expect unknown
    expect supported assuming complete_ledger
}

case waiting {
    fact payment: paid | The payment service confirmed payment for order 42.
    fact warehouse: !shipped | The warehouse confirms that order 42 has not shipped.
    expect supported
}

case collected {
    fact payment: paid | The payment service confirmed payment for order 42.
    fact carrier: shipped | The carrier confirms pickup of order 42.
    expect opposed
}

case disputed {
    fact payment: paid | The payment service confirmed payment for order 42.
    fact warehouse: !shipped | The warehouse reports that order 42 has not shipped.
    fact carrier: shipped | The carrier confirms pickup of order 42.
    expect conflict
}

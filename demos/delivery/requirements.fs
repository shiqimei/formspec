entity Order {
    subtotal: Money
    domestic: Bool
    plus_member: Bool
}

predicate free_delivery(order: Order) {
    order.domestic & (order.subtotal >= 5000 | order.plus_member)
}

predicate charge_delivery(order: Order) {
    !order.domestic | (order.subtotal < 5000 & !order.plus_member)
}

theorem international_never_free {
    forall order: Order,
        !order.domestic -> !free_delivery(order)
}

theorem threshold_inclusive {
    forall order: Order,
        order.domestic & order.subtotal >= 5000 -> free_delivery(order)
}

theorem domestic_nonmember_threshold {
    forall order: Order,
        order.domestic & !order.plus_member ->
            free_delivery(order) == (order.subtotal >= 5000)
}

theorem delivery_is_decisive {
    forall order: Order,
        free_delivery(order) != charge_delivery(order)
}

theorem membership_can_waive_the_minimum {
    exists order: Order,
        order.subtotal < 5000 & free_delivery(order)
    witness Order { subtotal: 1, domestic: true, plus_member: true }
}

theorem member_at_any_subtotal {
    forall amount: Money,
    exists order: Order,
        order.subtotal == amount & order.plus_member & free_delivery(order)
    witness Order { subtotal: amount, domestic: true, plus_member: true }
}

ask free_delivery

case below {
    given Order { subtotal: 4999, domestic: true, plus_member: false }
    expect opposed
}

case boundary {
    given Order { subtotal: 5000, domestic: true, plus_member: false }
    expect supported
}

case member {
    given Order { subtotal: 1, domestic: true, plus_member: true }
    expect supported
}

case abroad {
    given Order { subtotal: 8000, domestic: false, plus_member: true }
    expect opposed
}

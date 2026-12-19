spec Delivery {
    description "Decide whether checkout should offer free delivery for one order."

    type Money = Nat {
        description "A whole number of US cents. 5000 represents $50.00."
        unit "cent"
        currency "USD"
    }

    entity Order {
        description "A checkout snapshot with all three inputs known."
        subtotal: Money
            description "Merchandise subtotal before shipping and tax."
        domestic: Bool
            description "The delivery address is in the United States."
        plus_member: Bool
            description "The customer has an active Plus membership at checkout."
    }

    predicate free_delivery(order: Order) {
        description "US orders qualify at $50.00 or more. Plus members qualify at any US subtotal."
        order.domestic & (order.subtotal >= 5000 | order.plus_member)
    }

    predicate charge_delivery(order: Order) {
        description "Charge for international orders and for US orders below $50.00 without Plus."
        !order.domestic | (order.subtotal < 5000 & !order.plus_member)
    }

    theorem international_never_free {
        description "Even Plus members pay for international delivery."
        forall order: Order,
            !order.domestic -> !free_delivery(order)
    }

    theorem threshold_inclusive {
        description "The minimum qualifying US subtotal includes exactly $50.00."
        forall order: Order,
            order.domestic & order.subtotal >= 5000 -> free_delivery(order)
    }

    theorem domestic_nonmember_threshold {
        description "For a US nonmember, meeting the minimum is necessary and sufficient."
        forall order: Order,
            order.domestic & !order.plus_member ->
                free_delivery(order) == (order.subtotal >= 5000)
    }

    theorem delivery_is_decisive {
        description "Exactly one of free delivery and paid delivery applies to every order."
        forall order: Order,
            free_delivery(order) != charge_delivery(order)
    }

    theorem membership_can_waive_the_minimum {
        description "At least one order below the usual minimum qualifies for free delivery."
        exists order: Order,
            order.subtotal < 5000 & free_delivery(order)
        witness Order { subtotal: 1, domestic: true, plus_member: true }
    }

    theorem member_at_any_subtotal {
        description "For each subtotal there is a qualifying Plus order. The witness chooses a US address."
        forall amount: Money,
        exists order: Order,
            order.subtotal == amount & order.plus_member & free_delivery(order)
        witness Order { subtotal: amount, domestic: true, plus_member: true }
    }

    ask free_delivery description "Does this order qualify for free delivery?"

    case below {
        description "A US nonmember is one cent short of the minimum."
        given Order { subtotal: 4999, domestic: true, plus_member: false }
        expect opposed
    }

    case boundary {
        description "A US nonmember spends exactly $50.00."
        given Order { subtotal: 5000, domestic: true, plus_member: false }
        expect supported
    }

    case member {
        description "A US Plus member spends one cent."
        given Order { subtotal: 1, domestic: true, plus_member: true }
        expect supported
    }

    case abroad {
        description "A Plus member spends $80.00 and ships outside the US."
        given Order { subtotal: 8000, domestic: false, plus_member: true }
        expect opposed
    }
}

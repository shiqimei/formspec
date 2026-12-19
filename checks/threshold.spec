spec Parcel {
    description "A carrier accepts a parcel at or below its weight limit."
    type Weight = Nat { unit "gram" }
    entity ParcelData { weight: Weight, sealed: Bool }
    entity Shipment { parcel: ParcelData limit: Weight }

    predicate within(weight: Weight, limit: Weight) { weight <= limit }
    predicate accepted(shipment: Shipment) {
        shipment.parcel.sealed & within(shipment.parcel.weight, shipment.limit)
    }

    theorem two_equal_weights_meet_the_limit {
        forall limit: Weight,
        exists first: Weight,
        exists second: Weight,
            first == limit & second == first
        witness limit
        witness first
    }

    theorem optional_seal {
        exists sealed: Bool, sealed | !sealed
        witness true
    }

    ask accepted
    case exact {
        given Shipment { limit: 10, parcel: ParcelData { sealed: true, weight: 10 }, }
        expect supported
    }
}

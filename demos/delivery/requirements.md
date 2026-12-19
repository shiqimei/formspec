# Should checkout offer free delivery?

Offer free delivery on a domestic order when its merchandise subtotal is at
least 5,000 cents or the customer is a Plus member. Charge for delivery on a
domestic order below that threshold when the customer is not a Plus member.
International delivery always carries a charge, including for Plus members.

Checkout supplies a subtotal in whole cents and two yes-or-no answers for
domestic destination and Plus membership. All three inputs are known.

| Basket | Destination | Plus member | Subtotal in cents |
| --- | --- | --- | ---: |
| `below` | Domestic | No | 4,999 |
| `boundary` | Domestic | No | 5,000 |
| `member` | Domestic | Yes | 1 |
| `abroad` | International | Yes | 8,000 |

Which baskets qualify for free delivery?

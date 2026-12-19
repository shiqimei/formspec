# Can we cancel order 42?

Customer support can cancel a paid order if the warehouse confirms it has
not shipped. A shipment confirmation forbids cancellation. Keep both reports
when the warehouse and carrier disagree. Neither team has priority.

The payment service confirmed payment for order 42. The order ledger has no
dispatch entry. A support agent wonders whether every shipment appears in the
ledger immediately. The integration team has never confirmed that guarantee.

Review these four independent snapshots of the paid order.

| Snapshot | What support knows |
| --- | --- |
| `ledger` | The ledger search is the only shipping information. |
| `waiting` | The warehouse explicitly confirms the order has not shipped. |
| `collected` | The carrier confirms pickup. |
| `disputed` | The warehouse reports no shipment and the carrier confirms pickup. |

Can support cancel in each snapshot? For `ledger`, also explore what the
answer would be if we trusted the support agent's assumption.

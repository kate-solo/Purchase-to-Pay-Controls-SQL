# Purchase-to-pay controls in SQL

**Business question:** Which payments slip past the internal controls of a purchasing department?

## Answer: 7.0%

of paid order items (12,864 of 182,692) fail at least one of five internal controls.
For services it is 60%; for standard goods it is 5.6%.

![Paid items failing each control](docs/failures_by_control.svg)

## What I would recommend

1. **Start with services.** In 53% of paid service items one person did two steps that should be separate, usually ordering the work and
   confirming it was done. Many companies accept that for services, because the person who ordered is the one who can judge the work. Then set a
   value above which a second person must confirm.
2. **Lock the order once an invoice is open.** On 3,320 items the price or quantity was changed while an invoice was on the books. The proper
   route is to cancel the invoice, correct the order and book again.
3. **Review by value, not from the top of the list.** 100 items hold 50% of the order value on the exception list.

Some controls already work. Only 154 items were paid with no goods on the books, and on orders that require goods before the invoice,
0 of 9,658 paid items broke that rule.

## The controls

| | Control | An item fails when | Items | Order value* |
|---|---|---|---|---|
| C1 | Three-way match | it has more invoices than goods receipts | 1,433 | €15.8 m |
| C2 | Invoice before order | the supplier's invoice is dated before the order | 3,191 | €41.1 m |
| C3 | Paid without goods | no goods receipt was open at the moment of payment | 154 | €0.5 m |
| C4 | Changed after invoice | price or quantity changed while an invoice was open | 3,320 | €96.4 m |
| C5 | Possible duplicate | same supplier, invoice day and total as another order (a lead, **not in the headline**) | 3,464 | €29.8 m |
| C6 | Segregation of duties | one person did two conflicting steps on the item | 5,940 | €112.9 m |

*Value of the orders concerned, not money lost. The publisher rescaled all amounts, so use them to compare, not as real euros.

## Data model

```mermaid
erDiagram
    dim_purchase_item ||--o{ fct_item_events : item_id
    dim_purchase_item ||--o{ fct_control_exceptions : item_id
    dim_control ||--o{ fct_control_exceptions : control_code
    fct_item_events {
        string activity
        int open_receipts
        int open_invoices
        boolean is_payment
    }
```

DuckDB + dbt; all calculations are SQL. Each control is one short file in [`models/controls`](models/controls).

## Queries worth reading

- [`fct_item_events.sql`](models/marts/fct_item_events.sql): a running count of open receipts and invoices. It exposes a trap: "Clear Invoice" also
  closes cancelled invoices. Reading each one as a payment gives 742 items paid without goods instead of 154.
- [`c6_segregation_of_duties.sql`](models/controls/c6_segregation_of_duties.sql): a small table of conflicting steps, joined twice to the log.
- [`c5_possible_duplicate.sql`](models/controls/c5_possible_duplicate.sql): and why it stays a lead. 99.9% of these items have their own
  goods receipt, so most are probably repeat orders.

## How it was checked

- **Against the publisher:** 76,349 orders, 251,734 items and 1,595,923 events, exactly as published.
- **Against another analysis:** a [report by CKM Analytix](https://ckmnet-website-blog.s3.amazonaws.com/CKM_BPI_Challenge2019_FINAL+(SUBMIT).pdf) found 3,384 completed items ordered and received by the same person, on a slightly
  smaller set. The same count here gives 3,411.
- **Errors planted on purpose:** 20 faulty items and 9 clean look-alikes ([list](seeds/planted_cases.csv)). All 20 were caught by the right
  control and no clean one was flagged. When the data itself is damaged, the tests fail, as they should.

## Limits

- An exception is a reason to look, not proof of a mistake or of fraud. There may be approvals outside this log.
- The log has no invoice numbers and no amount per invoice, so C1 compares counts, not amounts, and duplicates cannot be proven.
- On 1,429 paid items the log shows a higher item value on the invoice row. I do not count this: it is a whole multiple of the order value and is back to
  the order value at payment ([check](models/analysis/value_jump_check.sql)), so it looks like a trace of the data export. Counted, the headline would be 7.5%.
- With possible duplicates included, the headline would be 8.8%.
- 7,883 items have a payment without a recorded person, so segregation of duties is undercounted.
- 74 items have an invoice date more than a year before the order (some from 1948). I treat these as typing errors, not early invoices.

## Run it

```bash
pip install -r requirements.txt && python ingest/stream_log.py   # reads the 728 MB log as a stream, keeps 10 MB
python ingest/load.py && dbt build --profiles-dir .
python scripts/export_results.py
```

## Data and licence

B.F. van Dongen, *BPI Challenge 2019*, 4TU.ResearchData, [doi:10.4121/uuid:d06aff4b-79f0-45e6-8ec8-e19730c248f1](https://doi.org/10.4121/uuid:d06aff4b-79f0-45e6-8ec8-e19730c248f1),
licence [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Purchase orders of 2018 from a large multinational in coatings and paints based in the Netherlands;
company, supplier and user names were replaced with codes by the publisher. The raw data is not stored here, only a small sample for the tests. Code: MIT.

This is an independent portfolio project. It uses public data only and does not represent the data, systems or views of any employer.

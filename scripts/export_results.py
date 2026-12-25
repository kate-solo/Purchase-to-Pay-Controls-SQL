"""Export results, draw the chart and fill the README. Every number in the README comes from results/headline.json."""
import json
import pathlib
import re

import duckdb

ROOT = pathlib.Path(__file__).resolve().parents[1]
RES = ROOT / "results"
RES.mkdir(exist_ok=True)
con = duckdb.connect(str(ROOT / "data" / "p2p.duckdb"), read_only=True)


def one(sql: str) -> dict:
    cur = con.execute(sql)
    row = cur.fetchone()
    return dict(zip([d[0] for d in cur.description], row))


head = one("from headline")
for c in con.execute("select lower(control_code), items_failed, share_failed, order_value_eur / 1e6 from control_summary order by 1").fetchall():
    head |= {f"{c[0]}_items": c[1], f"{c[0]}_share": c[2], f"{c[0]}_value_m": c[3]}
head |= one("""select max(share_failing) filter (where item_type = 'Service') as service_share_failing,
    max(paid_items) filter (where item_type = 'Service') as service_items,
    max(share_failing) filter (where item_type = 'Standard') as standard_share_failing,
    max(share_c6) filter (where item_type = 'Service') as service_share_c6 from exceptions_by_item_type""")
head |= one("select items as value_jump_items, service_items as value_jump_service_items from value_jump_check")
head |= one("""select count(distinct i.item_id) filter (where e.in_headline or j.item_id is not null) / count(distinct i.item_id) as share_failing_with_value_jumps
    from dim_purchase_item as i left join fct_control_exceptions as e using (item_id)
    left join (select distinct v.item_id from fct_item_events as v join dim_purchase_item as d using (item_id)
               where v.activity = 'Record Invoice Receipt' and v.value_eur > d.order_value_eur and d.matching_rule like '3-way%') as j on i.item_id = j.item_id
    where i.is_paid""")
head |= one("select share_of_value as top100_share_of_value from value_concentration where items_opened = 100")
head |= one("select naive_items as c3_naive_items, correct_items as c3_correct_items from clearing_trap")
head |= one("""select count(*) filter (where i.net_receipts > 0) / count(*) as c5_share_with_own_goods
    from fct_control_exceptions as e join dim_purchase_item as i using (item_id) where control_code = 'C5'""")
head |= one("""select count(distinct item_id) as goods_first_items,
    count(distinct item_id) filter (where activity = 'Record Invoice Receipt' and open_receipts <= 0) as goods_first_early_invoices
    from fct_item_events join dim_purchase_item using (item_id) where is_paid and needs_receipt_before_invoice""")
head |= one("""select count(distinct item_id) as impossible_invoice_dates from fct_item_events join dim_purchase_item using (item_id)
    where is_paid and activity = 'Vendor creates invoice' and event_date < order_date - interval 365 day""")
head |= one("select count(distinct item_id) as payments_without_person from fct_item_events where is_payment and actor_type = 'not recorded'")
head |= one("""select max(published_count) filter (where metric = 'purchase documents') as documents, max(our_count) filter (where metric = 'items') as items,
    max(our_count) filter (where metric = 'events') as events, max(published_count) filter (where source like 'CKM%') as ckm_same_person,
    max(our_count) filter (where source like 'CKM%') as our_same_person from check_published_counts""")
head |= one("select count(expected_control) as planted_errors, count(*) - count(expected_control) as planted_clean from planted_cases")
(RES / "headline.json").write_text(json.dumps(head, indent=2) + "\n")

for t, order in {"control_summary": "control_code", "exceptions_by_item_type": "paid_items desc", "exception_details": "control_code, items desc",
                 "value_concentration": "items_opened", "clearing_trap": "1", "value_jump_check": "1", "check_published_counts": "metric"}.items():
    con.execute(f"copy (from {t} order by {order}) to '{RES / t}.csv'")

# --- chart: items failing each control ------------------------------------------------------------------------------
rows = con.execute("""select control_name, items_failed, share_failed, in_headline from control_summary
                      order by in_headline desc, items_failed desc""").fetchall()
W, LEFT, TOP, ROW, BAR, PLOT = 860, 270, 84, 40, 20, 400
FILL, LEAD, INK, MUTED, GRID = "#257de0", "#b8b8b8", "#191919", "#666666", "#e6e6e6"
XMAX = 7000
H = TOP + ROW * len(rows) + 48
s = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}" width="{W}" height="{H}" role="img" '
     f'aria-label="Paid items failing each control" font-family="Helvetica, Arial, sans-serif"><rect width="{W}" height="{H}" fill="#ffffff"/>',
     f'<text x="20" y="32" font-size="18" font-weight="600" fill="{INK}">The most common failure is one person doing two conflicting steps</text>',
     f'<text x="20" y="54" font-size="13" fill="{MUTED}">Paid order items failing each control, and their share of the items tested. An item can fail more than one.</text>']
for v in range(0, XMAX + 1, 1000):
    x = LEFT + PLOT * v / XMAX
    s.append(f'<line x1="{x:.1f}" x2="{x:.1f}" y1="{TOP - 8}" y2="{H - 44}" stroke="{GRID}"/>'
             f'<text x="{x:.1f}" y="{H - 28}" font-size="11" fill="{MUTED}" text-anchor="middle">{v:,}</text>')
for i, (name, n, share, counted) in enumerate(rows):
    y, w = TOP + ROW * i, PLOT * n / XMAX
    s.append(f'<text x="{LEFT - 10}" y="{y + 15}" font-size="12.5" fill="{INK}" text-anchor="end">{name}</text>'
             f'<path d="M{LEFT},{y} h{max(w - 4, 0):.1f} q4,0 4,4 v{BAR - 8} q0,4 -4,4 h-{max(w - 4, 0):.1f} z" fill="{FILL if counted else LEAD}"/>'
             f'<text x="{LEFT + w + 8:.1f}" y="{y + 15}" font-size="12" fill="{INK}">{n:,} ({share:.1%}){"" if counted else ", a lead, not counted"}</text>')
s.append(f'<text x="20" y="{H - 8}" font-size="11" fill="{MUTED}">Source: BPI Challenge 2019 event log, own calculation.</text></svg>')
(ROOT / "docs" / "failures_by_control.svg").write_text("\n".join(s) + "\n")

# --- README ---------------------------------------------------------------------------------------------------------
template = (ROOT / "docs" / "README.template.md").read_text()
(ROOT / "README.md").write_text(re.sub(r"\{\{(\w+)\|([^}]+)\}\}", lambda m: format(head[m.group(1)], m.group(2)), template))
print(json.dumps(head, indent=1))

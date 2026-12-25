"""Add the hand-made cases from seeds/planted_cases.csv to the raw tables, so that the tests can check who gets caught."""
import csv
import os
import pathlib

import duckdb

ROOT = pathlib.Path(__file__).resolve().parents[1]
STEP = {"PO": "Create Purchase Order Item", "GR": "Record Goods Receipt", "CGR": "Cancel Goods Receipt", "VI": "Vendor creates invoice",
        "IR": "Record Invoice Receipt", "CIR": "Cancel Invoice Receipt", "CL": "Clear Invoice", "RPB": "Remove Payment Block",
        "CP": "Change Price", "CQ": "Change Quantity", "REL": "Release Purchase Order"}
CATEGORY = {"before GR": "3-way match, invoice before GR", "after GR": "3-way match, invoice after GR", "2-way": "2-way match"}
con = duckdb.connect(str(ROOT / os.environ["P2P_DB"]))
for case in csv.DictReader(open(ROOT / "seeds" / "planted_cases.csv")):
    category = CATEGORY[case["item_category"]]
    item = {"item_id": case["item_id"], "purchase_document": case["item_id"][:3], "item_type": case["item_type"], "vendor": case["vendor"],
            "company": "planted", "document_type": "planted", "item_category": category,
            "needs_goods_receipt": str(category.startswith("3-way")).lower(), "needs_receipt_before_invoice": str("after GR" in category).lower()}
    con.execute(f"insert into raw.items ({', '.join(item)}) values ({', '.join('?' * len(item))})", list(item.values()))
    # steps are written as "code month-day person =value"; the order value is carried forward when no value is given
    value = "500"
    for n, step in enumerate(sorted(case["steps"].split(" | "), key=lambda s: s.split()[1]), 1):
        code, day, *rest = step.split()
        person = next((f"user_planted_{r}" for r in rest if not r.startswith("=")), "NONE")
        value = next((r[1:] for r in rest if r.startswith("=")), value)
        con.execute("insert into raw.events (item_id, event_number, activity, user_id, event_time, net_worth_eur) values (?, ?, ?, ?, ?, ?)",
                    [case["item_id"], str(n), STEP[code], person, f"2018-{day}T{10 if code != 'VI' else 21}:00:00.000Z", value])

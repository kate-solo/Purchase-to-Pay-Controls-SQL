"""Stream the BPI Challenge 2019 event log (728 MB XES) and keep only two small Parquet files.

The XML is parsed while it downloads and is never written to disk. No calculation happens here.
"""
import hashlib
import pathlib
import sys
import urllib.request
import xml.etree.ElementTree as ET

import duckdb

URL = "https://data.4tu.nl/file/35ed7122-966a-484e-a0e1-749b64e3366d/864493d1-3a58-47f6-ad6f-27f95f995828"
MD5 = "4eb909242351193a61e1c15b9c3cc814"  # published by 4TU.ResearchData
RAW = pathlib.Path(__file__).resolve().parents[1] / "data" / "raw"
BATCH = 20_000

ITEM_COLUMNS = {
    "concept:name": "item_id", "Purchasing Document": "purchase_document", "Item": "item_number", "Item Type": "item_type",
    "GR-Based Inv. Verif.": "needs_receipt_before_invoice", "Goods Receipt": "needs_goods_receipt", "Source": "source_system",
    "Purch. Doc. Category name": "document_category", "Company": "company", "Spend classification text": "spend_class",
    "Spend area text": "spend_area", "Sub spend area text": "sub_spend_area", "Vendor": "vendor", "Name": "vendor_name",
    "Document Type": "document_type", "Item Category": "item_category"}
EVENT_COLUMNS = {"concept:name": "activity", "User": "user_id", "time:timestamp": "event_time",
                 "Cumulative net worth (EUR)": "net_worth_eur"}


class Hashing:
    """File-like wrapper that checks the published checksum while the parser reads."""
    def __init__(self, stream):
        self.stream, self.md5, self.size = stream, hashlib.md5(), 0

    def read(self, n=-1):
        block = self.stream.read(n)
        self.md5.update(block)
        self.size += len(block)
        return block


class Table:
    """Collect rows in an in-memory DuckDB table, then write one Parquet file."""
    def __init__(self, con, name, columns):
        self.con, self.name, self.rows = con, name, []
        con.execute(f"create table {name} ({', '.join(f'{c} varchar' for c in columns)})")
        self.insert = f"insert into {name} select {', '.join('unnest(?::varchar[])' for _ in columns)}"

    def add(self, row):
        self.rows.append(row)
        if len(self.rows) >= BATCH:
            self.flush()

    def flush(self):
        if self.rows:
            self.con.execute(self.insert, [list(c) for c in zip(*self.rows)])
            self.rows = []

    def save(self):
        self.flush()
        self.con.execute(f"copy {self.name} to '{RAW / self.name}.parquet' (format parquet, compression zstd)")


def main():
    RAW.mkdir(parents=True, exist_ok=True)
    con = duckdb.connect()
    con.execute("set memory_limit='1000MB'")
    con.execute("set temp_directory=''")  # never spill to disk
    items = Table(con, "items", list(ITEM_COLUMNS.values()))
    events = Table(con, "events", ["item_id", "event_number", *EVENT_COLUMNS.values()])
    n_items = n_events = 0
    with urllib.request.urlopen(URL, timeout=300) as response:
        source = Hashing(response)
        parser = ET.iterparse(source, events=("start", "end"))
        _, root = next(parser)
        for kind, el in parser:
            if kind != "end" or el.tag.rpartition("}")[2] != "trace":
                continue
            attrs = {a.get("key"): a.get("value") for a in el if a.get("key")}
            items.add([attrs.get(k) for k in ITEM_COLUMNS])
            number = 0
            for e in el:
                if e.tag.rpartition("}")[2] == "event":
                    number += 1
                    v = {a.get("key"): a.get("value") for a in e}
                    events.add([attrs["concept:name"], str(number), *[v.get(k) for k in EVENT_COLUMNS]])
            n_items, n_events = n_items + 1, n_events + number
            root.clear()
            if n_items % 50_000 == 0:
                print(f"{n_items:,} items, {n_events:,} events, {source.size / 1e6:.0f} MB read", flush=True)
        while source.read(1 << 20):
            pass
    if source.md5.hexdigest() != MD5:
        sys.exit("checksum differs from the published file: download is incomplete or changed")
    items.save()
    events.save()
    print(f"done: {n_items:,} items, {n_events:,} events, checksum ok")


if __name__ == "__main__":
    main()

"""Write a small, committed sample (about 1,000 purchase orders) so that CI can run every model without the full download."""
import pathlib

import duckdb

ROOT = pathlib.Path(__file__).resolve().parents[1]
OUT = ROOT / "data" / "sample"
OUT.mkdir(parents=True, exist_ok=True)
con = duckdb.connect()
con.execute(f"""create temp table pick as
    select distinct purchase_document from '{ROOT}/data/raw/items.parquet' where hash(purchase_document) % 76 = 0""")
con.execute(f"""create temp table items as select * from '{ROOT}/data/raw/items.parquet'
    where purchase_document in (from pick) order by item_id""")
con.execute(f"copy items to '{OUT}/items.parquet' (compression zstd)")
con.execute(f"""copy (select * from '{ROOT}/data/raw/events.parquet' where item_id in (select item_id from items)
    order by item_id, event_number::int) to '{OUT}/events.parquet' (compression zstd)""")
print(con.execute("select count(distinct purchase_document), count(*) from items").fetchone())

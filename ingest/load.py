"""Load the event log into DuckDB as raw tables. P2P_SAMPLE=1 uses the small committed sample (for CI)."""
import os
import pathlib

import duckdb

ROOT = pathlib.Path(__file__).resolve().parents[1]
SRC = ROOT / "data" / ("sample" if os.environ.get("P2P_SAMPLE") else "raw")
con = duckdb.connect(str(ROOT / os.environ.get("P2P_DB", "data/p2p.duckdb")))
con.execute("set memory_limit='1200MB'")
con.execute("create schema if not exists raw")
for t in ("items", "events"):
    con.execute(f"create or replace table raw.{t} as select * from '{SRC}/{t}.parquet'")
    print(t, con.execute(f"select count(*) from raw.{t}").fetchone()[0])

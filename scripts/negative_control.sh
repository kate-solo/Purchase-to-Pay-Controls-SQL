#!/bin/bash
# Plant 20 errors and 8 clean look-alikes: all must be judged correctly. Then damage the data: the tests must FAIL.
set -uo pipefail
cd "$(dirname "$0")/.."
export P2P_DB=data/negative_control.duckdb
bad=0
run_case() { # name, SQL that damages the raw data, dbt vars, test, expected result
    rm -f "$P2P_DB"*; python ingest/load.py >/dev/null
    [[ "$3" == *planted* ]] && python ingest/plant_cases.py
    python -c "import duckdb,sys; duckdb.connect('$P2P_DB').execute(sys.argv[1])" "$2"
    rm -f target/run_results.json
    dbt build --profiles-dir . --vars "$3" >/dev/null 2>&1
    got=$(python -c "
import json
r=[x['status'] for x in json.load(open('target/run_results.json'))['results'] if '.$4' in x['unique_id']]
print(r[0] if r else 'not run')")
    if [ "$got" = "$5" ]; then echo "ok   $1: $4 = $got"; else echo "BAD  $1: $4 = $got, expected $5"; bad=1; fi
}
run_case "20 planted errors, 8 clean look-alikes" "select 1" "{planted: true}" planted_cases_are_caught pass
run_case "cancelled deliveries relabelled as deliveries" "update raw.events set activity = 'Record Goods Receipt' where activity = 'Cancel Goods Receipt'" "{planted: true}" planted_cases_are_caught fail
run_case "cancelled invoices lost" "delete from raw.events where activity = 'Cancel Invoice Receipt'" "{planted: true}" planted_cases_are_caught fail
run_case "2% of events duplicated" "insert into raw.events select * from raw.events where hash(item_id) % 50 = 0" "{sample: true}" events_are_unique fail
[ -n "${P2P_SAMPLE:-}" ] || run_case "one item lost" "delete from raw.events where item_id = (select min(item_id) from raw.events)" "{sample: false}" totals_match_published fail
rm -f "$P2P_DB"*
exit $bad

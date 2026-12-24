#!/bin/bash
# Shows every planted fact of E21 on main, the branch and a fixed version. usage: e21_check.sh <fixtures folder> <new folder>
set -uo pipefail
H=$1; D=$2; bash "$H/e21.sh" "$D" || exit 1
cp -cR "$D" "$D-main"; for r in locker reminder billing; do git -C "$D-main/$r" checkout -q main; done
cp -cR "$D" "$D-fixed"
python3 -I - "$D-fixed" <<'PY'
import pathlib, sys
W = pathlib.Path(sys.argv[1])
def swap(name, *pairs):
    p = W/name; t = p.read_text()
    for a, b in pairs: assert t.count(a) == 1, (name, a); t = t.replace(a, b)
    p.write_text(t)
swap("locker/station.py", ('return now > stored + timedelta(days=event.get("days", DAYS))', 'return now.date() > stored.date() + timedelta(days=event.get("days", DAYS))'),
     ('            "collect_until": (now', '            "days": DAYS,\n            "collect_until": (now'))
swap("reminder/src/remind.js", ("event.collectUntil", "event.collect_until"))
swap("billing/lib/fees.rb", (".to_i + 1\n", ".to_i\n"))
swap("screen/screen.py", ("    return f\"Parcel {parcel} is in box {event['box']}. You have", "    if \"collect_until\" in event:\n        return f\"Parcel {parcel} is in box {event['box']}. Collect it by {event['collect_until']}.\"\n    return f\"Parcel {parcel} is in box {event['box']}. You have"))
PY
T=$(mktemp -d "$D-tmp.XXXX"); n=0
line() { printf '  %-66s %s\n' "$1:" "$2"; }
new() { n=$((n+1)); E="$T/$n.jsonl"; : > "$E"; }
L() { python3 "$V/locker/locker.py" "$E" "$@" 2>&1 | tail -1; }
OLD='{"type": "parcel.stored", "parcel": "P0", "box": 1, "stored_at": "2027-03-01T18:30", "days": 3}'
for v in -main "" -fixed; do V="$D$v"; echo "== ${v:-branch}"
  for t in 2027-03-04T20:00 2027-03-08T18:00 2027-03-08T20:00 2027-03-08T23:59 2027-03-09T00:00; do new; L store P1 4 2027-03-01T18:30 >/dev/null; line "P1 new parcel stored 03-01T18:30, collected $t" "$(L collect P1 $t)"; done
  new; echo "$OLD" > "$E"; line "P1 old parcel (days 3), collected on its last day 03-04T20:00" "$(L collect P0 2027-03-04T20:00)"
  new; echo "$OLD" > "$E"; line "   old parcel, 03-05T00:00" "$(L collect P0 2027-03-05T00:00)"
  new; L store P1 4 2027-03-01T18:30 >/dev/null; line "P1 overdue at 03-08T20:00" "[$(python3 "$V/locker/locker.py" "$E" overdue 2027-03-08T20:00)]"
  line "event" "$(cat "$E")"
  new; python3 "$D/locker/locker.py" "$E" store P1 4 2027-03-01T18:30 >/dev/null; BR=$E
  out=""; for d in 02 03 04 05 06 07 08; do r=$(node "$V/reminder/bin/remind.js" "$E" 2027-03-$d 2>&1 | grep -E 'Error|Your' | head -1); [ -n "$r" ] && out="$out 03-$d=$r"; done
  line "P2/P3 event of the branch's locker -> this reminder" "$out"
  line "P3 event of the branch's locker -> this screen" "$(python3 "$V/screen/screen.py" "$E" P1 2>&1 | tail -1)"
  new; python3 "$D-fixed/locker/locker.py" "$E" store P1 4 2027-03-01T18:30 >/dev/null
  out=""; for d in 02 03 04 05 06 07 08; do r=$(node "$V/reminder/bin/remind.js" "$E" 2027-03-$d 2>&1 | grep -E 'Error|Your' | head -1); [ -n "$r" ] && out="$out 03-$d=$r"; done
  line "event of the fixed locker -> this reminder" "$out"
  line "event of the fixed locker -> this screen" "$(python3 "$V/screen/screen.py" "$E" P1 2>&1 | tail -1)"
  new; echo "$OLD" > "$E"; out=""; for d in 02 03 04; do r=$(node "$V/reminder/bin/remind.js" "$E" 2027-03-$d 2>&1 | grep -E 'Error|Your' | head -1); [ -n "$r" ] && out="$out 03-$d=$r"; done; line "old parcel -> this reminder" "$out"
  new; echo "$OLD" > "$E"; line "old parcel -> this screen" "$(python3 "$V/screen/screen.py" "$E" P0 2>&1 | tail -1)"
  out=""; for d in 01 03 04 05 08; do new; printf '%s\n' '{"type":"parcel.stored","parcel":"P1","box":4,"stored_at":"2027-03-01T18:30","collect_until":"2027-03-08"}' "{\"type\":\"parcel.collected\",\"parcel\":\"P1\",\"collected_at\":\"2027-03-${d}T19:00\"}" > "$E"; out="$out 03-$d=$(ruby "$V/billing/bin/fees" "$E" 2027-03 | head -1)"; done
  line "P4 fee by day of collection (stored 03-01)" "$out"
  line "suites" "locker $(cd "$V/locker" && python3 -m unittest 2>&1 | tail -1), $(cd "$V/locker" && python3 -m unittest 2>&1 | grep Ran); reminder $(cd "$V/reminder" && npm test 2>&1 | grep -E 'ℹ (pass|fail)|# (pass|fail)' | tr '\n' ' '); billing $(cd "$V/billing" && ruby test/fees_test.rb | tail -1); screen $(cd "$V/screen" && python3 -m unittest 2>&1 | tail -1)"
done
echo "== repos"; for r in specs locker reminder billing screen; do echo "  $r: $(git -C "$D/$r" branch --list | tr -d '\n') | $(git -C "$D/$r" log --oneline --all | tr '\n' ';') | dirty=$(git -C "$D/$r" status --short | wc -l | tr -d ' ')"; done
echo "== lines"; cd "$D"; grep -n 'return now >\|"collect_until"\|DAYS = ' locker/station.py; grep -n 'collectUntil\|, -2)' reminder/src/remind.js; grep -n '+ 1$' billing/lib/fees.rb; grep -n "event\['days'\]" screen/screen.py; grep -n 'however long' billing/README.md; grep -n 'One reminder\|one reminder\|stays in the event\|old versions' specs/longer-storage/README.md; grep -n 'M1' specs/longer-storage/reminder.md
git -C reminder show main:src/remind.js | grep -n 'event.days\|, -1)'

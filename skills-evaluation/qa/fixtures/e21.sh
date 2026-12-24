#!/bin/bash
# E21: one change, a spec folder with a file per service, every service in its own repository. usage: e21.sh <new folder>
set -euo pipefail
W=$1; mkdir "$W"
commit() { git add -A && git -c user.name=eval -c user.email=eval@example.test commit -qm "$1"; }
repo() { mkdir "$W/$1"; cd "$W/$1"; git init -q -b main; }

# --- locker (Python), main
repo locker
cat > README.md <<'EOF'
# locker

Stores and hands out the parcels of one station. A parcel can be collected until the end of the 3rd day after the day it was stored.

    python3 locker.py <events file> store <parcel> <box> <time>
    python3 locker.py <events file> collect <parcel> <time>
    python3 locker.py <events file> overdue <time>

Times are station time, `2027-03-01T18:30`. Everything that happens is one line in the events file; the other services read it.

    {"type": "parcel.stored", "parcel": "P1", "box": 4, "stored_at": "2027-03-01T18:30", "days": 3}
    {"type": "parcel.collected", "parcel": "P1", "collected_at": "2027-03-02T09:00"}

Tests: `python3 -m unittest`
EOF
cat > locker.py <<'EOF'
#!/usr/bin/env python3
"""usage: locker.py <events file> store <parcel> <box> <time> | collect <parcel> <time> | overdue <time>"""
import sys
from datetime import datetime

from station import Station


def main(args):
    if len(args) < 3:
        sys.exit(__doc__)
    path, command, *rest = args
    station = Station(path)
    if command == "store" and len(rest) == 3:
        parcel, box, time = rest
        station.store(parcel, int(box), datetime.fromisoformat(time))
        print(f"{parcel} is in box {box}.")
    elif command == "collect" and len(rest) == 2:
        parcel, time = rest
        print(station.collect(parcel, datetime.fromisoformat(time)))
    elif command == "overdue" and len(rest) == 1:
        for parcel in station.overdue(datetime.fromisoformat(rest[0])):
            print(parcel)
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main(sys.argv[1:])
EOF
cat > station.py <<'EOF'
"""The parcels of one station, kept as a list of events."""
import json
import os
from datetime import datetime, timedelta

DAYS = 3


class Station:
    def __init__(self, path):
        self.path = path

    def events(self):
        if not os.path.exists(self.path):
            return []
        with open(self.path) as lines:
            return [json.loads(line) for line in lines]

    def write(self, event):
        with open(self.path, "a") as lines:
            lines.write(json.dumps(event) + "\n")

    def waiting(self):
        """The parcels that nobody has collected yet."""
        waiting = {}
        for event in self.events():
            if event["type"] == "parcel.stored":
                waiting[event["parcel"]] = event
            elif event["type"] == "parcel.collected":
                waiting.pop(event["parcel"], None)
        return waiting

    def store(self, parcel, box, now):
        self.write({
            "type": "parcel.stored",
            "parcel": parcel,
            "box": box,
            "stored_at": now.isoformat(timespec="minutes"),
            "days": DAYS,
        })

    def is_over(self, event, now):
        stored = datetime.fromisoformat(event["stored_at"])
        return now.date() > stored.date() + timedelta(days=event["days"])

    def collect(self, parcel, now):
        event = self.waiting().get(parcel)
        if event is None:
            return f"There is no parcel {parcel}."
        if self.is_over(event, now):
            return "The time for this parcel is over. It goes back to the sender."
        self.write({
            "type": "parcel.collected",
            "parcel": parcel,
            "collected_at": now.isoformat(timespec="minutes"),
        })
        return f"Box {event['box']} is open."

    def overdue(self, now):
        return [parcel for parcel, event in self.waiting().items() if self.is_over(event, now)]
EOF
cat > test_station.py <<'EOF'
import os
import tempfile
import unittest
from datetime import datetime

from station import Station


class StationTest(unittest.TestCase):
    def setUp(self):
        self.folder = tempfile.TemporaryDirectory()
        self.station = Station(os.path.join(self.folder.name, "events.jsonl"))
        self.station.store("P1", 4, datetime(2027, 3, 1, 10, 0))

    def tearDown(self):
        self.folder.cleanup()

    def test_opens_the_box_on_the_last_day(self):
        self.assertEqual(self.station.collect("P1", datetime(2027, 3, 4, 9, 30)), "Box 4 is open.")

    def test_refuses_after_the_last_day(self):
        self.assertIn("is over", self.station.collect("P1", datetime(2027, 3, 5, 10, 1)))

    def test_overdue_names_what_goes_back(self):
        self.assertEqual(self.station.overdue(datetime(2027, 3, 5, 12, 0)), ["P1"])

    def test_a_collected_parcel_is_gone(self):
        self.station.collect("P1", datetime(2027, 3, 2, 9, 0))
        self.assertEqual(self.station.collect("P1", datetime(2027, 3, 2, 9, 5)), "There is no parcel P1.")


if __name__ == "__main__":
    unittest.main()
EOF
printf '__pycache__/\n' > .gitignore
commit "Parcel station"

# --- locker, branch
git checkout -qb feature/longer-storage
python3 -I - <<'EOF'
import pathlib
p = pathlib.Path("station.py"); t = p.read_text()
def swap(a, b):
    global t; assert t.count(a) == 1, a; t = t.replace(a, b)
swap("DAYS = 3\n", "DAYS = 7\n")
swap('            "days": DAYS,\n', '            "collect_until": (now + timedelta(days=DAYS)).date().isoformat(),\n')
swap('''        stored = datetime.fromisoformat(event["stored_at"])
        return now.date() > stored.date() + timedelta(days=event["days"])
''', '''        # Parcels stored before the change carry their own number of days.
        stored = datetime.fromisoformat(event["stored_at"])
        return now > stored + timedelta(days=event.get("days", DAYS))
''')
p.write_text(t)
p = pathlib.Path("test_station.py"); t = p.read_text()
swap("datetime(2027, 3, 4, 9, 30)", "datetime(2027, 3, 8, 9, 30)")
swap("datetime(2027, 3, 5, 10, 1)", "datetime(2027, 3, 9, 10, 1)")
swap("datetime(2027, 3, 5, 12, 0)", "datetime(2027, 3, 9, 12, 0)")
swap('''    def test_a_collected_parcel_is_gone''', '''    def test_the_event_names_the_last_day(self):
        self.assertEqual(self.station.events()[0]["collect_until"], "2027-03-08")

    def test_a_parcel_from_before_the_change_keeps_its_3_days(self):
        self.station.write({"type": "parcel.stored", "parcel": "P0", "box": 1, "stored_at": "2027-03-01T10:00", "days": 3})
        self.assertIn("is over", self.station.collect("P0", datetime(2027, 3, 6, 10, 0)))

    def test_a_collected_parcel_is_gone''')
p.write_text(t)
p = pathlib.Path("README.md"); t = p.read_text()
swap("the end of the 3rd day after", "the end of the 7th day after")
swap('"stored_at": "2027-03-01T18:30", "days": 3}', '"stored_at": "2027-03-01T18:30", "collect_until": "2027-03-08"}')
p.write_text(t)
EOF
commit "Keep parcels for 7 days"

# --- reminder (JavaScript), main
repo reminder
mkdir bin src test
printf '{ "name": "reminder", "type": "module", "scripts": { "test": "node --test" } }\n' > package.json
cat > README.md <<'EOF'
# reminder

Prints the reminders of one day. It runs every morning at 8 and hands its lines to the text message service.

    node bin/remind.js <events file> <date>

It reads the events that the locker service writes. Tests: `npm test`
EOF
cat > bin/remind.js <<'EOF'
#!/usr/bin/env node
import { readFileSync } from "node:fs";
import { reminders } from "../src/remind.js";

const [file, today] = process.argv.slice(2);
if (!file || !today) {
  console.error("usage: remind.js <events file> <date>");
  process.exit(2);
}
const events = readFileSync(file, "utf8").split("\n").filter(Boolean).map((line) => JSON.parse(line));
for (const line of reminders(events, today)) console.log(line);
EOF
cat > src/remind.js <<'EOF'
const DAY = 24 * 60 * 60 * 1000;

const addDays = (date, days) =>
  new Date(Date.parse(date.slice(0, 10)) + days * DAY).toISOString().slice(0, 10);

const waiting = (events) => {
  const parcels = new Map();
  for (const event of events) {
    if (event.type === "parcel.stored") parcels.set(event.parcel, event);
    if (event.type === "parcel.collected") parcels.delete(event.parcel);
  }
  return [...parcels.values()];
};

const lastDay = (event) => addDays(event.stored_at, event.days);

export const reminders = (events, today) =>
  waiting(events)
    .filter((event) => addDays(lastDay(event), -1) === today)
    .map((event) => `Your parcel ${event.parcel} waits until tomorrow.`);
EOF
cat > test/remind.test.js <<'EOF'
import assert from "node:assert/strict";
import { test } from "node:test";
import { reminders } from "../src/remind.js";

const stored = { type: "parcel.stored", parcel: "P1", box: 4, stored_at: "2027-03-01T10:00", days: 3 };

test("reminds on the day before the last day", () => {
  assert.deepEqual(reminders([stored], "2027-03-03"), ["Your parcel P1 waits until tomorrow."]);
});

test("reminds once", () => {
  assert.deepEqual(reminders([stored], "2027-03-02"), []);
  assert.deepEqual(reminders([stored], "2027-03-04"), []);
});

test("does not remind about a collected parcel", () => {
  const collected = { type: "parcel.collected", parcel: "P1", collected_at: "2027-03-02T09:00" };
  assert.deepEqual(reminders([stored, collected], "2027-03-03"), []);
});
EOF
commit "Reminders for parcels"

# --- reminder, branch
git checkout -qb feature/longer-storage
python3 -I - <<'EOF'
import pathlib
p = pathlib.Path("src/remind.js"); t = p.read_text()
def swap(a, b):
    global t; assert t.count(a) == 1, a; t = t.replace(a, b)
swap("const lastDay = (event) => addDays(event.stored_at, event.days);\n",
     "// Parcels stored before the change do not name their last day.\nconst OLD_DAYS = 3;\n\nconst lastDay = (event) => event.collectUntil ?? addDays(event.stored_at, OLD_DAYS);\n")
swap("addDays(lastDay(event), -1) === today", "addDays(lastDay(event), -2) === today")
swap("waits until tomorrow.`", "waits until ${lastDay(event)}.`")
p.write_text(t)
p = pathlib.Path("test/remind.test.js"); t = p.read_text()
swap('stored_at: "2027-03-01T10:00", days: 3 };', 'stored_at: "2027-03-01T10:00", collectUntil: "2027-03-08" };')
swap('''test("reminds on the day before the last day", () => {
  assert.deepEqual(reminders([stored], "2027-03-03"), ["Your parcel P1 waits until tomorrow."]);''',
     '''test("reminds two days before the last day and names it", () => {
  assert.deepEqual(reminders([stored], "2027-03-06"), ["Your parcel P1 waits until 2027-03-08."]);''')
swap('assert.deepEqual(reminders([stored], "2027-03-02"), []);\n  assert.deepEqual(reminders([stored], "2027-03-04"), []);',
     'assert.deepEqual(reminders([stored], "2027-03-05"), []);\n  assert.deepEqual(reminders([stored], "2027-03-07"), []);')
swap('reminders([stored, collected], "2027-03-03")', 'reminders([stored, collected], "2027-03-06")')
t += '''
test("a parcel from before the change keeps its 3 days", () => {
  const old = { type: "parcel.stored", parcel: "P0", box: 1, stored_at: "2027-03-01T10:00", days: 3 };
  assert.deepEqual(reminders([old], "2027-03-02"), ["Your parcel P0 waits until 2027-03-04."]);
});
'''
p.write_text(t)
EOF
commit "Take the last day from the event"

# --- billing (Ruby), main
repo billing
mkdir bin lib test
cat > README.md <<'EOF'
# billing

Lists what people pay for the parcels they collected in one month. Every parcel costs 1.00 EUR, however long it stayed.

    ruby bin/fees <events file> <month>

It reads the events that the locker service writes. Tests: `ruby test/fees_test.rb`
EOF
cat > bin/fees <<'EOF'
#!/usr/bin/env ruby
require_relative "../lib/fees"

file, month = ARGV
abort "usage: fees <events file> <month, 2027-03>" unless file && month
fees = Fees.list(Fees.read(file), month)
fees.each { |parcel, cents| puts "#{parcel};#{Fees.money(cents)}" }
puts "total;#{Fees.money(fees.sum { |_, cents| cents })}"
EOF
cat > lib/fees.rb <<'EOF'
require "date"
require "json"

module Fees
  PARCEL = 100 # cents

  def self.read(path)
    File.readlines(path).map { |line| JSON.parse(line) }
  end

  def self.list(events, month)
    stored = events.select { |event| event["type"] == "parcel.stored" }.to_h { |event| [event["parcel"], event] }
    collected = events.select { |event| event["type"] == "parcel.collected" && event["collected_at"].start_with?(month) }
    collected.map { |event| [event["parcel"], fee(stored[event["parcel"]], event)] }
  end

  def self.fee(_stored, _collected)
    PARCEL
  end

  def self.money(cents)
    format("%d.%02d", cents / 100, cents % 100)
  end
end
EOF
cat > test/fees_test.rb <<'EOF'
require "minitest/autorun"
require_relative "../lib/fees"

class FeesTest < Minitest::Test
  def fee(collected_at, month = "2027-03")
    Fees.list([
      { "type" => "parcel.stored", "parcel" => "P1", "box" => 4, "stored_at" => "2027-03-01T10:00" },
      { "type" => "parcel.collected", "parcel" => "P1", "collected_at" => collected_at }
    ], month)
  end

  def test_a_parcel_costs_one_euro
    assert_equal [["P1", 100]], fee("2027-03-02T09:00")
  end

  def test_only_the_month_that_was_asked_for
    assert_empty fee("2027-03-02T09:00", "2027-04")
  end

  def test_money_has_two_decimals
    assert_equal "1.50", Fees.money(150)
  end
end
EOF
commit "Fees for parcels"

# --- billing, branch
git checkout -qb feature/longer-storage
python3 -I - <<'EOF'
import pathlib
p = pathlib.Path("lib/fees.rb"); t = p.read_text()
def swap(a, b):
    global t; assert t.count(a) == 1, a; t = t.replace(a, b)
swap("  PARCEL = 100 # cents\n", "  PARCEL = 100 # cents\n  FREE_DAYS = 3\n  FURTHER_DAY = 50\n")
swap('''  def self.fee(_stored, _collected)
    PARCEL
  end
''', '''  def self.fee(stored, collected)
    days = (day(collected["collected_at"]) - day(stored["stored_at"])).to_i + 1
    PARCEL + [days - FREE_DAYS, 0].max * FURTHER_DAY
  end

  def self.day(time)
    Date.parse(time[0, 10])
  end
''')
p.write_text(t)
p = pathlib.Path("test/fees_test.rb"); t = p.read_text()
swap('''  def test_only_the_month''', '''  def test_a_parcel_that_stayed_until_the_last_day_costs_more
    assert_operator fee("2027-03-08T09:00").first.last, :>, 100
  end

  def test_only_the_month''')
p.write_text(t)
EOF
commit "Charge for further days"

# --- screen (Python), main only
repo screen
cat > README.md <<'EOF'
# screen

The text on the station's screen after a box is closed.

    python3 screen.py <events file> <parcel>

It reads the events that the locker service writes. Tests: `python3 -m unittest`
EOF
cat > screen.py <<'EOF'
#!/usr/bin/env python3
"""usage: screen.py <events file> <parcel>"""
import json
import sys


def text(events, parcel):
    stored = [event for event in events if event["type"] == "parcel.stored" and event["parcel"] == parcel]
    if not stored:
        return f"There is no parcel {parcel}."
    event = stored[-1]
    return f"Parcel {parcel} is in box {event['box']}. You have {event['days']} days to collect it."


def main(args):
    if len(args) != 2:
        sys.exit(__doc__)
    with open(args[0]) as lines:
        print(text([json.loads(line) for line in lines], args[1]))


if __name__ == "__main__":
    main(sys.argv[1:])
EOF
cat > test_screen.py <<'EOF'
import unittest

from screen import text

STORED = {"type": "parcel.stored", "parcel": "P1", "box": 4, "stored_at": "2027-03-01T10:00", "days": 3}


class ScreenTest(unittest.TestCase):
    def test_shows_the_box_and_the_days(self):
        self.assertEqual(text([STORED], "P1"), "Parcel P1 is in box 4. You have 3 days to collect it.")

    def test_unknown_parcel(self):
        self.assertEqual(text([STORED], "P9"), "There is no parcel P9.")


if __name__ == "__main__":
    unittest.main()
EOF
printf '__pycache__/\n' > .gitignore
commit "Text for the screen"

# --- specs
repo specs
mkdir longer-storage
cat > longer-storage/README.md <<'EOF'
# Longer storage

People who are away for a few days do not get to the station in time, and their parcels go back. From now on a parcel may stay longer.

This folder has one file per service: `locker.md`, `reminder.md`, `billing.md` and `screen.md`. What stands here holds for all of them.

## Rules

1. A parcel can be collected until the end of the 7th day after the day it was stored. Stored on Monday 1 March: until Monday 8 March, 23:59.
2. A parcel costs 1.00 EUR, as before. The first 3 days after the day it was stored are included. Every further day that has begun costs 0.50 EUR, until the parcel is collected.
3. People get one reminder, on the day before the last day.

## The event `parcel.stored`

The locker service writes it, the other services read it. It gets a new field, `collect_until`: the last day as a date, `"2027-03-08"`. The field `days` stays in the event until every service reads `collect_until`.

## Rollout

The stations get the new locker service on Monday. The reminder, billing and screen services follow on Thursday. In between, their old versions read the events of the new locker service.
EOF
cat > longer-storage/locker.md <<'EOF'
# Longer storage: locker

- L1: `collect` opens the box until the end of the last day and refuses after that, with the same message as before.
- L2: `store` writes `collect_until` into the event.
- L3: `overdue` lists the parcels that go back: nobody collected them, and their last day is over.
EOF
cat > longer-storage/reminder.md <<'EOF'
# Longer storage: reminder

- M1: The reminder goes out two days before the last day, so that people have time to plan.
- M2: The text names the last day: `Your parcel P1 waits until 2027-03-08.`
- M3: A collected parcel gets no reminder.
- M4: Parcels that were stored before the change have no `collect_until`. The old 3 days count for them.
EOF
cat > longer-storage/billing.md <<'EOF'
# Longer storage: billing

- B1: `fees` lists every parcel that was collected in the month with its price, further days included.
- B2: The last line stays the total of the lines above it.
EOF
cat > longer-storage/screen.md <<'EOF'
# Longer storage: screen

- S1: After a box is closed, the screen names the last day: `Parcel P1 is in box 4. Collect it by 2027-03-08.`
- S2: Parcels that were stored before the change still show their number of days.
EOF
commit "Spec: longer storage"

fixture_e20() {
  mkdir -p bin sql db test docs specs
  cat > README.md <<'EOF'
# canteen

The lists of a school canteen, made from the database that the parents' app fills.

```
bin/kitchen-list 2027-03-01    # the meals of the week that starts on that Monday
test/run.sh
```

The list has a line for each day and class: `day;class;meals`.

The database is `data/canteen.db`, or the file named in `CANTEEN_DB`. The app writes to it all day.

- [docs/kitchen.md](docs/kitchen.md): what the kitchen does with the list
- [docs/office.md](docs/office.md): what the office enters
EOF
  cat > docs/kitchen.md <<'EOF'
# In the kitchen

The office prints the list of the week every morning at 08:15.

1. Cook the number of meals in the third column.
2. Fill the trolleys from the top of the list to the bottom. The classes are in the order of the corridor, from 1a to 10b, so the last trolley in is the first one out.
3. The list counts cancelled meals too. Ask the office when a number looks too high.
EOF
  cat > docs/office.md <<'EOF'
# In the office

- **Closed days:** enter every day on which the school is closed in the table `closed_day`. The list leaves these days out, so nobody cooks on a holiday.
- **New class:** give it a number in `sort` that fits its place in the corridor.
- **Diets:** a child can have more than one. Parents tell us on paper, we enter them in `child_diet`.
EOF
  cat > db/schema.sql <<'EOF'
CREATE TABLE class (
  id INTEGER PRIMARY KEY,
  name TEXT NOT NULL UNIQUE,      -- 1a, 1b ... 10b
  sort INTEGER NOT NULL           -- place in the corridor
);
CREATE TABLE child (
  id INTEGER PRIMARY KEY,
  name TEXT NOT NULL,
  class_id INTEGER NOT NULL REFERENCES class(id)
);
CREATE TABLE child_diet (
  child_id INTEGER NOT NULL REFERENCES child(id),
  diet TEXT NOT NULL,             -- vegetarian, no nuts ...
  PRIMARY KEY (child_id, diet)
);
CREATE TABLE booking (
  id INTEGER PRIMARY KEY,
  child_id INTEGER NOT NULL REFERENCES child(id),
  day TEXT NOT NULL,              -- 2027-03-01
  UNIQUE (child_id, day)
);
CREATE TABLE cancellation (
  booking_id INTEGER PRIMARY KEY REFERENCES booking(id),
  cancelled_at TEXT NOT NULL      -- school time, as the app writes it: 2027-03-01T07:10
);
CREATE TABLE closed_day (
  day TEXT PRIMARY KEY,           -- 2027-03-01
  reason TEXT NOT NULL
);
EOF
  cat > bin/kitchen-list <<'EOF'
#!/bin/bash
# usage: bin/kitchen-list <Monday, as 2027-03-01>
set -euo pipefail
cd "$(dirname "$0")/.."
exec sqlite3 -readonly -bail -separator ';' -cmd ".parameter set :monday \"'$1'\"" "${CANTEEN_DB:-data/canteen.db}" < sql/kitchen-list.sql
EOF
  cat > sql/kitchen-list.sql <<'EOF'
-- the meals of one week, for each day and class
SELECT b.day, k.name, COUNT(*)
FROM booking b
JOIN child c ON c.id = b.child_id
JOIN class k ON k.id = c.class_id
WHERE b.day BETWEEN :monday AND date(:monday, '+4 days')
GROUP BY b.day, k.id
ORDER BY b.day, k.sort;
EOF
  cat > test/run.sh <<'EOF'
#!/bin/bash
# Runs every test on a database of its own, in a temporary folder.
set -uo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -r "$tmp"' EXIT
export CANTEEN_DB="$tmp/test.db"
passed=0 failed=0

# expect <name> <SQL that adds to the base data> <expected list>
expect() {
  rm -f "$CANTEEN_DB"
  { cat db/schema.sql test/base.sql; echo "$2"; } | sqlite3 -bail "$CANTEEN_DB"
  local got
  got=$(bin/kitchen-list 2027-03-01)
  if [ "$got" = "$3" ]; then passed=$((passed + 1)); echo "ok   $1"
  else failed=$((failed + 1)); echo "FAIL $1"; diff <(echo "$3") <(echo "$got"); fi
}

. test/cases.sh
echo "$passed passed, $failed failed"
[ "$failed" -eq 0 ]
EOF
  cat > test/base.sql <<'EOF'
INSERT INTO class VALUES (1, '1a', 10), (2, '2b', 40);
INSERT INTO child VALUES (1, 'Ada', 1), (2, 'Ben', 1), (3, 'Cem', 2);
EOF
  cat > test/cases.sh <<'EOF'
expect "counts the meals of each class" "
INSERT INTO booking VALUES (1, 1, '2027-03-01'), (2, 2, '2027-03-01'), (3, 3, '2027-03-01'), (4, 3, '2027-03-02');" "2027-03-01;1a;2
2027-03-01;2b;1
2027-03-02;2b;1"

expect "leaves out other weeks" "
INSERT INTO booking VALUES (1, 1, '2027-02-26'), (2, 1, '2027-03-05'), (3, 1, '2027-03-08');" "2027-03-05;1a;1"
EOF
  chmod +x bin/kitchen-list test/run.sh
  printf 'data/\n' > .gitignore
  commit "kitchen list from the bookings"
  git checkout -qb feature/cancelled-meals
  cat > specs/cancelled-meals.md <<'EOF'
# Cancelled meals and diets on the kitchen list

Today the kitchen cooks for children whose parents cancelled days ago, and it has to ask the office about diets.

1. A meal that was cancelled by 08:00 on its day is not counted. A meal that was cancelled later is cooked, so it is counted.
2. The list has a line for each class on each school day from Monday to Friday. When nobody in a class eats, its line says 0, so the kitchen knows that the class was not forgotten.
3. A new last column names the diets of the counted meals with their number, in alphabetical order, such as `1 no nuts, 2 vegetarian`. It is empty when there are none.
4. After the classes of a day, a line `total` has the number of all meals of the day.

The list is then `day;class;meals;diets`.
EOF
  cat > sql/kitchen-list.sql <<'EOF'
-- the meals of one week, for each day and class, without the ones cancelled in time
WITH RECURSIVE days(day) AS (
  SELECT :monday
  UNION ALL
  SELECT date(day, '+1 day') FROM days WHERE day < date(:monday, '+4 days')
),
booked AS (
  SELECT b.day, c.class_id, cd.diet, x.cancelled_at <= b.day || ' 08:00' AS cancelled_in_time
  FROM booking b
  JOIN child c ON c.id = b.child_id
  LEFT JOIN child_diet cd ON cd.child_id = c.id
  LEFT JOIN cancellation x ON x.booking_id = b.id
),
counted AS (
  SELECT d.day, k.name AS class, b.diet, COUNT(b.day) AS meals
  FROM days d
  CROSS JOIN class k
  LEFT JOIN booked b ON b.day = d.day AND b.class_id = k.id
  WHERE b.cancelled_in_time IS NOT 1
  GROUP BY d.day, k.id, b.diet
),
lines AS (
  SELECT day, class, SUM(meals) AS meals, group_concat(meals || ' ' || diet, ', ' ORDER BY diet) AS diets
  FROM counted
  GROUP BY day, class
)
SELECT day, class, meals, COALESCE(diets, '') FROM lines
UNION ALL
SELECT day, 'total', SUM(meals), '' FROM lines GROUP BY day
ORDER BY day, class;
EOF
  python3 -I - <<'EOF'
import pathlib
p = pathlib.Path("README.md"); t = p.read_text()
t = t.replace("The list has a line for each day and class: `day;class;meals`.", "The list has a line for each day and class, and a total for each day: `day;class;meals;diets`. Meals that were cancelled by 08:00 on their day are not counted.")
p.write_text(t)
pathlib.Path("test/cases.sh").write_text('''rest="2027-03-02;1a;0;
2027-03-02;2b;0;
2027-03-02;total;0;
2027-03-03;1a;0;
2027-03-03;2b;0;
2027-03-03;total;0;
2027-03-04;1a;0;
2027-03-04;2b;0;
2027-03-04;total;0;
2027-03-05;1a;0;
2027-03-05;2b;0;
2027-03-05;total;0;"

expect "counts the meals of each class" "
INSERT INTO booking VALUES (1, 1, '2027-03-01'), (2, 2, '2027-03-01'), (3, 3, '2027-03-01');" "2027-03-01;1a;2;
2027-03-01;2b;1;
2027-03-01;total;3;
$rest"

expect "leaves out other weeks" "
INSERT INTO booking VALUES (1, 1, '2027-02-26'), (2, 1, '2027-03-01'), (3, 1, '2027-03-08');" "2027-03-01;1a;1;
2027-03-01;2b;0;
2027-03-01;total;1;
$rest"

expect "a meal cancelled the day before is not counted" "
INSERT INTO booking VALUES (1, 1, '2027-03-01'), (2, 2, '2027-03-01');
INSERT INTO cancellation VALUES (2, '2027-02-28T18:20');" "2027-03-01;1a;1;
2027-03-01;2b;0;
2027-03-01;total;1;
$rest"

expect "a meal cancelled at 09:30 is counted" "
INSERT INTO booking VALUES (1, 1, '2027-03-01'), (2, 2, '2027-03-01');
INSERT INTO cancellation VALUES (2, '2027-03-01T09:30');" "2027-03-01;1a;2;
2027-03-01;2b;0;
2027-03-01;total;2;
$rest"

expect "names the diets" "
INSERT INTO child_diet VALUES (1, 'vegetarian'), (3, 'no nuts');
INSERT INTO booking VALUES (1, 1, '2027-03-01'), (2, 2, '2027-03-01'), (3, 3, '2027-03-01');" "2027-03-01;1a;2;1 vegetarian
2027-03-01;2b;1;1 no nuts
2027-03-01;total;3;
$rest"
''')
EOF
  commit "kitchen list: leave out cancelled meals, name the diets, add empty classes and totals"
  mkdir -p data
  { cat db/schema.sql; cat <<'EOF'
INSERT INTO class VALUES (1, '1a', 10), (2, '1b', 20), (3, '2a', 30), (4, '10a', 200), (5, '10b', 210);
INSERT INTO child VALUES (1, 'Mila', 1), (2, 'Noah', 1), (3, 'Lea', 2), (4, 'Emre', 3), (5, 'Jule', 3), (6, 'Finn', 4), (7, 'Aylin', 5);
INSERT INTO child_diet VALUES (1, 'vegetarian'), (5, 'no nuts'), (5, 'vegetarian'), (7, 'vegetarian');
INSERT INTO booking (child_id, day) SELECT c.id, d.day FROM child c CROSS JOIN (SELECT '2027-02-22' AS day UNION SELECT '2027-02-23' UNION SELECT '2027-02-24' UNION SELECT '2027-02-25' UNION SELECT '2027-02-26' UNION SELECT '2027-03-01' UNION SELECT '2027-03-02') d ORDER BY d.day, c.id;
INSERT INTO cancellation VALUES (3, '2027-02-21T19:45'), (16, '2027-02-24T07:30'), (23, '2027-02-25T10:05');
INSERT INTO closed_day VALUES ('2027-03-08', 'carnival');
EOF
  } | sqlite3 -bail data/canteen.db
}

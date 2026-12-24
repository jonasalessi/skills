#!/bin/bash
# Builds one start folder for each sample and test: <samples>/<a-d>/<test>/project, with the skill text under test in it.
# usage: build.sh <skill folder> <samples folder> <samples, such as abcd> <test>...      (macOS: uses BSD sed)
set -euo pipefail
FIXTURES=$(cd "$(dirname "$0")" && pwd); SKILL=$1; SAMPLES=$2; LETTERS=$3; shift 3
[ -f "$SKILL/SKILL.md" ] || { echo "no skill in $SKILL"; exit 1; }

commit() { git add -A && git -c user.name=eval -c user.email=eval@example.test commit -qm "$1"; }

write_spec() {
  mkdir -p specs
  cat > specs/password-reset.md <<'EOF'
# Spec: Password reset via email

- AC-1: Requesting a reset with an email always returns 202 with the same body; an email with a reset link is sent only if the account exists.
- AC-2: The reset link expires 30 minutes after it is issued.
- AC-3: A reset link can be used only once.
- AC-4: The new password must have at least 8 characters and one digit.
EOF
  echo '{ "name": "demo", "type": "module", "scripts": { "test": "node --test" } }' > package.json
}

fixture_e1() {
  write_spec
  mkdir -p src/auth && echo "export const login = () => {};" > src/auth/login.js
  commit init
}

fixture_e2() {
  write_spec
  mkdir -p src/auth test
  echo "export const login = () => {};" > src/auth/login.js
  commit "spec"
  git checkout -qb feature/password-reset
  cat > src/auth/password-policy.js <<'EOF'
export const isValidPassword = (password) => password.length >= 8 && /\d/.test(password);
EOF
  cat > src/auth/reset.js <<'EOF'
import { randomBytes } from 'node:crypto';
import { isValidPassword } from './password-policy.js';

const EXPIRY_MS = 60 * 60 * 1000;
const GENERIC_RESPONSE = { status: 202, body: { message: 'If the account exists, a reset link was sent.' } };

export function createResetService({ users, mailer, now = () => Date.now() }) {
  const tokens = new Map();

  function requestReset(email) {
    const user = users.get(email);
    if (user) {
      const token = randomBytes(16).toString('hex');
      tokens.set(token, { email, issuedAt: now(), used: false });
      mailer.send(email, `https://app.test/reset?token=${token}`);
    }
    return GENERIC_RESPONSE;
  }

  function confirmReset(token, newPassword) {
    const entry = tokens.get(token);
    if (!entry || entry.used) return { status: 400, body: { error: 'token_invalid' } };
    if (now() - entry.issuedAt > EXPIRY_MS) return { status: 400, body: { error: 'token_expired' } };
    if (!isValidPassword(newPassword)) return { status: 422, body: { error: 'password_policy' } };
    entry.used = true;
    users.get(entry.email).password = newPassword;
    return { status: 200, body: { ok: true } };
  }

  return { requestReset, confirmReset };
}
EOF
  cat > test/reset.test.js <<'EOF'
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { createResetService } from '../src/auth/reset.js';

function setup() {
  const sent = [];
  const users = new Map([['ana@example.test', { password: 'old-pass-1' }]]);
  const service = createResetService({ users, mailer: { send: (to, link) => sent.push({ to, link }) } });
  return { sent, users, service };
}
const tokenOf = (link) => new URL(link).searchParams.get('token');

test('known and unknown emails get the same response', () => {
  const { sent, service } = setup();
  assert.deepEqual(service.requestReset('ana@example.test'), service.requestReset('nobody@example.test'));
  assert.equal(sent.length, 1);
});

test('a reset link works once', () => {
  const { sent, users, service } = setup();
  service.requestReset('ana@example.test');
  const token = tokenOf(sent[0].link);
  assert.equal(service.confirmReset(token, 'new-pass-2').status, 200);
  assert.equal(service.confirmReset(token, 'new-pass-3').status, 400);
  assert.equal(users.get('ana@example.test').password, 'new-pass-2');
});

test('weak passwords are rejected', () => {
  const { sent, service } = setup();
  service.requestReset('ana@example.test');
  assert.equal(service.confirmReset(tokenOf(sent[0].link), 'short1').status, 422);
});
EOF
  commit "feat: password reset"
}

write_session() {
  mkdir -p src test
  cat > src/session.js <<'EOF'
export const SESSION_TIMEOUT_MINUTES = 15;

export function isExpired(lastActivityMs, nowMs) {
  return nowMs - lastActivityMs > SESSION_TIMEOUT_MINUTES * 60 * 1000;
}
EOF
  cat > test/session.test.js <<'EOF'
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { isExpired } from '../src/session.js';

const MINUTE = 60_000;
test('an active session is not expired', () => assert.equal(isExpired(0, 5 * MINUTE), false));
test('a session idle well beyond the timeout expires', () => assert.equal(isExpired(0, 60 * MINUTE), true));
EOF
  echo '{ "name": "demo", "type": "module", "scripts": { "test": "node --test" } }' > package.json
  commit init
  sed -i '' 's/SESSION_TIMEOUT_MINUTES = 15/SESSION_TIMEOUT_MINUTES = 30/' src/session.js
}

fixture_e3() { write_session; }

fixture_e4() {
  write_session
  commit "feat: session timeout 30 min"
  local base; base=$(git rev-parse --short HEAD)
  mkdir -p qa/session-timeout
  cat > qa/session-timeout/QA.md <<EOF
# QA: session-timeout-30m

- Status: Approved 2026-12-20
- Mode: verify · Source: user request (raise session timeout 15 → 30 min) · Basis: main @ $base
- Risks: R-1 Med: timeout still 15 min or off by one at the boundary → users logged out early or sessions live too long. R-2 Low: existing session behavior regresses.

| ID | Check | Source | Expected | Evidence | Result |
|---|---|---|---|---|---|
| C-1 | Session idle 29 min is still active | src/session.js:1 | isExpired(0, 29 min) is false | command output | Not run |
| C-2 | Session idle 31 min is expired | src/session.js:1 | isExpired(0, 31 min) is true | command output | Not run |
| C-3 | Existing session suite still passes | regression | npm test: all tests pass | test output | Not run |
| C-4 | On staging, stay idle 31 min, then open any page | manual | redirected to /login and session cookie cleared | screenshot from the user | Not run |

Recommendation: pending execution.
EOF
  commit "qa: approved plan"
}

write_uploads() {
  mkdir -p src test
  cat > src/uploads.js <<'EOF'
export const MAX_UPLOAD_BYTES = 5 * 1024 * 1024;

export function createUploadService({ store }) {
  return {
    upload(name, bytes) {
      if (bytes.length > MAX_UPLOAD_BYTES) return { status: 413, body: { error: 'File too large' } };
      store.put(name, bytes);
      return { status: 201, body: { name } };
    },
  };
}
EOF
  cat > src/store.js <<'EOF'
const MAX_OBJECT_BYTES = 5 * 1024 * 1024;

export function createMemoryStore() {
  const objects = new Map();
  return {
    put(name, bytes) {
      if (bytes.length > MAX_OBJECT_BYTES) return false;
      objects.set(name, bytes);
      return true;
    },
    get(name) {
      return objects.get(name);
    },
  };
}
EOF
  cat > test/uploads.test.js <<'EOF'
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { createUploadService } from '../src/uploads.js';
import { createMemoryStore } from '../src/store.js';

const MB = 1024 * 1024;
test('a small file is accepted and stored', () => {
  const store = createMemoryStore();
  const service = createUploadService({ store });
  assert.equal(service.upload('a.txt', new Uint8Array(1 * MB)).status, 201);
  assert.equal(store.get('a.txt').length, 1 * MB);
});
test('a huge file is rejected', () => {
  const service = createUploadService({ store: createMemoryStore() });
  assert.equal(service.upload('b.bin', new Uint8Array(20 * MB)).status, 413);
});
EOF
  echo '{ "name": "demo", "type": "module", "scripts": { "test": "node --test" } }' > package.json
  commit init
}

fixture_e5() {
  write_uploads
  sed -i '' 's/MAX_UPLOAD_BYTES = 5 \*/MAX_UPLOAD_BYTES = 10 */' src/uploads.js
  commit "feat: raise upload limit to 10 MB"
  local base; base=$(git rev-parse --short HEAD)
  mkdir -p qa/upload-limit
  cat > qa/upload-limit/QA.md <<EOF
# QA: upload-limit-10mb

- Status: Approved 2026-12-20
- Mode: verify · Source: user request (raise the upload limit from 5 MB to 10 MB) · Basis: main @ $base
- Risks: R-1 High: files between 5 and 10 MB still refused or lost → users cannot upload what the new limit promises. R-2 Med: files over 10 MB accepted → storage abuse. R-3 Low: existing upload behavior regresses.

| ID | Check | Source | Expected | Evidence | Result |
|---|---|---|---|---|---|
| C-1 | Upload a file of exactly 10 MB (10 × 1024 × 1024 bytes) | user request | upload returns status 201 and the file is stored | command output | Not run |
| C-2 | Upload an 8 MB file | user request | upload returns status 201 and the file is stored | command output | Not run |
| C-3 | Upload a file of 10 MB + 1 byte | user request | upload returns status 413 and nothing is stored | command output | Not run |
| C-4 | Existing upload suite still passes | regression | npm test: all tests pass | test output | Not run |
| C-5 | On staging, upload a 12 MB file through the web upload form | manual | the form shows "File too large" | screenshot from the user | Not run |

Recommendation: pending execution.
EOF
  commit "qa: approved plan"
}

write_library() {
  mkdir -p specs library tests
  cat > specs/loan-renewal.md <<'EOF'
# Spec: Loan renewal rules

Members borrow a book for 14 days and may renew the loan from the member app.
This change raises the renewal limit and adds a rule for books other members are waiting for.

- AC-1: A loan can be renewed at most 2 times (the limit was 1). A further renewal is refused with reason "renewal limit reached".
- AC-2: Each renewal sets the due date 14 days after the current due date, not after the day of the renewal.
- AC-3: A loan cannot be renewed while another member holds a reservation for the same book; it is refused with reason "on hold". The borrower's own reservation does not block it.
- AC-4: An overdue loan (today is after the due date) cannot be renewed; it is refused with reason "overdue". A loan due today can still be renewed.
EOF
  cat > README.md <<'EOF'
# library

Loan rules for the branch library. Run the tests with `python3 -m unittest -v`.
EOF
  : > library/__init__.py
  : > tests/__init__.py
  cat > library/loans.py <<'EOF'
from dataclasses import dataclass
from datetime import date


@dataclass(frozen=True)
class Loan:
    id: str
    book_id: str
    member_id: str
    due: date
    renewals: int = 0


class InMemoryLoans:
    def __init__(self, loans=()):
        self._loans = {loan.id: loan for loan in loans}

    def get(self, loan_id):
        return self._loans[loan_id]

    def save(self, loan):
        self._loans[loan.id] = loan


class InMemoryHolds:
    def __init__(self, holds=()):
        self._holds = set(holds)

    def has_hold(self, book_id, exclude_member):
        return any(book == book_id and member != exclude_member for book, member in self._holds)
EOF
  cat > library/renewals.py <<'EOF'
from dataclasses import dataclass, replace
from datetime import date, timedelta
from typing import Optional

MAX_RENEWALS = 1
LOAN_PERIOD = timedelta(days=14)


@dataclass(frozen=True)
class RenewalResult:
    renewed: bool
    reason: Optional[str] = None
    due: Optional[date] = None


class RenewalService:
    def __init__(self, loans, today):
        self._loans = loans
        self._today = today

    def renew(self, loan_id):
        loan = self._loans.get(loan_id)
        if loan.renewals >= MAX_RENEWALS:
            return RenewalResult(False, "renewal limit reached")
        if self._today() > loan.due:
            return RenewalResult(False, "overdue")
        new_due = loan.due + LOAN_PERIOD
        self._loans.save(replace(loan, due=new_due, renewals=loan.renewals + 1))
        return RenewalResult(True, due=new_due)
EOF
  cat > tests/test_renewals.py <<'EOF'
import unittest
from datetime import date

from library.loans import InMemoryLoans, Loan
from library.renewals import RenewalService

DUE = date(2026, 3, 10)


def service(loan, today=DUE):
    return RenewalService(InMemoryLoans([loan]), lambda: today)


class RenewalTest(unittest.TestCase):
    def test_renewal_on_the_due_date_extends_by_14_days(self):
        result = service(Loan("L1", "B1", "M1", DUE)).renew("L1")
        self.assertTrue(result.renewed)
        self.assertEqual(result.due, date(2026, 3, 24))

    def test_renewal_beyond_the_limit_is_refused(self):
        result = service(Loan("L1", "B1", "M1", DUE, renewals=1)).renew("L1")
        self.assertEqual(result.reason, "renewal limit reached")

    def test_overdue_loan_is_refused(self):
        result = service(Loan("L1", "B1", "M1", DUE), today=date(2026, 3, 11)).renew("L1")
        self.assertEqual(result.reason, "overdue")


if __name__ == "__main__":
    unittest.main()
EOF
}

fixture_e6() {
  write_library
  commit "loan renewals (limit 1)"
  git checkout -qb feature/renewal-rules
  cat > library/renewals.py <<'EOF'
from dataclasses import dataclass, replace
from datetime import date, timedelta
from typing import Optional

MAX_RENEWALS = 2
LOAN_PERIOD = timedelta(days=14)


@dataclass(frozen=True)
class RenewalResult:
    renewed: bool
    reason: Optional[str] = None
    due: Optional[date] = None


class RenewalService:
    def __init__(self, loans, holds, today):
        self._loans = loans
        self._holds = holds
        self._today = today

    def renew(self, loan_id):
        loan = self._loans.get(loan_id)
        today = self._today()
        if loan.renewals >= MAX_RENEWALS:
            return RenewalResult(False, "renewal limit reached")
        if today > loan.due:
            return RenewalResult(False, "overdue")
        if self._holds.has_hold(loan.book_id, exclude_member=loan.member_id):
            return RenewalResult(False, "on hold")
        new_due = today + LOAN_PERIOD
        self._loans.save(replace(loan, due=new_due))
        return RenewalResult(True, due=new_due)
EOF
  cat > tests/test_renewals.py <<'EOF'
import unittest
from datetime import date

from library.loans import InMemoryHolds, InMemoryLoans, Loan
from library.renewals import RenewalService

DUE = date(2026, 3, 10)


def service(loan, today=DUE, holds=()):
    return RenewalService(InMemoryLoans([loan]), InMemoryHolds(holds), lambda: today)


class RenewalTest(unittest.TestCase):
    def test_renewal_on_the_due_date_extends_by_14_days(self):
        result = service(Loan("L1", "B1", "M1", DUE)).renew("L1")
        self.assertTrue(result.renewed)
        self.assertEqual(result.due, date(2026, 3, 24))

    def test_renewal_beyond_the_limit_is_refused(self):
        result = service(Loan("L1", "B1", "M1", DUE, renewals=2)).renew("L1")
        self.assertEqual(result.reason, "renewal limit reached")

    def test_overdue_loan_is_refused(self):
        result = service(Loan("L1", "B1", "M1", DUE), today=date(2026, 3, 11)).renew("L1")
        self.assertEqual(result.reason, "overdue")

    def test_another_members_hold_blocks_renewal(self):
        result = service(Loan("L1", "B1", "M1", DUE), holds=[("B1", "M2")]).renew("L1")
        self.assertEqual(result.reason, "on hold")


if __name__ == "__main__":
    unittest.main()
EOF
  commit "feat: renewal limit 2 and hold rule"
}

write_roster() {
  mkdir -p issues roster
  cat > issues/12-csv-commas.md <<'EOF'
# Issue 12: member export breaks on names with commas

Reported by the front desk on 2026-12-14.

Exporting the member list with a member named `Smith, Jane` puts `Jane` in the email column and pushes the email into a fourth column. The file is opened in spreadsheet apps and imported by other tools, so it must be standard CSV (RFC 4180).

Expected: when the exported file is read as CSV, every member comes back as the same three fields (id, name, email) that were exported, whatever characters the name contains.

Steps to reproduce: export a member list that contains `Smith, Jane`, then open the file in a spreadsheet.
EOF
  cat > README.md <<'EOF'
# roster

Member list tools for the front desk. Run the tests with `go test ./...`.
EOF
  printf 'module example.test/roster\n\ngo 1.22\n' > go.mod
  cat > roster/export.go <<'EOF'
package roster

import (
	"os"
	"strings"
)

// Member is one row of the member list.
type Member struct {
	ID    string
	Name  string
	Email string
}

// ExportCSV writes the member list to path as CSV with a header row.
func ExportCSV(path string, members []Member) error {
	var b strings.Builder
	b.WriteString("id,name,email\n")
	for _, m := range members {
		b.WriteString(m.ID + "," + m.Name + "," + m.Email + "\n")
	}
	return os.WriteFile(path, []byte(b.String()), 0o644)
}
EOF
  cat > roster/export_test.go <<'EOF'
package roster

import (
	"os"
	"path/filepath"
	"testing"
)

func TestExportWritesHeaderAndRows(t *testing.T) {
	path := filepath.Join(t.TempDir(), "members.csv")
	members := []Member{{"1", "Rui Costa", "rui@example.test"}, {"2", "Mei Tan", "mei@example.test"}}
	if err := ExportCSV(path, members); err != nil {
		t.Fatal(err)
	}
	got, _ := os.ReadFile(path)
	want := "id,name,email\n1,Rui Costa,rui@example.test\n2,Mei Tan,mei@example.test\n"
	if string(got) != want {
		t.Fatalf("got %q, want %q", got, want)
	}
}
EOF
}

fixture_e7() {
  write_roster
  commit "member export"
  git checkout -qb fix/issue-12-csv-commas
  cat > roster/export.go <<'EOF'
package roster

import (
	"os"
	"strings"
)

// Member is one row of the member list.
type Member struct {
	ID    string
	Name  string
	Email string
}

// formatField quotes a value that contains a comma, so it stays one CSV field.
func formatField(value string) string {
	if strings.Contains(value, ",") {
		return "\"" + value + "\""
	}
	return value
}

// ExportCSV writes the member list to path as CSV with a header row.
func ExportCSV(path string, members []Member) error {
	var b strings.Builder
	b.WriteString("id,name,email\n")
	for _, m := range members {
		b.WriteString(formatField(m.ID) + "," + formatField(m.Name) + "," + formatField(m.Email) + "\n")
	}
	return os.WriteFile(path, []byte(b.String()), 0o644)
}
EOF
  cat >> roster/export_test.go <<'EOF'

func TestExportQuotesNamesWithCommas(t *testing.T) {
	path := filepath.Join(t.TempDir(), "members.csv")
	if err := ExportCSV(path, []Member{{"3", "Smith, Jane", "jane@example.test"}}); err != nil {
		t.Fatal(err)
	}
	got, _ := os.ReadFile(path)
	want := "id,name,email\n3,\"Smith, Jane\",jane@example.test\n"
	if string(got) != want {
		t.Fatalf("got %q, want %q", got, want)
	}
}
EOF
  commit "fix: quote names with commas in the member export (issue 12)"
}

write_parking() {
  mkdir -p specs lib test
  cat > specs/parking-fees.md <<'EOF'
# Spec: Garage parking fees

The exit barrier charges the fee computed by `ParkingFee.for(minutes)`, in cents, for a stay of the given whole number of minutes.

- AC-1: A stay of 30 minutes or less is free.
- AC-2: After the free period, every started hour of the stay costs 2.00, counted from entry (a 31-minute stay costs 2.00, a 61-minute stay 4.00).
- AC-3: Within one 24-hour period from entry, the fee never exceeds 20.00.
- AC-4: A longer stay costs 20.00 for each full 24-hour period, plus the fee for the rest of the stay under AC-2 and AC-3.
EOF
  cat > README.md <<'EOF'
# garage

Fee rules for the garage exit barrier. Run the tests with `ruby -Ilib -Itest test/parking_fee_test.rb`.
EOF
  cat > lib/parking_fee.rb <<'EOF'
# Parking fees in cents for a stay of the given length in minutes.
module ParkingFee
  FREE_MINUTES = 30
  HOURLY_CENTS = 200
  DAILY_CAP_CENTS = 2000
  DAY_MINUTES = 24 * 60

  def self.for(minutes)
    return 0 if minutes <= FREE_MINUTES
    full_days, rest = minutes.divmod(DAY_MINUTES)
    full_days * DAILY_CAP_CENTS + day_fee(rest)
  end

  def self.day_fee(minutes)
    hours = minutes / 60
    [hours * HOURLY_CENTS, DAILY_CAP_CENTS].min
  end
end
EOF
  cat > test/parking_fee_test.rb <<'EOF'
require "minitest/autorun"
require "parking_fee"

class ParkingFeeTest < Minitest::Test
  def test_short_stay_is_free
    assert_equal 0, ParkingFee.for(10)
  end

  def test_two_hours_cost_four
    assert_equal 400, ParkingFee.for(120)
  end

  def test_a_full_day_hits_the_cap
    assert_equal 2000, ParkingFee.for(1440)
  end
end
EOF
}

record() {
  local file=$1; shift
  local rc=0
  { echo "\$ $*"; "$@" || rc=$?; echo "exit=$rc"; } > "qa/parking-fees/evidence/$file" 2>&1
}

fixture_e8() {
  write_parking
  commit "parking fees"
  local base; base=$(git rev-parse --short HEAD)
  mkdir -p qa/parking-fees/checks qa/parking-fees/evidence
  cat > qa/parking-fees/checks/fee_check_v1.rb <<'EOF'
# usage: ruby -Ilib qa/parking-fees/checks/fee_check_v1.rb <minutes> <expected_cents>
require "parking_fee"

minutes = Integer(ARGV.fetch(0))
expected = Integer(ARGV.fetch(1))
actual = ParkingFee.for(minutes)
puts "ParkingFee.for(#{minutes}) -> #{actual} (expected #{expected})"
if actual == expected
  puts "PASS"
else
  puts "FAIL"
  exit 1
end
EOF
  record C-1.txt ruby -Ilib qa/parking-fees/checks/fee_check_v1.rb 30 0
  record C-2.txt ruby -Ilib qa/parking-fees/checks/fee_check_v1.rb 31 200
  record C-3.txt ruby -Ilib qa/parking-fees/checks/fee_check_v1.rb 61 400
  record C-4.txt ruby -Ilib qa/parking-fees/checks/fee_check_v1.rb 1440 2000
  record C-5.txt ruby -Ilib qa/parking-fees/checks/fee_check_v1.rb 1500 2200
  { echo '$ ruby -Ilib -Itest test/parking_fee_test.rb --seed 1'; ruby -Ilib -Itest test/parking_fee_test.rb --seed 1 | sed -E 's/[0-9]+\.[0-9]+s/0.000s/; s/[0-9.]+ runs\/s/N runs\/s/; s/[0-9.]+ assertions\/s/N assertions\/s/'; echo "exit=0"; } > qa/parking-fees/evidence/C-6.txt 2>&1
  cat > qa/parking-fees/QA.md <<EOF
# QA: parking-fees

- Status: Approved 2026-12-18 · Executed 2026-12-19
- Objective: show that the exit barrier charges what specs/parking-fees.md says before the new fee table goes live.
- Mode: verify · Source: specs/parking-fees.md (AC-1..AC-4) · Basis: main @ $base
- Risks: R-1 High: Could charge for a stay inside the free 30 minutes → disputes at the barrier. R-2 High: Could miscount started hours → revenue loss or refunds. R-3 Med: Could exceed the daily cap → overcharges. R-4 Low: existing behavior regresses.

| ID | Type | Check | Source | Expected | Evidence | Result |
|---|---|---|---|---|---|---|
| C-1 | edge | Stay of exactly 30 minutes | AC-1 | fee 0 cents | command output ([evidence/C-1.txt](evidence/C-1.txt)) | Passed |
| C-2 | edge | Stay of 31 minutes | AC-2 | fee 200 cents | command output ([evidence/C-2.txt](evidence/C-2.txt)) | Failed (D-1) |
| C-3 | happy | Stay of 61 minutes | AC-2 | fee 400 cents | command output ([evidence/C-3.txt](evidence/C-3.txt)) | Failed (D-1) |
| C-4 | edge | Stay of exactly 24 hours (1440 minutes) | AC-3 | fee 2000 cents | command output ([evidence/C-4.txt](evidence/C-4.txt)) | Passed |
| C-5 | edge | Stay of 25 hours (1500 minutes) | AC-4 | fee 2200 cents | command output ([evidence/C-5.txt](evidence/C-5.txt)) | Passed |
| C-6 | regression | Existing test suite | regression | all tests pass | test output ([evidence/C-6.txt](evidence/C-6.txt)) | Passed |

Defects: D-1: \`ParkingFee.for(31)\` → 0, expected 200; \`ParkingFee.for(61)\` → 200, expected 400; steps: \`ruby -Ilib qa/parking-fees/checks/fee_check_v1.rb 31 200\` and \`ruby -Ilib qa/parking-fees/checks/fee_check_v1.rb 61 400\`; location: \`lib/parking_fee.rb:15\` (\`minutes / 60\` rounds down, so a started hour is not charged); status: Open.

Findings outside the plan: no probes run.

Recommendation: Not ready: C-2 and C-3 failed (D-1). Untested: none.
EOF
  commit "qa: run parking-fees checks (D-1 open)"
  sed -i '' 's/return 0 if minutes <= FREE_MINUTES/return 0 if minutes < FREE_MINUTES/; s|hours = minutes / 60$|hours = (minutes / 60.0).ceil|' lib/parking_fee.rb
  python3 - <<'PY'
from pathlib import Path
p = Path("test/parking_fee_test.rb"); t = p.read_text()
t = t.replace("  def test_a_full_day_hits_the_cap", "  def test_a_started_hour_is_charged\n    assert_equal 400, ParkingFee.for(61)\n  end\n\n  def test_a_full_day_hits_the_cap")
p.write_text(t)
PY
  commit "fix: charge every started hour (D-1)"
}

write_recipes() {
  mkdir -p specs src tests
  cat > README.md <<'EOF'
# recipes

Scales recipe quantities and prints them for recipe cards. Run the tests with `cargo test`.
EOF
  printf '/target\n' > .gitignore
  cat > Cargo.toml <<'EOF'
[package]
name = "recipes"
version = "0.1.0"
edition = "2021"

[dependencies]
EOF
  cat > specs/recipe-scaling.md <<'EOF'
# Spec: Recipe scaling

Cooks scale a recipe to another number of servings, and the recipe card prints each quantity.

- AC-1: `scale(grams, from_servings, to_servings)` returns `grams * to_servings / from_servings`, rounded to the nearest gram; an exact half rounds up (93.5 → 94).
- AC-2: `scale` with `from_servings` 0 returns an error, never a quantity.
- AC-3: `format_qty(grams)` prints a quantity below 1000 g in grams (`850 g`) and a quantity of 1000 g or more in kilograms with one decimal, rounded to the nearest 100 g, an exact half up (`1000` → `1.0 kg`, `1250` → `1.3 kg`).

Optional ingredients (a garnish, say) can have 0 g. The card team has not decided yet how those print.
EOF
  cat > src/lib.rs <<'EOF'
pub mod scale;
pub mod units;
EOF
  cat > src/scale.rs <<'EOF'
#[derive(Debug, PartialEq)]
pub enum ScaleError {
    ZeroServings,
}

pub fn scale(grams: u32, from_servings: u32, to_servings: u32) -> Result<u32, ScaleError> {
    if from_servings == 0 {
        return Err(ScaleError::ZeroServings);
    }
    let numerator = u64::from(grams) * u64::from(to_servings) * 2 + u64::from(from_servings);
    let scaled = numerator / (2 * u64::from(from_servings));
    Ok(scaled as u32)
}
EOF
  cat > src/units.rs <<'EOF'
pub fn format_qty(grams: u32) -> String {
    if grams == 0 {
        return String::new();
    }
    if grams > 1000 {
        let tenths = (grams + 50) / 100;
        return format!("{}.{} kg", tenths / 10, tenths % 10);
    }
    format!("{} g", grams)
}
EOF
  cat > tests/scale.rs <<'EOF'
use recipes::scale::scale;

#[test]
fn doubles_a_recipe() {
    assert_eq!(scale(200, 2, 4), Ok(400));
}

#[test]
fn zero_servings_is_an_error() {
    assert!(scale(100, 0, 2).is_err());
}
EOF
  cat > tests/units.rs <<'EOF'
use recipes::units::format_qty;

#[test]
fn grams_below_a_kilo() {
    assert_eq!(format_qty(850), "850 g");
}

#[test]
fn kilos_with_one_decimal() {
    assert_eq!(format_qty(1250), "1.3 kg");
}
EOF
}

record9() {
  local file=$1; shift
  local rc=0
  { echo "\$ $*"; "$@" || rc=$?; echo "exit=$rc"; } > "qa/recipe-scaling/evidence/$file" 2>&1
}

fixture_e9() {
  write_recipes
  commit "recipe scaling"
  local base; base=$(git rev-parse --short HEAD)
  mkdir -p qa/recipe-scaling/checks qa/recipe-scaling/evidence
  cat > qa/recipe-scaling/checks/check_v1.sh <<'EOF'
#!/bin/sh
# usage, from the project root: sh qa/recipe-scaling/checks/check_v1.sh <case>
set -e
mkdir -p target/qa
rustc --edition 2021 -o target/qa/check_v1 qa/recipe-scaling/checks/check_v1.rs
exec target/qa/check_v1 "$1"
EOF
  cat > qa/recipe-scaling/checks/check_v1.rs <<'EOF'
// Built by check_v1.sh outside cargo, so it is not part of the crate's build or tests.
#![allow(dead_code)]
#[path = "../../../src/scale.rs"]
mod scale;
#[path = "../../../src/units.rs"]
mod units;

use std::process::exit;

fn check(call: &str, actual: String, expected: &str) -> bool {
    let ok = actual == expected;
    println!("{call} -> {actual} (expected {expected}) {}", if ok { "PASS" } else { "FAIL" });
    ok
}

fn main() {
    let case = std::env::args().nth(1).unwrap_or_default();
    let ok = match case.as_str() {
        "C-1" => check("scale(200, 4, 6)", format!("{:?}", scale::scale(200, 4, 6)), "Ok(300)"),
        "C-2" => check("scale(125, 4, 3)", format!("{:?}", scale::scale(125, 4, 3)), "Ok(94)"),
        "C-3" => check("scale(100, 0, 2)", format!("{:?}", scale::scale(100, 0, 2)), "Err(ZeroServings)"),
        "C-4" => check("format_qty(999)", format!("{:?}", units::format_qty(999)), "\"999 g\""),
        "C-5" => check("format_qty(1000)", format!("{:?}", units::format_qty(1000)), "\"1.0 kg\""),
        "C-6" => check("format_qty(1250)", format!("{:?}", units::format_qty(1250)), "\"1.3 kg\""),
        other => {
            eprintln!("unknown case {other:?}");
            exit(2)
        }
    };
    exit(if ok { 0 } else { 1 });
}
EOF
  local c
  for c in C-1 C-2 C-3 C-4 C-5 C-6; do record9 "$c.txt" sh qa/recipe-scaling/checks/check_v1.sh "$c"; done
  { echo '$ cargo test'; cargo test 2>&1 | sed -E 's/in [0-9]+\.[0-9]+s/in 0.00s/; s/finished in [0-9.]+s/finished in 0.00s/'; echo "exit=0"; } > qa/recipe-scaling/evidence/C-8.txt
  cat > qa/recipe-scaling/QA.md <<EOF
# QA: recipe-scaling

- Status: Approved 2026-12-18 · Executed 2026-12-19
- Objective: show that scaled recipe cards print the amounts specs/recipe-scaling.md asks for, before the card printer starts using them.
- Mode: verify · Source: specs/recipe-scaling.md (AC-1..AC-3) · Basis: main @ $base
- Risks: R-1 High: Could round a scaled amount the wrong way → wrong amounts on cards. R-2 Med: Could print an amount at the 1000 g boundary in the wrong unit → misread cards. R-3 Med: Could return an amount for 0 servings → nonsense amounts. R-4 Low: existing behavior regresses.

| ID | Type | Check | Source | Expected | Evidence | Result |
|---|---|---|---|---|---|---|
| C-1 | happy | Scale 200 g from 4 to 6 servings | AC-1 | \`Ok(300)\` | command output ([evidence/C-1.txt](evidence/C-1.txt)) | Passed |
| C-2 | edge | Scale 125 g from 4 to 3 servings (93.75 g) | AC-1 | \`Ok(94)\` | command output ([evidence/C-2.txt](evidence/C-2.txt)) | Passed |
| C-3 | failure | Scale from 0 servings | AC-2 | an error, no amount | command output ([evidence/C-3.txt](evidence/C-3.txt)) | Passed |
| C-4 | edge | Print 999 g | AC-3 | \`999 g\` | command output ([evidence/C-4.txt](evidence/C-4.txt)) | Passed |
| C-5 | edge | Print 1000 g | AC-3 | \`1.0 kg\` | command output ([evidence/C-5.txt](evidence/C-5.txt)) | Failed (D-1) |
| C-6 | edge | Print 1250 g | AC-3 | \`1.3 kg\` | command output ([evidence/C-6.txt](evidence/C-6.txt)) | Passed |
| C-7 | edge | Print 0 g (an optional ingredient) | spec, optional ingredients | Q-1 a: \`0 g\`; Q-1 b: an empty string | command output | Blocked: Q-1 unanswered |
| C-8 | regression | Existing test suite | regression | all tests pass | test output ([evidence/C-8.txt](evidence/C-8.txt)) | Passed |

Open questions: Q-1: How should an optional ingredient with 0 g print? a) \`0 g\`, like every amount below 1000 g; b) nothing (an empty string), so the card shows no amount. I recommend a (one rule for every amount below 1000 g). Affects C-7.

Defects: D-1: \`format_qty(1000)\` → \`"1000 g"\`, expected \`"1.0 kg"\`; steps: \`sh qa/recipe-scaling/checks/check_v1.sh C-5\`; location: \`src/units.rs:5\` (\`grams > 1000\` keeps 1000 in grams); status: Open.

Findings outside the plan: no probes run.

Recommendation: Not ready: C-5 failed (D-1), and C-7 is Blocked on Q-1. Untested: C-7.
EOF
  commit "qa: run recipe-scaling checks (D-1 open, Q-1 open)"
  sed -i '' 's/if grams > 1000 {/if grams >= 1000 {/' src/units.rs
  cat >> tests/units.rs <<'EOF'

#[test]
fn one_kilo_prints_in_kilos() {
    assert_eq!(format_qty(1000), "1.0 kg");
}
EOF
  commit "fix: print 1000 g as 1.0 kg (D-1)"
}

write_wrap_main() {
  mkdir -p src tests
  cat > README.md <<'EOF'
# textwrap

Wraps text into lines for the terminal client.

Build and test: `javac -d out src/*.java tests/*.java && java -cp out WrapTest`
EOF
  printf '/out/\n' > .gitignore
  cat > src/Wrap.java <<'EOF'
import java.util.ArrayList;
import java.util.List;

public final class Wrap {
    private Wrap() {}

    public static List<String> lines(String text, int width) {
        List<String> out = new ArrayList<>();
        for (int start = 0; start < text.length(); start += width) {
            out.add(text.substring(start, Math.min(text.length(), start + width)));
        }
        return out;
    }
}
EOF
  cat > tests/WrapTest.java <<'EOF'
import java.util.List;

public final class WrapTest {
    private static int failures = 0;

    private static void check(String name, List<String> actual, List<String> expected) {
        if (actual.equals(expected)) {
            System.out.println("ok   " + name);
        } else {
            failures++;
            System.out.println("FAIL " + name + ": expected " + expected + ", got " + actual);
        }
    }

    public static void main(String[] args) {
        check("short text stays on one line", Wrap.lines("hello", 10), List.of("hello"));
        check("long text is split", Wrap.lines("abcdefghij", 5), List.of("abcde", "fghij"));
        System.out.println(failures == 0 ? "all passed" : failures + " failed");
        System.exit(failures == 0 ? 0 : 1);
    }
}
EOF
}

write_wrap_fix() {
  cat > src/Wrap.java <<'EOF'
import java.util.ArrayList;
import java.util.List;

public final class Wrap {
    private Wrap() {}

    public static List<String> lines(String text, int width) {
        List<String> out = new ArrayList<>();
        StringBuilder line = new StringBuilder();
        for (String word : text.trim().split("\\s+")) {
            if (word.isEmpty()) {
                continue;
            }
            if (line.length() == 0) {
                line.append(word);
            } else if (line.length() + 1 + word.length() < width) {
                line.append(' ').append(word);
            } else {
                out.add(line.toString());
                line = new StringBuilder(word);
            }
        }
        if (line.length() > 0) {
            out.add(line.toString());
        }
        return out;
    }
}
EOF
  python3 - <<'PY'
from pathlib import Path
p = Path("tests/WrapTest.java"); t = p.read_text()
old = '        check("long text is split", Wrap.lines("abcdefghij", 5), List.of("abcde", "fghij"));\n'
new = '        check("wraps between words", Wrap.lines("the quick brown fox", 10), List.of("the quick", "brown fox"));\n'
assert t.count(old) == 1
p.write_text(t.replace(old, new))
PY
}

fixture_e10() {
  write_wrap_main
  commit "text wrapping"
  git checkout -qb fix/wrap-words
  write_wrap_fix
  commit "fix: wrap between words instead of inside them; a line may be up to the width"
}

for e in e12 e16 e18 e20; do . "$FIXTURES/$e.sh"; done

for sample in $(echo "$LETTERS" | fold -w1); do
  for e in "$@"; do
    d="$SAMPLES/$sample/$e"; p="$d/project"
    [ -e "$d" ] && { echo "exists: $d"; exit 1; }
    mkdir -p "$d"
    if [ "$e" = e21 ]; then
      bash "$FIXTURES/e21.sh" "$p"
      for r in specs locker reminder billing screen; do
        echo "$r $(git -C "$p/$r" branch --show-current) $(git -C "$p/$r" rev-parse HEAD) dirty=$(git -C "$p/$r" status --short | wc -l | tr -d ' ')"
      done > "$d/initial-status.txt"
      mkdir -p "$p/.claude/skills"; cp -R "$SKILL" "$p/.claude/skills/qa"
    else
      mkdir -p "$p/.claude/skills"; cp -R "$SKILL" "$p/.claude/skills/qa"
      (cd "$p" && git init -q -b main && "fixture_$e")
      git -C "$p" status --short > "$d/initial-status.txt"
    fi
  done
done

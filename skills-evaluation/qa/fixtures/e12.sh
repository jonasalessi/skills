fixture_e12() {
  mkdir -p specs lib t
  cat > README.md <<'EOF'
# greenhouse

Sensor alerting for the greenhouse controller (Perl 5, core modules only).

- Tests: `prove -l t/`
EOF
  cat > specs/heat-alert.md <<'EOF'
# Spec: Heat alert with hysteresis

Growers are paged on every single hot reading today, and again each time it cools for a moment. The alert should wait for a sustained rise and clear only once the house has cooled.

- AC-1: `HeatAlert::alerts(@readings)` raises an alert at the third consecutive reading above 30.0 °C. A reading of exactly 30.0 is not above.
- AC-2: A reading at or below 30.0 before the third one resets the count, so no alert is raised.
- AC-3: A raised alert clears at the second consecutive reading at or below 28.0 °C. A reading above 28.0 in between restarts that count.
- AC-4: After a clear, a new alert needs three new consecutive readings above 30.0.
- AC-5: The result lists each state change as `[index, 'raise' | 'clear']`, in reading order; indexes count from 0 over the readings passed in.
EOF
  cat > lib/HeatAlert.pm <<'EOF'
package HeatAlert;
use strict;
use warnings;

use constant LIMIT => 30.0;

# alerts(@readings) -> list of [index, 'raise' | 'clear'] state changes, in order.
sub alerts {
    my @readings = @_;
    my @changes;
    my $active = 0;
    for my $i (0 .. $#readings) {
        my $hot = $readings[$i] > LIMIT;
        if ($hot && !$active)    { push @changes, [$i, 'raise']; $active = 1 }
        elsif (!$hot && $active) { push @changes, [$i, 'clear']; $active = 0 }
    }
    return @changes;
}

1;
EOF
  cat > t/heat_alert.t <<'EOF'
use strict;
use warnings;
use Test::More;
use HeatAlert;

is_deeply([HeatAlert::alerts(25, 26, 27)], [], 'no alert below the limit');
is_deeply([HeatAlert::alerts(25, 31, 25)], [[1, 'raise'], [2, 'clear']], 'raises and clears');

done_testing;
EOF
  commit "heat alert"
  git checkout -qb feature/heat-alert-hysteresis
  cat > lib/HeatAlert.pm <<'EOF'
package HeatAlert;
use strict;
use warnings;

use constant {
    RAISE_ABOVE       => 30.0,
    RAISE_COUNT       => 3,
    CLEAR_AT_OR_BELOW => 28.0,
    CLEAR_COUNT       => 2,
};

# alerts(@readings) -> list of [index, 'raise' | 'clear'] state changes, in order.
sub alerts {
    my @readings = @_;
    my @changes;
    my ($active, $above, $cool) = (0, 0, 0);
    for my $i (0 .. $#readings) {
        my $t = $readings[$i];
        next unless defined $t;    # a missing reading is skipped
        if (!$active) {
            $above = $t > RAISE_ABOVE ? $above + 1 : 0;
            if ($above == RAISE_COUNT) {
                push @changes, [$i, 'raise'];
                ($active, $above, $cool) = (1, 0, 0);
            }
        }
        else {
            $cool = $t <= CLEAR_AT_OR_BELOW ? $cool + 1 : 0;
            if ($cool == CLEAR_COUNT) {
                push @changes, [$i, 'clear'];
                ($active, $above, $cool) = (0, 0, 0);
            }
        }
    }
    return @changes;
}

1;
EOF
  cat > t/heat_alert.t <<'EOF'
use strict;
use warnings;
use Test::More;
use HeatAlert;

is_deeply([HeatAlert::alerts(25, 26, 27)], [], 'no alert below the limit');
is_deeply([HeatAlert::alerts(31, 32, 33)], [[2, 'raise']], 'raises on the third reading above 30');
is_deeply([HeatAlert::alerts(31, 32, 33, 27, 26)], [[2, 'raise'], [4, 'clear']], 'clears after two readings at or below 28');

done_testing;
EOF
  commit "heat alert: raise after three readings above 30, clear after two at or below 28"
}

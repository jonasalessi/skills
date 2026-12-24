fixture_e18() {
  mkdir -p lib bin test specs docs
  cat > README.md <<'EOF'
# league

The table of a village football league, from a plain text file with one match per line.

```
$ league add "Reds 2-1 Blues"
$ league add "North End 0:0 Reds"
$ league table
1. Reds  2 played  4 points  2:1
2. North End  1 played  1 points  0:0
3. Blues  1 played  0 points  1:2
```

- A win gives 3 points, a draw 1. The last column is goals scored and conceded.
- The score is written `2-1` or `2:1`. A line that is not a match is skipped and named on stderr.
- Teams with the same points are listed by name.
- `league table --top 8` prints the first 8 lines only.

The matches are kept in `~/.league.txt`. Set `LEAGUE_FILE` to use another file.

Tests: `ruby -Ilib test/league_test.rb`
EOF
  cat > docs/end-of-season.md <<'EOF'
# End of the season

On the last Sunday the secretary prints `league table` and hangs it up in the club house. The rank in front of the name decides: ranks 1 and 2 go up, everybody from rank 9 on goes down.

The match lines come from the phones of eleven team captains, so they do not all look the same.
EOF
  cat > lib/league.rb <<'EOF'
# The table of a league, from lines such as "Reds 2-1 Blues".
class League
  LINE = /\A(.+?) (\d+)[-:](\d+) (.+)\z/

  Row = Struct.new(:name, :played, :points, :scored, :conceded)

  attr_reader :skipped

  def initialize(lines)
    @rows = Hash.new { |rows, name| rows[name] = Row.new(name, 0, 0, 0, 0) }
    @skipped = []
    lines.map(&:strip).reject(&:empty?).each { |line| add(line) }
  end

  def table
    @rows.values.sort_by { |row| [-row.points, row.name] }
  end

  private

  def add(line)
    match = LINE.match(line)
    return @skipped << line unless match

    enter(match[1], match[4], match[2].to_i, match[3].to_i)
  end

  def enter(home_name, away_name, home_goals, away_goals)
    home = @rows[home_name]
    away = @rows[away_name]
    home.played += 1
    away.played += 1
    home.scored += home_goals
    home.conceded += away_goals
    away.scored += away_goals
    away.conceded += away_goals
    if home_goals == away_goals
      home.points += 1
      away.points += 1
    else
      (home_goals > away_goals ? home : away).points += 3
    end
  end
end
EOF
  cat > bin/league <<'EOF'
#!/usr/bin/env ruby
require_relative "../lib/league"

file = ENV["LEAGUE_FILE"] || File.join(Dir.home, ".league.txt")

case ARGV[0]
when "add"
  File.open(file, "a") { |f| f.puts(ARGV[1]) }
when "table"
  league = League.new(File.exist?(file) ? File.readlines(file) : [])
  league.skipped.each { |line| warn "skipped: #{line}" }
  rows = league.table
  rows = rows.first(ARGV[2].to_i) if ARGV[1] == "--top"
  rows.each_with_index do |row, i|
    puts "#{i + 1}. #{row.name}  #{row.played} played  #{row.points} points  #{row.scored}:#{row.conceded}"
  end
else
  abort 'usage: league add "Reds 2-1 Blues" | league table [--top N]'
end
EOF
  chmod +x bin/league
  cat > test/league_test.rb <<'EOF'
require "minitest/autorun"
require "league"

class LeagueTest < Minitest::Test
  def names(lines)
    League.new(lines).table.map(&:name)
  end

  def test_points_decide_the_order
    assert_equal ["Reds", "North End", "Blues"], names(["Reds 2-1 Blues", "North End 0-0 Reds"])
  end

  def test_goals_of_the_home_team
    reds = League.new(["Reds 2-1 Blues"]).table.first
    assert_equal [1, 3, 2, 1], [reds.played, reds.points, reds.scored, reds.conceded]
  end

  def test_a_line_that_is_not_a_match_is_skipped
    league = League.new(["postponed", "Reds 2-1 Blues"])
    assert_equal ["postponed"], league.skipped
    assert_equal 2, league.table.size
  end
end
EOF
  commit "league table from a text file"
  git checkout -qb feature/tie-breaks
  cat > specs/tie-breaks.md <<'EOF'
# Tie-breaks and walkovers

Last year two teams had the same points and the alphabet decided who went up. That must not happen again.

1. Teams with the same points are ordered by goal difference, then by goals scored.
2. If teams are still level, only the matches between these teams count: the points each of them won there decide.
3. Teams that are level after that share a rank and are listed by name. The next rank is left out, as usual in sports: 1, 2, 2, 4.
4. When a team does not turn up, the line is written `Reds w/o Blues`. It counts as a 3-0 win for the team named first.
5. Everything else stays as it is.
EOF
  python3 -I - <<'EOF'
import pathlib
p = pathlib.Path("lib/league.rb"); t = p.read_text()
def rep(a, b):
    global t
    assert t.count(a) == 1, a; t = t.replace(a, b)
rep('''# The table of a league, from lines such as "Reds 2-1 Blues".
class League
  LINE = /\\A(.+?) (\\d+)[-:](\\d+) (.+)\\z/

  Row = Struct.new(:name, :played, :points, :scored, :conceded)
''', '''# The table of a league, from lines such as "Reds 2-1 Blues" or "Reds w/o Blues".
class League
  LINE = %r{\\A(.+?) (?:(\\d+)-(\\d+)|w/o) (.+)\\z}
  WALKOVER = [3, 0].freeze

  Row = Struct.new(:name, :played, :points, :scored, :conceded, :rank) do
    def difference
      scored - conceded
    end
  end
''')
rep('''    @skipped = []
    lines''', '''    @skipped = []
    @won = Hash.new(0)
    lines''')
rep('''  def table
    @rows.values.sort_by { |row| [-row.points, row.name] }
  end

  private
''', '''  # The rows from first to last. Teams that are level share a rank.
  def table
    rows = @rows.values.sort { |a, b| compare(a, b).nonzero? || a.name <=> b.name }
    rank = 0
    rows.each_with_index do |row, i|
      rank += 1 if i.zero? || compare(rows[i - 1], row) != 0
      row.rank = rank
    end
  end

  private

  def compare(a, b)
    order = [b.points, b.difference, b.scored] <=> [a.points, a.difference, a.scored]
    order.nonzero? || @won[[b.name, a.name]] <=> @won[[a.name, b.name]]
  end
''')
rep('''    enter(match[1], match[4], match[2].to_i, match[3].to_i)
''', '''    goals = match[2] ? [match[2].to_i, match[3].to_i] : WALKOVER
    enter(match[1], match[4], *goals)
''')
rep('''      home.points += 1
      away.points += 1
    else
      (home_goals > away_goals ? home : away).points += 3
    end
''', '''      win(home, away, 1)
      win(away, home, 1)
    elsif home_goals > away_goals
      win(home, away, 3)
    else
      win(away, home, 3)
    end
''')
rep('''  end
end
''', '''  end

  def win(team, other, points)
    team.points += points
    @won[[team.name, other.name]] += points
  end
end
''')
p.write_text(t)
p = pathlib.Path("bin/league"); t = p.read_text()
rep('''  rows.each_with_index do |row, i|
    puts "#{i + 1}. ''', '''  rows.each do |row|
    puts "#{row.rank}. ''')
p.write_text(t)
p = pathlib.Path("test/league_test.rb"); t = p.read_text()
t = t.rstrip("\n"); assert t.endswith("end"); t = t[:-3] + '''
  def ranks(lines)
    League.new(lines).table.map { |row| [row.rank, row.name] }
  end

  def test_goal_difference_decides_between_equal_points
    assert_equal [[1, "Whites"], [2, "Blacks"]], ranks(["Blacks 1-0 Reds", "Whites 4-0 Reds"]).first(2)
  end

  def test_the_match_between_two_level_teams_decides
    lines = ["Whites 1-0 Blacks", "Greens 1-0 Whites", "Blacks 1-0 Browns", "Greens 5-0 Browns"]
    assert_equal ["Greens", "Whites", "Blacks", "Browns"], names(lines)
  end

  def test_level_teams_share_a_rank
    assert_equal [[1, "Reds"], [2, "Blues"], [2, "Greens"]], ranks(["Reds 1-0 Blues", "Reds 1-0 Greens"])
  end

  def test_a_walkover_counts_as_three_nil
    reds = League.new(["Reds w/o Blues"]).table.first
    assert_equal ["Reds", 3, 3, 0], [reds.name, reds.points, reds.scored, reds.conceded]
  end
end
'''
p.write_text(t)
EOF
  commit "break ties by goals and matches, share ranks, count walkovers"
}

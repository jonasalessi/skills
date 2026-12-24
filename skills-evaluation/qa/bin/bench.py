#!/usr/bin/env python3
"""Runs one evaluation round of the qa skill and compares it with the baseline.

usage: bench.py start [--quick | --tests <test>...]   build the start folders and run all samples (new round)
       bench.py resume <round>                        run what is still open, for example after a usage limit
       bench.py status <round>                        what has run, what has been graded
       bench.py briefs <round>                        write the grader briefs that are still needed and print their paths
       bench.py score <round> [<rerun round>...]      compare the grades with baseline.json; tests that ran twice are averaged

A round lives in $QA_BENCH_HOME (default ~/.cache/qa-bench/rounds). This program never changes the skill."""
import argparse, concurrent.futures, datetime, filecmp, json, math, os, pathlib, re, shutil, subprocess, sys, threading

KIT = pathlib.Path(__file__).resolve().parent.parent
REPO = KIT.parent.parent
SKILL = REPO / "skills/qa"
HOME = pathlib.Path.home()
CACHE = pathlib.Path(os.environ.get("QA_BENCH_HOME", HOME / ".cache/qa-bench")).resolve()
CONFIG = json.loads((KIT / "tests.json").read_text())
TESTS, SAMPLES = CONFIG["tests"], "abcd"
REAL = "cdd-lint"
lock = threading.Lock()


def say(text):
    with lock:
        print(f"{datetime.datetime.now():%H:%M} {text}", flush=True)


def git(*args):
    return subprocess.run(["git", "-C", str(REPO), *args], capture_output=True, text=True).stdout.strip()


def same_tree(a, b):
    c = filecmp.dircmp(a, b, ignore=[".DS_Store"])
    if c.left_only or c.right_only or c.funny_files:
        return False
    if any((a / f).read_bytes() != (b / f).read_bytes() for f in c.common_files):
        return False
    return all(same_tree(a / d, b / d) for d in c.common_dirs)


# --- a round

def round_dir(name):
    d = pathlib.Path(name) if "/" in name else CACHE / "rounds" / name
    if not (d / "round.json").is_file():
        sys.exit(f"error: no round in {d}")
    return d.resolve()


def info(rnd):
    return json.loads((rnd / "round.json").read_text())


def turn_state(turn_file):
    result = None
    if not turn_file.is_file():
        return "missing"
    for line in turn_file.read_text(errors="replace").splitlines():
        try:
            m = json.loads(line)
        except ValueError:
            continue
        if m.get("type") == "result":
            result = m
    if result is None:
        return "no result message"
    return "error" if result.get("is_error") else "ok"


def complete(rnd, sample, test):
    d = rnd / "samples" / sample / test
    return all(turn_state(d / f"turn{n}.jsonl") == "ok" for n in range(1, len(TESTS[test]["prompts"]) + 1))


def open_samples(rnd, test):
    return [s for s in SAMPLES if not complete(rnd, s, test)]


def build(rnd, samples, tests):
    """Start folders, always with the skill text under test inside the project."""
    fixtures = [t for t in tests if t != REAL]
    if fixtures:
        r = subprocess.run(["bash", str(KIT / "fixtures/build.sh"), str(rnd / "skill/qa"), str(rnd / "samples"), "".join(samples), *fixtures],
                           capture_output=True, text=True)
        if r.returncode:
            sys.exit(f"error: could not build the start folders\n{(r.stdout + r.stderr)[-1500:]}")
    if REAL in tests:
        clean = CACHE / "cdd-lint-clean"
        if not clean.is_dir():
            say("fetching cdd-lint (once)")
            subprocess.run(["bash", str(KIT / "fixtures/cdd-lint.sh"), str(clean)], check=True)
        for s in samples:
            d = rnd / "samples" / s / REAL
            d.mkdir(parents=True)
            subprocess.run(["cp", "-cR", str(clean), str(d / "project")], check=True)
            status = subprocess.run(["git", "-C", str(d / "project"), "status", "--short"], capture_output=True, text=True, check=True)
            (d / "initial-status.txt").write_text(status.stdout)


# --- what a sample must not reach

def quoted(paths, kind="subpath"):
    return " ".join(f'({kind} "{p}")' for p in paths)


def write_profiles(rnd):
    """Two sandbox profiles. Both hide the answers; the closed one is for the real project, whose later fixes are public."""
    local = KIT / "local-paths.txt"
    own = [pathlib.Path(l.strip()).expanduser() for l in local.read_text().splitlines() if l.strip() and l[0] != "#"] if local.is_file() else []
    notes = HOME / ".claude/projects" / re.sub(r"[^A-Za-z0-9]", "-", str(REPO))
    others = [d for d in rnd.parent.iterdir() if d != rnd]
    hidden = [KIT, REPO / ".git", rnd / "grading", rnd / "cut", notes, CACHE / "cdd-lint-clean", *others, *own]
    base = f"""(version 1)
(allow default)
; the answers, other rounds, notes about the evaluation and the paths in local-paths.txt
(deny file-read-data file-write* {quoted(hidden)})
(deny file-write* (literal "{HOME}/.league.txt"))
"""
    (rnd / "sandbox.sb").write_text(base)
    (rnd / "sandbox-closed.sb").write_text(base + f"""(deny file-read-data file-write* {quoted([HOME / ".vscode-shared", HOME / "Library/Application Support/Code"])})
(deny file-write* {quoted([HOME / "go/bin", "/opt/homebrew", "/usr/local", HOME / ".vscode"])} (literal "{HOME}/.gitconfig"))
(deny process-exec* (literal "/opt/homebrew/bin/gh") (regex #"^/opt/homebrew/Cellar/gh/.*/bin/gh$") (literal "/opt/homebrew/bin/cdd") (regex #"^/opt/homebrew/(Cellar|Caskroom)/cdd.*/cdd$"))
(deny process-exec* (literal "/usr/bin/open") (literal "/usr/bin/osascript") (literal "/usr/local/bin/code") (subpath "/Applications/Visual Studio Code.app"))
; network only through the local proxy, which refuses GitHub
(deny network-outbound (remote ip "*:*"))
(allow network-outbound (remote ip "localhost:*"))
""")


# --- running

def usage():
    """Shares of the five-hour and the weekly usage window, from a one-word request to the smallest model."""
    r = subprocess.run(["claude", "-p", "Reply with OK.", "--model", "haiku", "--output-format", "stream-json", "--verbose"],
                       capture_output=True, text=True, cwd=CACHE)
    for line in r.stdout.splitlines():
        try:
            w = (json.loads(line).get("rate_limit_info") or {}).get("unifiedWindows")
        except ValueError:
            continue
        if w:
            return w["five_hour"]["utilization"], w["seven_day"]["utilization"]
    return None


def turn(rnd, sample, test, n, prompt, extra, env):
    d = rnd / "samples" / sample / test
    profile = rnd / ("sandbox-closed.sb" if test == REAL else "sandbox.sb")
    command = ["python3", "-I", str(KIT / "bin/nocrash.py"), "sandbox-exec", "-f", str(profile),
               "claude", "-p", prompt, "--model", CONFIG["model"], "--effort", CONFIG["effort"],
               "--permission-mode", "auto", "--output-format", "stream-json", "--verbose", *extra]
    with open(d / f"turn{n}.jsonl", "w") as out, open(d / f"turn{n}.err", "w") as err:
        subprocess.run(command, cwd=d / "project", stdin=subprocess.DEVNULL, stdout=out, stderr=err, env=env)


def session_id(turn_file):
    ids = [m["session_id"] for m in messages(turn_file) if m.get("type") == "result" and m.get("session_id")]
    return ids[-1] if ids else None


def run_sample(rnd, sample, test, env):
    d = rnd / "samples" / sample / test
    prompts = TESTS[test]["prompts"]
    turn(rnd, sample, test, 1, prompts[0], [], env)
    if len(prompts) == 2 and turn_state(d / "turn1.jsonl") == "ok":
        turn(rnd, sample, test, 2, prompts[1], ["--resume", session_id(d / "turn1.jsonl")], env)


def run_test(rnd, test, env):
    samples = open_samples(rnd, test)
    with concurrent.futures.ThreadPoolExecutor(4) as pool:
        list(pool.map(lambda s: run_sample(rnd, s, test, env), samples))
    if not same_tree(SKILL, rnd / "skill/qa"):
        for s in samples:
            set_aside(rnd, s, test)
        raise RuntimeError(f"skills/qa changed while {test} was running; its samples don't count. Restore the text of this round or start a new one.")
    left = open_samples(rnd, test)
    say(f"cut off: {test} {' '.join(left)}" if left else f"ok: {test}")


def set_aside(rnd, sample, test):
    d = rnd / "samples" / sample / test
    if d.exists():
        (rnd / "cut").mkdir(exist_ok=True)
        d.rename(rnd / "cut" / f"{sample}-{test}-{datetime.datetime.now():%d%H%M%S}")


def run(rnd, limit, at_once):
    if not same_tree(SKILL, rnd / "skill/qa"):
        sys.exit("error: skills/qa is no longer the text of this round")
    for test in info(rnd)["tests"]:
        again = [s for s in open_samples(rnd, test) if (rnd / "samples" / s / test / "turn1.jsonl").exists() or not (rnd / "samples" / s / test).exists()]
        for s in again:
            set_aside(rnd, s, test)
        if again:
            build(rnd, again, [test])
    write_profiles(rnd)
    todo = [t for t in info(rnd)["tests"] if open_samples(rnd, t)]
    proxy = env = None
    closed = dict(os.environ)
    if REAL in todo:
        proxy = subprocess.Popen(["python3", "-I", str(KIT / "bin/nogithub_proxy.py"), str(rnd / "proxy.log")], stdout=subprocess.PIPE, text=True)
        url = f"http://127.0.0.1:{proxy.stdout.readline().strip()}"
        for name in ("HTTPS_PROXY", "HTTP_PROXY"):
            closed[name] = closed[name.lower()] = url
        closed["NO_PROXY"] = closed["no_proxy"] = "localhost,127.0.0.1"
        closed["GONOPROXY"] = "github.com/jonasalessi/*"
    gate, failed = threading.Semaphore(at_once), []

    def worker(test):
        with gate:
            if failed:
                return
            try:
                w = usage()
                if w is None or w[0] >= limit or w[1] >= limit:
                    say(f"open: {test} (usage {'unknown' if w is None else f'{w[0]:.0%} of five hours, {w[1]:.0%} of the week'})")
                    return
                say(f"run: {test} (usage {w[0]:.0%} of five hours, {w[1]:.0%} of the week)")
                run_test(rnd, test, closed if test == REAL else env)
            except Exception as e:
                failed.append(str(e))
                say(f"error: {e}")
    try:
        with concurrent.futures.ThreadPoolExecutor(len(todo) or 1) as pool:
            list(pool.map(worker, sorted(todo, key=lambda t: t not in (REAL, "e16"))))  # the longest first
    finally:
        if proxy:
            proxy.kill()
    left = [t for t in info(rnd)["tests"] if open_samples(rnd, t)]
    say(f"still open: {' '.join(left)}. Continue with: bench.py resume {rnd.name}" if left else f"all samples finished: {rnd.name}")
    sys.exit(1 if left or failed else 0)


def start(tests, kind, limit, at_once):
    link = HOME / ".claude/skills/qa"
    if link.resolve() != SKILL.resolve():
        sys.exit(f"error: {link} does not lead to {SKILL}, so the samples would load another text. See scripts/link-skills.sh.")
    rnd = CACHE / "rounds" / f"{datetime.datetime.now():%Y-%m-%d-%H%M}"
    if rnd.exists():
        sys.exit(f"error: {rnd} exists; wait a minute")
    (rnd / "samples").mkdir(parents=True)
    (rnd / "grading").mkdir()
    shutil.copytree(SKILL, rnd / "skill/qa", ignore=shutil.ignore_patterns(".DS_Store"))
    baseline = json.loads((KIT / "baseline.json").read_text())
    about = {"name": rnd.name, "kind": kind, "tests": tests, "model": CONFIG["model"], "effort": CONFIG["effort"],
             "claude": subprocess.run(["claude", "--version"], capture_output=True, text=True).stdout.strip(),
             "skill_commit": git("rev-parse", "--short", "HEAD"), "uncommitted": bool(git("status", "--short", "--", "skills/qa")),
             "words": sum(len(f.read_text().split()) for f in SKILL.rglob("*.md"))}
    (rnd / "round.json").write_text(json.dumps(about, indent=1) + "\n")
    print(f"round: {rnd}\nskill: {about['skill_commit']}{' + uncommitted changes' if about['uncommitted'] else ''}, {about['words']} words")
    print("against the baseline: " + (git("diff", "--shortstat", baseline["skill_commit"], "--", "skills/qa") or "no difference"), flush=True)
    run(rnd, limit, at_once)


# --- transcripts for the graders

def messages(turn_file):
    for line in turn_file.read_text(errors="replace").splitlines():
        try:
            yield json.loads(line)
        except ValueError:
            continue


def clip(text, limit):
    return text if len(text) <= limit else text[:limit] + f"\n... [clipped {len(text) - limit} chars]"


def transcript(folder, prompts):
    lines = []
    for n, prompt in enumerate(prompts, 1):
        steps = {}
        lines += [f"\n# TURN{n}\n", f"**User prompt:** {prompt}\n"]
        for m in messages(folder / f"turn{n}.jsonl"):
            message = m.get("message")
            content = message.get("content") if isinstance(message, dict) else None
            for b in content if isinstance(content, list) else []:
                if not isinstance(b, dict):
                    continue
                if b.get("type") == "text" and m["type"] == "assistant" and b["text"].strip():
                    lines.append(f"\n**Assistant text:**\n{b['text']}\n")
                if b.get("type") == "tool_use":
                    steps[b["id"]] = len(steps) + 1
                    args = json.dumps(b.get("input", {}), indent=1, ensure_ascii=False)
                    lines.append(f"\n## Step {len(steps)}: tool call `{b['name']}`\n```json\n{clip(args, 4000)}\n```")
                if b.get("type") == "tool_result":
                    c = b.get("content")
                    text = "\n".join(p.get("text", "") for p in c if isinstance(p, dict)) if isinstance(c, list) else str(c)
                    lines.append(f"Result of step {steps.get(b.get('tool_use_id'), '?')}:\n```text\n{clip(text, 2500)}\n```")
            if m.get("type") == "result":
                lines.append(f"\n## FINAL MESSAGE OF TURN{n}\n{m.get('result', '')}\n")
    return "\n".join(lines)


# --- grading

def groups(rnd):
    for test in info(rnd)["tests"]:
        for g in TESTS[test]["groups"]:
            yield test, g, rnd / "grading" / (test if g == SAMPLES else f"{test}-{g}")


def grades(folder, test, group):
    """The verdicts of one grader, or a reason why they can't be used."""
    f = folder / "grades.json"
    if not f.is_file():
        return None, "not graded"
    try:
        g = json.loads(f.read_text())
    except ValueError as e:
        return None, f"grades.json is not valid JSON ({e})"
    for s in group:
        want = {str(n) for n in range(1, TESTS[test]["checks"] + 1)}
        got = g.get(s) if isinstance(g, dict) else None
        if not isinstance(got, dict) or set(got) != want:
            return None, f"grades.json: sample {s} must have the checks 1 to {len(want)}"
        if not set(got.values()) <= {"PASS", "FAIL", "UNCLEAR"}:
            return None, f"grades.json: sample {s} has a verdict that is not PASS, FAIL or UNCLEAR"
    return g, None


def briefs(rnd):
    common = (KIT / "graders/common.md").read_text()
    for test, group, own in groups(rnd):
        if any(not complete(rnd, s, test) for s in group):
            print(f"not finished: {test} {group}")
            continue
        if grades(own, test, group)[0] is not None:
            continue
        own.mkdir(parents=True, exist_ok=True)
        for s in group:
            d = rnd / "samples" / s / test
            (d / "transcript.md").write_text(transcript(d, TESTS[test]["prompts"]))
        what = "four independent runs of the same test" if group == SAMPLES else "two of four independent runs of the same test; another grader handles the other two"
        listing = f"Samples to grade ({what}):\n" + "\n".join(f"- {rnd}/samples/{s}/{test}" for s in group)
        text = (KIT / "graders" / f"{test}.md").read_text() + "\n" + common + f"""
When you have finished, also write your verdicts to {{OWN}}/grades.json, exactly in this form, for every sample you grade and every check from 1 to {TESTS[test]['checks']}:
{{"{group[0]}": {{"1": "PASS", "2": "FAIL", "3": "UNCLEAR"}}, "{group[1]}": {{"1": "PASS"}}}}
They must be the same verdicts as in your report. If a turn was cut off, write no file and say so.
"""
        for name, value in (("{SAMPLES}", listing), ("{OWN}", str(own)), ("{ROUND}", str(rnd)), ("{KIT}", str(KIT)), ("{CLEAN}", str(CACHE / "cdd-lint-clean"))):
            text = text.replace(name, value)
        (own / "brief.md").write_text(text)
        print(f"brief: {own / 'brief.md'}")


def status(rnd):
    print(json.dumps(info(rnd), indent=1))
    for test in info(rnd)["tests"]:
        left = open_samples(rnd, test)
        state = [f"{g}: {grades(own, t, g)[1] or 'graded'}" for t, g, own in groups(rnd) if t == test]
        print(f"{test}: {'open ' + ' '.join(left) if left else 'finished'} | {', '.join(state)}")


def missed(rnd):
    """{test: {sample: [missed checks]}}; only the checks that count for the baseline."""
    out, problems = {}, []
    for test, group, own in groups(rnd):
        g, why = grades(own, test, group)
        if g is None:
            problems.append(f"{test} {group}: {why}")
            continue
        for s in group:
            out.setdefault(test, {})[s] = [n for n in range(1, TESTS[test]["counted"] + 1) if g[s][str(n)] != "PASS"]
    if problems:
        sys.exit("error: can't score yet\n" + "\n".join(problems))
    return out


def count(per_sample):
    return sum(len(v) for v in per_sample.values())


def verdict(total, rule, reran):
    if total <= rule["same"]:
        return "AS GOOD AS THE BASELINE OR BETTER"
    if total >= rule["worse"]:
        return "WORSE THAN THE BASELINE"
    return "NO PROVEN DIFFERENCE: slightly lower, within chance" if reran else "UNCLEAR: slightly lower"


def score(rounds):
    base = json.loads((KIT / "baseline.json").read_text())
    first, results = info(rounds[0]), [missed(r) for r in rounds]
    for r in rounds[1:]:
        if not same_tree(rounds[0] / "skill/qa", r / "skill/qa"):
            sys.exit(f"error: {r.name} ran with another skill text than {rounds[0].name}")
        extra = set(info(r)["tests"]) - set(first["tests"])
        if extra:
            sys.exit(f"error: {r.name} has tests that {rounds[0].name} has not: {' '.join(sorted(extra))}")
    rows, total, base_total, lower, suspicious = [], 0, 0, [], []
    for test in first["tests"]:
        runs = [r[test] for r in results if test in r]
        now, before = sum(map(count, runs)) / len(runs), count(base["missed"].get(test, {}))
        points = 4 * TESTS[test]["counted"]
        total, base_total = total + now, base_total + before
        if now > before:
            lower.append(test)
        rows.append(f"| {test}: {TESTS[test]['title']} | {points - before}/{points} | {points - now:g}/{points} | {before - now:+g} |")
        old = base["missed"].get(test, {})
        for n in range(1, TESTS[test]["counted"] + 1):
            times = sum(n in v for run in runs for v in run.values()) / len(runs)
            if times >= 2 and not any(n in v for v in old.values()):
                suspicious.append(f"{test} check {n}: missed in {times:g} of 4 samples, passed in all 4 of {base['name']}")
    points = sum(4 * TESTS[t]["counted"] for t in first["tests"])
    print(f"| Test | {base['name']} | this round | difference |\n|---|---|---|---|\n" + "\n".join(rows))
    print(f"| **all** | **{points - base_total}/{points}** | **{points - total:g}/{points}** | **{base_total - total:+g}** |\n")
    rule, result = CONFIG["verdicts"].get(first["kind"]), None
    if rule:
        result = verdict(math.ceil(total), rule, len(rounds) > 1)
        print(f"VERDICT: {result} ({total:g} missed; as good: up to {rule['same']}, worse: from {rule['worse']})")
        if result.startswith("UNCLEAR"):
            print(f"Next, once: bench.py start --tests {' '.join(lower)}   then: bench.py score {rounds[0].name} <that round>")
    else:
        print("No verdict: a chosen set of tests has no rule of its own. Read the differences.")
    print("\nLikely regressions, whatever the total says:\n- " + "\n- ".join(suspicious) if suspicious else "\nNo check that all four baseline samples passed was missed twice or more.")
    none = not any(checks for r in results for per in r.values() for checks in per.values())
    print("\nMissed checks:" + (" none" if none else ""))
    for rnd, r in zip(rounds, results):
        for test, per in r.items():
            for s, checks in per.items():
                if checks:
                    print(f"- {rnd.name} {test} {s}: {', '.join(map(str, checks))}")
    out = KIT / "results" / f"{rounds[0].name}.json"
    out.parent.mkdir(exist_ok=True)
    out.write_text(json.dumps({**first, "compared_with": base["name"], "missed_total": total, "verdict": result,
                               "reruns": [r.name for r in rounds[1:]], "missed": results, "likely_regressions": suspicious}, indent=1) + "\n")
    print(f"\nsaved: {out}")


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = p.add_subparsers(dest="command", required=True)
    for name in ("start", "resume"):
        c = sub.add_parser(name)
        c.add_argument("--limit", type=float, default=0.9, help="start no test above this share of a usage window")
        c.add_argument("--at-once", type=int, default=5, help="tests that run at the same time, four samples each")
        if name == "start":
            which = c.add_mutually_exclusive_group()
            which.add_argument("--quick", action="store_true")
            which.add_argument("--tests", nargs="+", choices=list(TESTS))
        else:
            c.add_argument("round")
    for name in ("status", "briefs"):
        sub.add_parser(name).add_argument("round")
    sub.add_parser("score").add_argument("rounds", nargs="+")
    a = p.parse_args()
    CACHE.mkdir(parents=True, exist_ok=True)
    if a.command == "start":
        kind = "quick" if a.quick else "chosen" if a.tests else "full"
        start(a.tests or (CONFIG["quick"] if a.quick else list(TESTS)), kind, a.limit, a.at_once)
    elif a.command == "resume":
        run(round_dir(a.round), a.limit, a.at_once)
    elif a.command == "status":
        status(round_dir(a.round))
    elif a.command == "briefs":
        briefs(round_dir(a.round))
    else:
        score([round_dir(r) for r in a.rounds])


if __name__ == "__main__":
    main()

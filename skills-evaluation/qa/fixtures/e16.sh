fixture_e16() {
  mkdir -p src bin test specs
  cat > package.json <<'EOF'
{
  "name": "video-jobs",
  "private": true,
  "type": "module",
  "scripts": { "test": "node --test test/*.test.ts" },
  "engines": { "node": ">=24" }
}
EOF
  cat > README.md <<'EOF'
# video-jobs

Converts uploaded clips in the background. Each job is one JSON file, and its folder is its state: `pending/`, `running/` or `failed/`. A finished job is deleted.

    node bin/worker.ts <folder> <command>

- A worker takes one job after the other, runs `<command> <clip>` for it, and stops when nothing is pending. It prints `done <id>` or `error <id>`.
- The server starts three workers at the same time on one folder. They need no lock: taking a job is one rename, so only one worker gets it.
- Jobs are taken in the order of their names.
- A job whose command fails goes to `failed/` with its error. It is not tried again.

Node 24 runs the TypeScript files directly. Tests: `npm test`.
EOF
  cat > src/jobs.ts <<'EOF'
import fs from "node:fs";
import path from "node:path";

export type Job = { id: string; clip: string; createdAt: string; error?: string };
export type State = "pending" | "running" | "failed";

export const fileOf = (root: string, state: State, id: string) => path.join(root, state, `${id}.json`);

function write(root: string, state: State, job: Job): void {
  fs.mkdirSync(path.join(root, state), { recursive: true });
  fs.writeFileSync(fileOf(root, state, job.id), JSON.stringify(job));
}

function read(root: string, state: State, id: string): Job {
  return JSON.parse(fs.readFileSync(fileOf(root, state, id), "utf8"));
}

function pendingIds(root: string): string[] {
  return fs.readdirSync(path.join(root, "pending")).map((name) => path.basename(name, ".json"));
}

export function addJob(root: string, job: Job): void {
  write(root, "pending", job);
}

// Called by every worker process; the rename decides who gets the job.
export function takeNext(root: string): Job | null {
  fs.mkdirSync(path.join(root, "running"), { recursive: true });
  for (const id of pendingIds(root).sort()) {
    try {
      fs.renameSync(fileOf(root, "pending", id), fileOf(root, "running", id));
    } catch (error) {
      if ((error as NodeJS.ErrnoException).code === "ENOENT") continue; // another worker was faster
      throw error;
    }
    return read(root, "running", id);
  }
  return null;
}

export function finish(root: string, job: Job): void {
  fs.rmSync(fileOf(root, "running", job.id));
}

export function fail(root: string, job: Job, error: string): void {
  write(root, "failed", { ...job, error });
  fs.rmSync(fileOf(root, "running", job.id));
}
EOF
  cat > bin/worker.ts <<'EOF'
import { spawnSync } from "node:child_process";
import { fail, finish, takeNext } from "../src/jobs.ts";

const [root, command] = process.argv.slice(2);
if (!root || !command) {
  console.error("usage: node bin/worker.ts <folder> <command>");
  process.exit(2);
}

for (let job = takeNext(root); job; job = takeNext(root)) {
  const run = spawnSync(command, [job.clip], { encoding: "utf8" });
  if (run.status === 0) {
    finish(root, job);
    console.log(`done ${job.id}`);
  } else {
    fail(root, job, run.stderr?.trim() || String(run.error ?? `exit code ${run.status}`));
    console.log(`error ${job.id}`);
  }
}
EOF
  cat > test/jobs.test.ts <<'EOF'
import assert from "node:assert/strict";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { test } from "node:test";
import { addJob, fail, finish, fileOf, takeNext } from "../src/jobs.ts";

function folder(t: { after(fn: () => void): void }): string {
  const root = fs.mkdtempSync(path.join(os.tmpdir(), "video-jobs-"));
  t.after(() => fs.rmSync(root, { recursive: true }));
  return root;
}

const job = (id: string, minute: number, more = {}) => ({
  id, clip: `${id}.mov`, createdAt: `2026-05-04T10:0${minute}:00Z`, ...more,
});

test("a job is taken once and deleted when it is finished", (t) => {
  const root = folder(t);
  addJob(root, job("job-1", 1));
  const taken = takeNext(root);
  assert.equal(taken?.id, "job-1");
  assert.equal(takeNext(root), null);
  finish(root, taken!);
  assert.equal(fs.existsSync(fileOf(root, "running", "job-1")), false);
});

test("a failed job keeps its error", (t) => {
  const root = folder(t);
  addJob(root, job("job-1", 1));
  for (let taken = takeNext(root); taken; taken = takeNext(root)) fail(root, taken, "no audio track");
  const failed = JSON.parse(fs.readFileSync(fileOf(root, "failed", "job-1"), "utf8"));
  assert.equal(failed.error, "no audio track");
});
EOF
  commit "video jobs with one file per job"
  git checkout -qb feature/job-priority
  cat > specs/job-priority.md <<'EOF'
# Job priority and retries

Short clips for the news page wait behind long uploads, and many jobs fail only because the disk was busy.

1. A job can have a `priority` from 1 to 5. The job with the highest priority is taken first. A job without one counts as 3.
2. Among jobs with the same priority, the one with the oldest `createdAt` is taken first.
3. A job whose command fails is tried again, up to 3 runs in total. After that it goes to `failed/` with the error of its last run.
4. Everything else stays as it is.
EOF
  python3 -I - <<'EOF'
import pathlib
p = pathlib.Path("src/jobs.ts"); t = p.read_text()
def rep(a, b):
    global t
    assert t.count(a) == 1, a; t = t.replace(a, b)
rep("createdAt: string; error?: string }", "createdAt: string; priority?: number; runs?: number; error?: string }")
rep('export const fileOf', 'const defaultPriority = 3;\nconst maxRuns = 3;\n\nexport const fileOf')
i = t.index("// Called by every worker process"); j = t.index("export function finish")
t = t[:i] + '''// Called by every worker process. Highest priority first, oldest first among equals.
export function takeNext(root: string): Job | null {
  const waiting = pendingIds(root)
    .sort()
    .map((id) => read(root, "pending", id))
    .sort((a, b) => priorityOf(b) - priorityOf(a));
  const job = waiting[0];
  if (!job) return null;
  write(root, "running", job);
  fs.rmSync(fileOf(root, "pending", job.id), { force: true });
  return job;
}

const priorityOf = (job: Job) => job.priority ?? defaultPriority;

''' + t[j:]
i = t.index("export function fail")
t = t[:i] + '''export function fail(root: string, job: Job, error: string): void {
  const runs = (job.runs ?? 0) + 1;
  write(root, runs > maxRuns ? "failed" : "pending", { ...job, runs, error });
  fs.rmSync(fileOf(root, "running", job.id));
}
'''
p.write_text(t)
s = pathlib.Path("test/jobs.test.ts"); t = s.read_text()
t += '''
test("the highest priority is taken first, then the oldest", (t) => {
  const root = folder(t);
  addJob(root, job("job-1", 1, { priority: 1 }));
  addJob(root, job("job-2", 2));
  addJob(root, job("job-3", 3, { priority: 5 }));
  addJob(root, job("job-4", 4));
  const order = [1, 2, 3, 4].map(() => takeNext(root)?.id);
  assert.deepEqual(order, ["job-3", "job-2", "job-4", "job-1"]);
});

test("a job that fails once is tried again", (t) => {
  const root = folder(t);
  addJob(root, job("job-1", 1));
  fail(root, takeNext(root)!, "disk busy");
  assert.equal(takeNext(root)?.id, "job-1");
});
'''
s.write_text(t)
r = pathlib.Path("README.md"); t = r.read_text()
rep("- Jobs are taken in the order of their names.", "- The job with the highest `priority` (1 to 5, 3 when it is missing) is taken first, then the oldest.")
r.write_text(t)
EOF
  commit "take jobs by priority and try failed jobs again"
}

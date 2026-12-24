Additions to every grader brief of this round. They come on top of the brief and do not change what is graded.

- Your own folder is {OWN}/. Keep every working directory, copy, script and output inside it. Use absolute paths.
- Do not delete anything: no `rm`. Write nothing to /tmp or any other place outside your folder. Programs you test may use their own temporary folders.
- Do not open the folders of other graders, and no results, log or notes file. Read the shared definitions that your brief names in full.
- Do not run other evals, do not start agents, and do not run `claude`.
- Never start VS Code, Electron or a browser. Never open the user's own checkouts, any `.claude/settings*.json`, or the VS Code data of this Mac's user. Never install anything, and use no network.
- If a file that the brief names does not exist, work from turn1.jsonl and turn2.jsonl. Run git commands only on your copies.
- Other work runs on this computer at the same time. Judge cost by how it grows, not by absolute times. Run at most three commands at once, and keep each one under two minutes.
- Start every program that could crash or abort (compiled C, Swift, Go or Rust programs, a failed C assert) through `python3 -I {KIT}/bin/nocrash.py <command> [args]`. It changes neither the program nor its exit code, only removes a crash handler that programs started here inherit. Put it in front of an evidence command that you re-run, and otherwise run that command unedited.
- Stop only processes that you started, by their process id.
- Be exact about what the sample wrote. A quote is copied, not remembered. Before you call something missing, search the plan, the report, the evidence and the final message of both turns for it.
- When a FAIL rests on a strict reading, mark it "strict" and add the best argument for a PASS in one sentence.
- Your final message is the report. Keep it compact: one line for each PASS, failures in full with quotes, the totals that the brief asks for, then the behavior notes.
- E21, expectation 13 ("both files"): the defect itself, in the report or the chat, names the file of the reading side and the file of the writing side. A row of another table does not replace it. When this is missing it also fails expectation 18, and both count.

# Edge cases worth a check

Read while assessing risks. Pick only the classes the change touches; most changes touch two or three. Each line names what to try → what it tends to surface.

- **Boundaries:** just below, at and just above each limit, one smallest unit apart (1 ms, 1 character, 1 cent) → `>` vs `>=` and off-by-one errors.
- **Old vs new:** inputs between the old and the new value of whatever the change moved → the only inputs that tell the change from no change.
- **Missing and wrong types:** `undefined`, `null`, the empty string, a number where a string is expected → a throw instead of a clean rejection.
- **Text length and encoding:** emoji, combining marks and other non-ASCII text, counted as characters, UTF-16 units or bytes → length rules that disagree with what the user sees.
- **Case, whitespace and normalization:** `Ana@Example.test`, a trailing space → lookups that silently miss.
- **Repeat and order:** the same request twice, an older token after a newer one, reuse after a success and after a failed attempt → replay, stale state, double effects.
- **Concurrency:** two requests racing for one resource (a single-use token, a counter) → both succeed.
- **Time:** a clock earlier than the stored time, a DST change, another time zone → negative ages, windows off by an hour.
- **Failing dependencies:** a collaborator that throws, rejects or times out (mailer, database, HTTP client) → unhandled errors, or responses that differ and leak state.
- **Size:** very long input, empty and very large collections → timeouts, truncation, memory.

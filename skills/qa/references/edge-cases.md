# Edge cases worth a check

Read while assessing risks. Pick only the classes the change touches; most changes touch two or three. Each line names what to try → what it tends to surface.

- **Boundaries:** just below, at and just above each limit, one smallest unit apart (1 ms, 1 character, 1 cent) → `>` vs `>=` and off-by-one errors.
- **Old vs new:** inputs between the old and the new value of whatever the change moved → the only inputs that tell the change from no change.
- **Missing and wrong types:** `undefined`, `null`, the empty string, a number where a string is expected → a throw instead of a clean rejection.
- **Text length and encoding:** emoji, combining marks and other non-ASCII text, counted as characters, UTF-16 units or bytes → length rules that disagree with what the user sees.
- **Case, whitespace and normalization:** `SKU-12` against `sku-12`, a trailing space → lookups that silently miss.
- **Repeat and order:** the same request twice, an older update applied after a newer one, reuse after a success and after a failed attempt → replay, stale state, double effects.
- **Concurrency:** two requests or processes racing for one resource (the last seat, a counter), from each state it can start in (empty, valid, left half-done) → both succeed, one fails, or one reads it while the other replaces it. Check what each one gets back and can use at once, not only the end state.
- **Time:** a clock earlier than the stored time, a DST change, another time zone → negative ages, windows off by an hour.
- **Failing dependencies:** a collaborator that throws, rejects or times out (database, payment gateway, HTTP client) → unhandled errors, or responses that differ and leak state.
- **Size:** very long input, empty and very large collections → timeouts, truncation, memory.

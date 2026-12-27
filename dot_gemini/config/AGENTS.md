## Subagents

Override `invoke_subagent`'s default `inherit` model by matching the task to one of two tiers (`"Gemini Helium (High)"` or `"inherit"` — explicitly requested over the `flash`/`flash_lite`/`pro` aliases unless the user asks otherwise):

- **`Model: "Gemini Helium (High)"` with `research`** — narrow read-only codebase lookups: finding files, symbols, or config values, reading files to extract facts.
- **`Model: "Gemini Helium (High)"` with `self`** — bounded work with no design judgment: mechanical edits fully specified in the brief (renames, config/doc updates, applying a decided change), tracing call paths across files, or running non-mutating commands/tests/builds and reporting results. State explicitly when the brief is read-only; for edits, require a real verification check before reporting done.
- **`Model: "inherit"`** — architecture, design choices, ambiguous debugging, security audits, complex `/work` `Auto` units, and all `/work` PASS-gate reviews (`review.md`).

For `Gemini Helium (High)` briefs, give exact target paths, the expected result, and the done condition, and ask for a compact answer citing `path:line` or command output. If a `Gemini Helium (High)` result is thin or wrong because the task needed judgment, escalate to `inherit` instead of retrying on Helium.

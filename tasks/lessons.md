- PR descriptions CAN be edited via the GitHub REST PATCH /pulls/{n} with the session token; earlier runs wrongly fell back to comments.
- 2026-12-04: Published-agent preview (--api-name) keeps Markdown links/bold; only the authoring-bundle preview strips them. Use the published preview to inspect link markup.
- 2026-12-04: stagecheck.sh needs <session>/.cache to exist; mkdir -p it before the window.
- 2026-12-04: Router before_reasoning runs again on a re-entry hand-back; any per-turn state logic (confirm windows, counters) must be gated on reentry_now == False or it fires twice.
- 2026-12-04: When re-arming a one-message window (case_awaiting), the "window passed" logic must exclude the re-armed case, or both happen in the same turn.
- 2026-12-04: Count expiry tests turn by turn before running a live Confirm; a one-off count created an extra synthetic Case.

- 2026-12-07: `sf project deploy validate` rejects --test-level NoTestRun; use RunLocalTests then `deploy quick --job-id`. Text a Flow returns can be echoed verbatim by the agent model in its own replies, so a misleading Flow sentence can appear even where the script never says it.

- Runbook expected values for numbered picks must reference "row N of the table shown", never a fixed record number: test records created during validation reorder lists.
- Flow access via a permission set's per-Flow grant does not let a user without Run Flows/Manage Flow start the Flow from an agent unless the Flow has "restrict access to enabled profiles or permission sets" on. Apex tests do not enforce Flow access while that option is off, so they cannot reproduce it; with it on they do (NoAccessException). Turning it on also locks out admins who lack the grant.

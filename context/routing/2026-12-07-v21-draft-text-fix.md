## Summary

`SUB_Case_Draft_Validate` ended both Case draft texts with "Reply Confirm to create this Case, or Cancel to stop. Any other reply cancels it." Since v21 that last sentence is false: an unrelated question puts the draft on hold, and a bare "yes" asks again. The sentence was also repeated by the model in v21's reply to "yes" (trace h1_E, 2026-12-04), although the agent script never contains it.

Approved wording (Nagaruri Johnson, 2026-12-07, "Neutral now"): **"Reply Confirm to create this Case, or Cancel to stop. Nothing is saved until you reply Confirm."** It is true for both v16 (Active) and v21 (Inactive), which share this Flow. v21 explains the hold itself when it happens.

## Change

| Item | Before | After |
|---|---|---|
| Flow | `SUB_Case_Draft_Validate` v4 Active | v5 Active; v4 Obsolete and kept as rollback |
| `textT_DraftSummary` (Contact Case), last line | "…or Cancel to stop. Any other reply cancels it." | "…or Cancel to stop. Nothing is saved until you reply Confirm." |
| `textT_DraftSummaryAccount` (Account-only Case), last line | same | same |
| Anything else | — | Unchanged. The Flow pulled back from the org after deploy differs from v4 in exactly these 2 lines (`diff`) |

Not changed: validation logic, draft token, access checks, the Case-create Flow, the agent script, agent versions, permissions, Apex.

Deploy: check-only validation `0AfjV00000747zmSAA` (1 component, RunLocalTests 121/121, 0 errors), quick deploy `0AfjV00000749FBSAY` (1 component). The Flow description was left as it was, because only display text was approved.

Rollback of the text: reactivate `SUB_Case_Draft_Validate` v4 (Setup → Flows → version 4 → Activate). It does not affect any agent version.

## Results (2026-12-07, live preview with the real Flows, as admin)

| # | Conversation | Result |
|---|---|---|
| ft_A | v21: draft → GPA question (Knowledge answer) → continue (draft re-checked and shown) → Confirm → Confirm again | PASS: **Case 00001041** created for Stella Pavlova; the second Confirm created nothing |
| ft_B | v21: draft → GPA → stale Confirm (on hold, nothing created) → continue → Cancel → continue ("no draft on hold") | PASS |
| ft_C | v21: draft → "yes" → "ok" (both ask for Confirm or Cancel) → Cancel → Confirm (nothing) | PASS |
| ft_D | v21: expiry, draft → 6 unrelated messages → continue ("expired") → Confirm (nothing) | PASS |
| ft_D2 | v21: draft → 5 unrelated messages → continue (draft shown) → Cancel | PASS |
| ft_E | v21: Account-only draft (second template) → Cancel → Confirm (nothing) | PASS |
| ft_v16 | v16 (published, Active): draft → Cancel | PASS |
| Text | Raw traces of all 7 conversations | PASS: new sentence present in every draft, "Any other reply cancels it" in none (v16 included) |
| Data | Org check after the runs | PASS: only Case 00001041 created; 0 Contact, Account or Opportunity changes; Cases 00001033–00001040 present |
| Versions | BotVersion | PASS: v16 Active; v17–v21 Inactive |

Traces: `traces-v21-flowtext/`.

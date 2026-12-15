#!/bin/bash
# READ-ONLY. Session and message checks for the Phase B window (added 2026-12-14; message-level rewrite and the
# pre-grant PROBE checkpoint the same day).
# Usage:
#   ./27_session_check.sh <since UTC> <version> PROBE    MANDATORY before the Knowledge grant, on v21 and then on v24:
#        the tester signs in fresh, opens a NEW conversation and types exactly the probe (default "find Stella
#        Pavlova"; override with PROBE_TEXT). Passes only with: a direct sign-in since <since>; the probe recorded on
#        the given version; an exactly matching InputMessage that is the conversation's first message; its own
#        EngagedSession event (WasSessionEngaged is a diagnostic warning only); a live trace flag (required on v24, REQUIRE_TRACE=0/1
#        overrides). Verdict MESSAGE VERIFIED (exit 0, writes $STATE/checkpoint_v<version>.ok) / MESSAGE NOT
#        VERIFIED (exit 3: no sign-in, wrong version, welcome only, prompt missing or not exact, no EngagedSession event, no
#        trace) / REUSED CONVERSATION (exit 4). 20_grant_knowledge.sh refuses to run without both .ok files.
#   ./27_session_check.sh <since UTC> [version]          before typing (C0, or after each New conversation click):
#        the newest conversation on the version opened since <since> must be FRESH: Welcome shown, no message,
#        not engaged. Verdict NEW SESSION (exit 0) / SESSION ALREADY USED, NO NEW CONVERSATION, NOT READY (exit 3).
#        A Welcome alone does not prove that typed messages are recorded: that is what PROBE is for.
#   ./27_session_check.sh <click UTC> [version] <test>   after the tester typed <test> (e.g. B4): proves from the agent
#        event log that the prompt is the FIRST message of its own conversation, chained to that conversation's own
#        EngagedSession event, after its own Welcome, in a conversation opened at/after the click.
#        Verdict INDEPENDENT SESSION (exit 0) / REUSED SESSION (exit 4) / PROMPT NOT FOUND (exit 3, names any
#        welcome-only conversations).
#   Any verdict: a different user named on the version = STOP AND REVIEW (exit 3). Session existence alone never
#   passes. ConversationDefinitionEventLog.User is never required (MAX leaves it empty on most rows).
# Past window: UNTIL=<UTC> bounds conversations and events. Offline re-grade of a saved evidence folder (no org queries): EVIDENCE_DIR=<folder> ./27_session_check.sh ...
# Evidence is written to $STATE/session_check/ (sessions.json, events.json, logins.json, trace.json, meta.json).
. "$(dirname "$0")/common.sh"
SINCE=${1:?pass the click or sign-in time in UTC}; VER=${2:-$CANDIDATE}; TEST=${3:-}
case "$VER" in [AB]*|PROBE) TEST=$VER; VER=$CANDIDATE;; esac   # allow: 27_session_check.sh <since> B4 | PROBE
if [ -n "${EVIDENCE_DIR:-}" ]; then D=$EVIDENCE_DIR; echo "OFFLINE: grading saved evidence in $D (no org queries)"
else
  D="$STATE/session_check"; mkdir -p "$D"; rm -f "$D/trace.json"
  VID=$(vid "$VER"); [ -n "$VID" ] || { echo "STOP: v$VER not found"; exit 2; }
  echo "Active versions now: $(active_versions)   (checking v$VER $VID since $SINCE${TEST:+, $TEST})"
  q "SELECT LoginTime,LoginType,Application,Status FROM LoginHistory WHERE UserId='$RUSER_ID' AND LoginTime>=$SINCE${UNTIL:+ AND LoginTime<=$UNTIL} ORDER BY LoginTime" > "$D/logins.json"
  collect_conv "$D" "$SINCE"
  LA=0; [ "$TEST" = PROBE ] && { collect_trace "$D" "$SINCE"; LA=$(loginas_count "$SINCE"); }
  printf '{"vc":"%s","candidate":"%s","candidate_default":"%s","ruser15":"%s","probe":"%s","require_trace":"%s","loginas":"%s"}\n' \
    "$VID" "$VER" "$CANDIDATE" "${RUSER_ID:0:15}" "${PROBE_TEXT:-}" "${REQUIRE_TRACE:-}" "$LA" > "$D/meta.json"
fi
if [ "$TEST" = PROBE ]; then
  python3 "$KIT/evidence_lib.py" checkpoint "$D" "$SINCE"; RC=$?
  if [ $RC = 0 ] && [ -z "${EVIDENCE_DIR:-}" ] && [ -z "${UNTIL:-}" ]; then
    printf 'version=%s\nsince=%s\nverified_utc=%s\n' "$VER" "$SINCE" "$(now)" > "$STATE/checkpoint_v$VER.ok"
    echo "Recorded $STATE/checkpoint_v$VER.ok"
  fi
  exit $RC
fi
python3 "$KIT/evidence_lib.py" session "$D" "$SINCE" "$TEST"

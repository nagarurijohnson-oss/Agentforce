#!/bin/bash
# READ-ONLY. C0 and per-test session check for the Phase B window (added 2026-12-14, message-level rewrite same day).
# Usage:
#   ./27_session_check.sh <since UTC> [version]          before typing (C0, or after each New conversation click):
#        the newest conversation on the version opened since <since> must be FRESH: Welcome shown, no message,
#        not engaged. Verdict NEW SESSION (exit 0) / SESSION ALREADY USED, NO NEW CONVERSATION, NOT READY (exit 3).
#   ./27_session_check.sh <click UTC> [version] <test>   after the tester typed <test> (e.g. B4): proves from the agent
#        event log that the prompt is the FIRST message of its own conversation, chained to that conversation's own
#        EngagedSession event, after its own Welcome, in a conversation opened at/after the click.
#        Verdict INDEPENDENT SESSION (exit 0) / REUSED SESSION (exit 4) / PROMPT NOT FOUND (exit 3).
#   Any verdict: another user on the version = STOP AND REVIEW (exit 3). Session existence alone never passes.
# Past window: UNTIL=<UTC> bounds conversations and events. Offline re-grade of a saved evidence folder (no org queries): EVIDENCE_DIR=<folder> ./27_session_check.sh ...
# Evidence is written to $STATE/session_check/ (sessions.json, events.json, logins.json, meta.json).
. "$(dirname "$0")/common.sh"
SINCE=${1:?pass the click or sign-in time in UTC}; VER=${2:-$CANDIDATE}; TEST=${3:-}
case "$VER" in [AB]*) TEST=$VER; VER=$CANDIDATE;; esac   # allow: 27_session_check.sh <since> B4
if [ -n "${EVIDENCE_DIR:-}" ]; then D=$EVIDENCE_DIR; echo "OFFLINE: grading saved evidence in $D (no org queries)"
else
  D="$STATE/session_check"; mkdir -p "$D"
  VID=$(vid "$VER"); [ -n "$VID" ] || { echo "STOP: v$VER not found"; exit 2; }
  echo "Active versions now: $(active_versions)   (checking v$VER $VID since $SINCE${TEST:+, test $TEST})"
  q "SELECT LoginTime,LoginType,Application,Status FROM LoginHistory WHERE UserId='$RUSER_ID' AND LoginTime>=$SINCE${UNTIL:+ AND LoginTime<=$UNTIL} ORDER BY LoginTime" > "$D/logins.json"
  collect_conv "$D" "$SINCE"
  printf '{"vc":"%s","candidate":"%s","ruser15":"%s"}\n' "$VID" "$VER" "${RUSER_ID:0:15}" > "$D/meta.json"
fi
python3 "$KIT/evidence_lib.py" session "$D" "$SINCE" "$TEST"

#!/usr/bin/env python3
"""Copy a saved evidence folder and apply named edits, for the offline checkpoint regression cases (added 2026-12-14).
Usage: mutate.py <src> <dst> op [op ...]
  flag=true|false          WasSessionEngaged on every session row
  nouser                   empty ConversationDefinitionEventLog.User on every event
  user=<15-char id>        name this user on every event of every conversation
  prompt=<text>            replace the text of every InputMessage
  nologin                  no LoginHistory rows
  loginas=<n>              meta Login As count
  noengaged                drop every EngagedSession event
  earlier                  add an InputMessage 5 s before the first one, in the same conversation (reuse)
  version=<BotVersion Id>  move every conversation to this version
  expect=<ver>:<BotVersion Id>  meta: the version the checkpoint expects
  trace=<Id>,<start>,<end> write trace.json with one flag
  strip=<file>             delete a file from the copy
"""
import json, os, shutil, sys
src, dst, ops = sys.argv[1], sys.argv[2], sys.argv[3:]
shutil.rmtree(dst, ignore_errors=True); shutil.copytree(src, dst)
J = lambda f: json.load(open(os.path.join(dst, f)))
def W(f, d): json.dump(d, open(os.path.join(dst, f), 'w'), indent=1)
S, E, M = J('sessions.json'), J('events.json'), J('meta.json')
sr, er = S['result']['records'], E['result']['records']
for op in ops:
    k, _, v = op.partition('=')
    if k == 'flag':
        for r in sr: r['WasSessionEngaged'] = (v == 'true')
    elif k == 'nouser':
        for r in er: r['User'] = None
    elif k == 'user':
        for r in er: r['User'] = v
    elif k == 'prompt':
        for r in er:
            if r['LogType'] == 'InputMessage': r['EventLabel'] = f"User response: '{v}'"
    elif k == 'nologin':
        L = J('logins.json'); L['result']['records'] = []; L['result']['totalSize'] = 0; W('logins.json', L)
    elif k == 'loginas':
        M['loginas'] = v
    elif k == 'noengaged':
        er[:] = [r for r in er if r['LogType'] != 'EngagedSession']
    elif k == 'earlier':
        m = min((r for r in er if r['LogType'] == 'InputMessage'), key=lambda r: r['EventDateTime'])
        x = dict(m); t = m['EventDateTime']
        x['EventDateTime'] = t[:17] + '%02d' % (int(t[17:19]) - 5) + t[19:]
        x['EventLabel'] = "User response: 'hello'"; x['EventUuid'] = 'mutate-earlier'; x['PreviousEventLogUuid'] = None
        x['ConversationTurn'] = 'mutate-earlier-turn'; er.append(x)
    elif k == 'version':
        for r in sr: r['ConversationDefinitionId'] = v
        for r in er: r['ConversationDefinitionId'] = v
    elif k == 'expect':
        M['candidate'], M['vc'] = v.split(':')
    elif k == 'trace':
        i, a, b = v.split(',')
        W('trace.json', {'status': 0, 'result': {'records': [{'Id': i, 'StartDate': a, 'ExpirationDate': b}], 'totalSize': 1, 'done': True}})
    elif k == 'strip':
        os.remove(os.path.join(dst, v))
    else:
        sys.exit(f"unknown op {op}")
W('sessions.json', S); W('events.json', E); W('meta.json', M)

#!/usr/bin/env python3
# i18n-has.py "English text" […]: says whether each text is a key of en.json, or matches a %n template the way the
# launcher matches it (so a sentence built in JavaScript would be translated), and which one.
import json, re, sys, os
d = json.load(open(os.path.join(os.path.dirname(__file__), "..", "rmshell", "qml", "i18n", "en.json")))
keys = [k for k in d if not k.startswith("_")]
tmpl = sorted([k for k in keys if re.search(r'%[1-9]', k)], key=len, reverse=True)
def pat(k):
    parts = re.split(r'%[1-9]', k)
    return re.compile("^" + "(.+?)".join(re.escape(p) for p in parts) + "$", re.S)
pats = [(k, pat(k)) for k in tmpl]
for s in sys.argv[1:]:
    if s in d: print("KEY      ", json.dumps(s)); continue
    hit = next((k for k, p in pats if p.match(s)), None)
    print(("TEMPLATE  " + json.dumps(hit) + " <- ") if hit else "MISSING   ", json.dumps(s))

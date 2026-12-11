#!/usr/bin/env python3
# i18n-audit.py [files…]: list string literals in QML that look like visible English text but aren't in root.t(…)
# or a `// t:` comment, as file:line: "text". A rough net for review, not every hit is UI text.
import re, sys, os, glob
QML = os.path.join(os.path.dirname(__file__), "..", "rmshell", "qml")
files = sys.argv[1:] or sorted(glob.glob(QML + "/*.qml") + glob.glob(QML + "/themes/*/*.qml"))
lit = re.compile(r'"((?:[^"\\\n]|\\.)*)"|\'((?:[^\'\\\n]|\\.)*)\'')
skip_line = re.compile(r'^\s*(import |//|\*)|console\.|font\.family|\bsource:|\.indexOf\(|===|!==|==|setting\(|setSetting\(|\bgo\(|"app:|Qt\.resolvedUrl|\.json|https?:')
for f in files:
    rel = os.path.relpath(f, QML)
    for n, line in enumerate(open(f, encoding="utf8"), 1):
        if skip_line.search(line) and "text:" not in line and "label:" not in line: continue
        code = line.split("//")[0] if "://" not in line else line
        for m in lit.finditer(code):
            s = m.group(1) if m.group(1) is not None else m.group(2)
            if not re.search(r'[A-Za-z]{3}', s) or not re.search(r'[a-z]', s + "x") : continue
            if re.fullmatch(r'[\w.#/:-]+', s) and not re.search(r'[A-Z][a-z]+', s): continue   # ids, paths, keys
            if re.fullmatch(r'#[0-9a-fA-F]{3,8}', s): continue
            before = code[:m.start()]
            if re.search(r'root\.t\(\s*$', before) or re.search(r'i18n\.t\(\s*$', before): continue
            if re.search(r'\b(font\.family|color|source|id|objectName|state|name)\s*:\s*$', before): continue
            print(f'{rel}:{n}: {s[:120]}')

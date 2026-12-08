#!/bin/sh
# Builds the offline English dictionary used by the Books reader ("Look up" a word).
#
# Source: Princeton WordNet 3.1 (WordNet licence, free to use and redistribute with the copyright notice;
# see docs/CREDITS.md). Output: rmshell/qml/dict/<xy>.json, one small file per two leading letters.
# Each file maps a headword to its senses, [[part of speech, definition, [examples]], ...], or to a
# base form when the word is an irregular inflection ("ran": "run"). Regular inflections (plurals,
# -ed, -ing, -er, -est) are handled at lookup time by rmshell/qml/DictLib.js.
# Run from the repo root:   sh scripts/build-dictionary.sh
set -eu
ROOT=$(cd "$(dirname "$0")/.." && pwd)
OUT="$ROOT/rmshell/qml/dict"
WORK=$(mktemp -d "${TMPDIR:-/tmp}/wn31.XXXXXX")
trap 'rm -rf "$WORK"' EXIT
curl -sSL --max-time 300 -o "$WORK/wn31.tar.gz" https://wordnetcode.princeton.edu/wn3.1.dict.tar.gz
mkdir "$WORK/src"
tar xzf "$WORK/wn31.tar.gz" -C "$WORK/src"

python3 -I - "$WORK/src/dict" "$OUT" <<'PY'
import json, os, re, sys, glob, shutil

dict_dir, out_dir = sys.argv[1], sys.argv[2]
POS = {"n": "n", "v": "v", "a": "adj", "s": "adj", "r": "adv"}
MAX_EX = 1
MAX_EX_SENSES = 3
VALID = re.compile(r"^[a-z][a-z' .-]*$")

def read_data(ext):
    """offset -> (ss_type, [words], gloss) for one data.<pos> file."""
    out = {}
    for line in open(os.path.join(dict_dir, "data." + ext), encoding="utf-8", errors="replace"):
        if line.startswith("  "):
            continue
        head, _, gloss = line.partition(" | ")
        f = head.split()
        wc = int(f[3], 16)
        words = [f[4 + 2 * i] for i in range(wc)]
        out[f[0]] = (f[2], words, gloss.strip())
    return out

def clean_word(w):
    w = re.sub(r"\((a|p|ip)\)$", "", w).replace("_", " ").strip().lower()
    return w

def split_gloss(g):
    d, _, rest = g.partition('; "')
    exs = []
    if rest:
        for part in ('"' + rest).split('; "'):
            part = part.strip().strip('"').strip()
            if part:
                exs.append(part)
    return d.strip().rstrip(";").strip(), exs[:MAX_EX]

entries = {}     # headword -> list of senses
for ext in ["noun", "verb", "adj", "adv"]:
    data = read_data(ext)
    for line in open(os.path.join(dict_dir, "index." + ext), encoding="utf-8", errors="replace"):
        if line.startswith("  "):
            continue
        f = line.split()
        lemma = f[0].replace("_", " ").lower()
        p = 4 + int(f[3])          # skip the pointer symbols
        offsets = f[p + 2:]        # after sense_cnt and tagsense_cnt, the synset offsets in sense order
        senses = entries.setdefault(lemma, [])
        for off in offsets:
            ss, words, gloss = data[off]
            d, exs = split_gloss(gloss)
            if not d:
                continue
            # examples only for the first few senses, to keep the bundle small
            senses.append([POS[ss], d, exs if len(senses) < MAX_EX_SENSES else []])

# drop headwords we cannot reach by typing, and entries without senses
clean = {}
for w, senses in entries.items():
    if not senses or not VALID.match(w) or len(w) > 40:
        continue
    seen = set(); uniq = []
    for s in senses:
        key = (s[0], s[1])
        if key in seen:
            continue
        seen.add(key); uniq.append(s)
    clean[w] = uniq

# irregular inflections -> base form, only where the form is not a headword of its own
for ext in ["noun", "verb", "adj", "adv"]:
    path = os.path.join(dict_dir, ext + ".exc")
    for line in open(path, encoding="utf-8", errors="replace"):
        f = line.split()
        if len(f) < 2:
            continue
        form, base = f[0].replace("_", " ").lower(), f[1].replace("_", " ").lower()
        if form in clean or form == base or base not in clean or not VALID.match(form):
            continue
        clean.setdefault(form, base)

# shard by the first two characters (non-letters become "_")
shards = {}
for w in sorted(clean):
    key = (w[:2] + "__")[:2]
    key = re.sub(r"[^a-z]", "_", key)
    shards.setdefault(key, {})[w] = clean[w]

if os.path.isdir(out_dir):
    shutil.rmtree(out_dir)
os.makedirs(out_dir)
total = 0
for key, table in shards.items():
    text = json.dumps(table, ensure_ascii=False, separators=(",", ":"), sort_keys=True)
    with open(os.path.join(out_dir, key + ".json"), "w", encoding="utf-8") as fh:
        fh.write(text)
    total += len(text.encode("utf-8"))
print("headwords:", len(clean), "shards:", len(shards), "bytes:", total)
PY
